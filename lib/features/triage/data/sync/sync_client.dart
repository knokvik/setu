import 'dart:convert';

import 'package:core_triage/core_triage.dart';
import 'package:http/http.dart' as http;

/// One item's outcome from `POST /sync/batch` (§13.3).
class SyncItemResult {
  const SyncItemResult({
    required this.id,
    required this.status,
    this.serverId,
    this.duplicate = false,
    this.errorCode,
    this.errorDetail,
    this.retryable = true,
  });

  final String id;
  final String status;
  final String? serverId;
  final bool duplicate;
  final String? errorCode;
  final String? errorDetail;
  final bool retryable;

  bool get accepted => status == 'ACCEPTED';

  factory SyncItemResult.fromJson(JsonMap json) {
    final error = (json['error'] as Map?)?.cast<String, dynamic>();
    return SyncItemResult(
      id: json['id'] as String,
      status: json['status'] as String? ?? 'REJECTED',
      serverId: json['server_id'] as String?,
      duplicate: json['duplicate'] == true,
      errorCode: error?['code'] as String?,
      errorDetail: error?['detail'] as String?,
      retryable: error?['retryable'] != false,
    );
  }
}

sealed class SyncBatchOutcome {
  const SyncBatchOutcome();
}

/// The server answered. Per-item results decide what happens to each row.
class SyncBatchAccepted extends SyncBatchOutcome {
  const SyncBatchAccepted(this.results, {this.serverTime});
  final List<SyncItemResult> results;
  final DateTime? serverTime;
}

/// The whole batch failed for a reason that will not change on retry.
class SyncBatchRejected extends SyncBatchOutcome {
  const SyncBatchRejected({required this.code, required this.detail});
  final String code;
  final String detail;
}

/// Transport failure. §12.1: this is normal, not exceptional.
class SyncBatchUnreachable extends SyncBatchOutcome {
  const SyncBatchUnreachable(this.reason);
  final String reason;
}

/// No usable credentials. Also normal: a worker may not have signed in yet, or
/// may have been offline past their refresh window. The queue simply waits.
class SyncBatchUnauthenticated extends SyncBatchOutcome {
  const SyncBatchUnauthenticated();
}

/// One page of `GET /sync/pull` (§12.4).
class SyncPullPage {
  const SyncPullPage({
    this.followups = const [],
    this.infoRequests = const [],
    this.reviews = const [],
    this.nextCursor,
  });

  final List<JsonMap> followups;
  final List<JsonMap> infoRequests;
  final List<JsonMap> reviews;
  final String? nextCursor;

  bool get isEmpty => followups.isEmpty && infoRequests.isEmpty && reviews.isEmpty;
}

sealed class SyncPullOutcome {
  const SyncPullOutcome();
}

class SyncPullSucceeded extends SyncPullOutcome {
  const SyncPullSucceeded(this.page);
  final SyncPullPage page;
}

class SyncPullFailed extends SyncPullOutcome {
  const SyncPullFailed(this.reason);
  final String reason;
}

abstract interface class SyncClient {
  Future<SyncBatchOutcome> pushBatch({
    required String deviceId,
    required List<JsonMap> items,
  });

  /// Pulls everything addressed to this worker since [cursor].
  Future<SyncPullOutcome> pull({String? cursor});
}

class HttpSyncClient implements SyncClient {
  HttpSyncClient({
    required this.baseUri,
    required this.accessToken,
    required this.appVersion,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 30),
  }) : _http = httpClient ?? http.Client();

  final Uri baseUri;

  /// Resolved at send time so an expired access token can be refreshed first
  /// (§13.2). Returns null when the device has no usable credentials.
  final Future<String?> Function() accessToken;
  final String appVersion;
  final http.Client _http;
  final Duration timeout;

  @override
  Future<SyncBatchOutcome> pushBatch({
    required String deviceId,
    required List<JsonMap> items,
  }) async {
    final token = await accessToken();
    if (token == null || token.isEmpty) return const SyncBatchUnauthenticated();

    try {
      final response = await _http
          .post(
            baseUri.resolve('api/v1/sync/batch'),
            headers: {
              'content-type': 'application/json',
              'authorization': 'Bearer $token',
              'x-app-version': appVersion,
            },
            body: jsonEncode({'device_id': deviceId, 'items': items}),
          )
          .timeout(timeout);

      if (response.statusCode >= 500) {
        return SyncBatchUnreachable('server error ${response.statusCode}');
      }
      if (response.statusCode >= 400) {
        final problem = _tryDecode(response.body);
        return SyncBatchRejected(
          code: problem?['title'] as String? ?? 'HTTP_${response.statusCode}',
          detail: problem?['detail'] as String? ?? response.body,
        );
      }

      final body = (jsonDecode(response.body) as Map).cast<String, dynamic>();
      return SyncBatchAccepted(
        ((body['results'] as List?) ?? const [])
            .map((raw) => SyncItemResult.fromJson((raw as Map).cast<String, dynamic>()))
            .toList(growable: false),
        serverTime: DateTime.tryParse(body['server_time'] as String? ?? ''),
      );
    } on Exception catch (error) {
      return SyncBatchUnreachable(error.toString());
    }
  }

  @override
  Future<SyncPullOutcome> pull({String? cursor}) async {
    final token = await accessToken();
    if (token == null || token.isEmpty) return const SyncPullFailed('waiting for sign-in');

    try {
      final uri = baseUri.resolve('api/v1/sync/pull').replace(
        queryParameters: {if (cursor != null && cursor.isNotEmpty) 'cursor': cursor},
      );
      final response = await _http.get(
        uri,
        headers: {'authorization': 'Bearer $token', 'x-app-version': appVersion},
      ).timeout(timeout);

      if (response.statusCode != 200) {
        return SyncPullFailed('HTTP ${response.statusCode}');
      }

      final body = (jsonDecode(response.body) as Map).cast<String, dynamic>();
      List<JsonMap> list(String key) => ((body[key] as List?) ?? const [])
          .map((raw) => (raw as Map).cast<String, dynamic>())
          .toList(growable: false);

      return SyncPullSucceeded(SyncPullPage(
        followups: list('followups'),
        infoRequests: list('info_requests'),
        reviews: list('reviews'),
        nextCursor: body['next_cursor'] as String?,
      ));
    } on Exception catch (error) {
      return SyncPullFailed(error.toString());
    }
  }

  static JsonMap? _tryDecode(String body) {
    try {
      return (jsonDecode(body) as Map).cast<String, dynamic>();
    } on FormatException {
      return null;
    }
  }
}
