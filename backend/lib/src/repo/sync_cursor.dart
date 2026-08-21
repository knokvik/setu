import 'dart:convert';

/// §12.4 — an opaque, server-generated cursor.
///
/// It is a composite of `updated_at` and `id` rather than a timestamp alone:
/// two rows updated in the same millisecond would otherwise make a device
/// either skip one or fetch it forever.
abstract final class SyncCursor {
  static String encode(DateTime updatedAt, String id) =>
      base64Url.encode(utf8.encode('${updatedAt.toUtc().toIso8601String()}|$id')).replaceAll('=', '');

  static ({DateTime updatedAt, String id})? decode(String? cursor) {
    if (cursor == null || cursor.isEmpty) return null;
    try {
      final padded = cursor.padRight((cursor.length + 3) & ~3, '=');
      final parts = utf8.decode(base64Url.decode(padded)).split('|');
      if (parts.length != 2) return null;
      return (updatedAt: DateTime.parse(parts[0]).toUtc(), id: parts[1]);
    } on Object {
      // A malformed cursor means a full resync, which is safe: the device
      // deduplicates by id.
      return null;
    }
  }
}
