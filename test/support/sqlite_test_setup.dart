import 'dart:ffi';
import 'dart:io';

import 'package:sqlite3/open.dart';

/// Host-machine SQLite for `flutter test`.
///
/// On a device the app loads SQLCipher's fork via `sqlcipher_flutter_libs`
/// (see `EncryptedDatabaseFactory`). Desktop test runners have no such bundle
/// and Linux ships only the versioned `libsqlite3.so.0` unless the -dev package
/// is installed, so point the loader at what is actually present.
///
/// This affects the test process only. It does not weaken the on-device
/// encryption requirement, which `EncryptedDatabaseFactory.assertCipherIsActive`
/// enforces at startup.
void useSystemSqliteForTests() {
  if (Platform.isLinux) {
    open.overrideFor(OperatingSystem.linux, () {
      for (final candidate in const ['libsqlite3.so', 'libsqlite3.so.0']) {
        try {
          return DynamicLibrary.open(candidate);
        } on ArgumentError {
          continue;
        }
      }
      throw StateError(
        'No system SQLite found. Install libsqlite3-0 (or libsqlite3-dev) to run persistence tests.',
      );
    });
  }
}
