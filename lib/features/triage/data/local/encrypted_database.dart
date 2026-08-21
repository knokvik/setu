import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/common.dart';
import 'package:sqlite3/open.dart' as sqlite_open;

import '../../domain/repositories.dart';
import 'setu_database.dart';

/// Loads SQLCipher's fork of SQLite rather than the system library.
DynamicLibrary _openCipherOnAndroid() => DynamicLibrary.open('libsqlcipher.so');

/// Encrypted local storage (architecture.md §14.1, phases.md 2.2).
///
/// The database key is generated once on the device, stored in the platform
/// keystore via `flutter_secure_storage`, and never leaves it. If SQLCipher is
/// not actually active when the file opens, startup fails loudly rather than
/// quietly writing a plaintext file of children's health records.
class EncryptedDatabaseFactory {
  const EncryptedDatabaseFactory({
    FlutterSecureStorage? secureStorage,
    this.databaseFileName = 'setu.db',
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _keyStorageKey = 'setu.db.key.v1';

  final FlutterSecureStorage _secureStorage;
  final String databaseFileName;

  /// Opens (creating on first run) the encrypted database.
  Future<SetuDatabase> openDatabase() async {
    final key = await _loadOrCreateKey();
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, databaseFileName));

    final executor = LazyDatabase(() async {
      if (Platform.isAndroid) {
        await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
        sqlite_open.open.overrideFor(sqlite_open.OperatingSystem.android, _openCipherOnAndroid);
      } else if (Platform.isIOS) {
        sqlite_open.open.overrideFor(sqlite_open.OperatingSystem.iOS, DynamicLibrary.process);
      }

      return NativeDatabase(
        file,
        setup: (rawDatabase) {
          // MUST be the first statement executed on the connection.
          rawDatabase.execute("PRAGMA key = '$key'");
          assertCipherIsActive(rawDatabase);
          rawDatabase.execute('PRAGMA foreign_keys = ON');
        },
      );
    });

    return SetuDatabase(executor);
  }

  /// §14.1 — refuse to run on an unencrypted file.
  ///
  /// Two independent checks, because either alone can pass on a misconfigured
  /// build: SQLCipher must be compiled in, and the key must actually decrypt
  /// the file (a wrong or absent key makes the first real read fail).
  static void assertCipherIsActive(CommonDatabase rawDatabase) {
    final cipherVersion = rawDatabase.select('PRAGMA cipher_version');
    final reportedVersion = cipherVersion.isEmpty ? null : cipherVersion.first.values.first?.toString();
    if (reportedVersion == null || reportedVersion.isEmpty) {
      throw const DatabaseNotEncrypted(
        'SQLCipher is not active: PRAGMA cipher_version returned nothing. '
        'Refusing to open a plaintext clinical database.',
      );
    }

    try {
      rawDatabase.execute('SELECT count(*) FROM sqlite_master');
    } on SqliteException catch (error) {
      throw DatabaseNotEncrypted(
        'The database key did not decrypt the local store (${error.message}). Refusing to continue.',
      );
    }
  }

  Future<String> _loadOrCreateKey() async {
    final existing = await _secureStorage.read(key: _keyStorageKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final key = generateKey();
    await _secureStorage.write(
      key: _keyStorageKey,
      value: key,
      aOptions: const AndroidOptions(encryptedSharedPreferences: true),
    );
    return key;
  }

  /// 256 bits from the platform CSPRNG, encoded so it is safe inside the
  /// PRAGMA string literal.
  static String generateKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
  }
}
