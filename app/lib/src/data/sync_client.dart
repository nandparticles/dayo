import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'workspace_data.dart';

class DayoSyncClient {
  const DayoSyncClient();

  static const _maxChangesPerPush = 500;
  static const _maxChangesPerPull = 500;
  static const _timeout = Duration(seconds: 15);

  Future<SyncOutcome> synchronize({
    required Uri server,
    required String deviceId,
    required int cursor,
    required List<SyncChange> changes,
  }) async {
    if ((server.scheme != 'http' && server.scheme != 'https') ||
        server.host.isEmpty ||
        server.userInfo.isNotEmpty ||
        server.query.isNotEmpty ||
        server.fragment.isNotEmpty) {
      throw const FormatException(
        'Enter an HTTP or HTTPS server base URL without credentials, query, '
        'or fragment.',
      );
    }
    if (deviceId.trim().isEmpty) {
      throw const FormatException('A device ID is required for sync.');
    }
    if (cursor < 0) {
      throw const FormatException('The sync cursor cannot be negative.');
    }

    final client = HttpClient()..connectionTimeout = _timeout;
    final records = <RemoteRecord>[];
    var nextCursor = cursor;
    try {
      for (var start = 0; start < changes.length; start += _maxChangesPerPush) {
        final end = (start + _maxChangesPerPush).clamp(0, changes.length);
        final batch = changes.sublist(start, end);
        final pushResponse = await _request(
          client,
          method: 'POST',
          uri: server.replace(
              path: '/v1/sync/push', query: null, fragment: null),
          body: {'changes': batch.map((change) => change.toJson()).toList()},
        );
        if (pushResponse['applied'] is! int ||
            (pushResponse['applied'] as int) < 0 ||
            pushResponse['cursor'] is! int ||
            (pushResponse['cursor'] as int) < 0) {
          throw const FormatException(
            'Sync push response contains invalid applied or cursor values.',
          );
        }
      }

      while (true) {
        final pageCursor = nextCursor;
        final response = await _request(
          client,
          method: 'GET',
          uri: server.replace(
            path: '/v1/sync/pull',
            queryParameters: {
              'cursor': '$nextCursor',
              'limit': '$_maxChangesPerPull',
            },
            fragment: null,
          ),
        );
        final responseRecords = response['records'];
        if (responseRecords is! List) {
          throw const FormatException(
            'Sync pull response is missing its records array.',
          );
        }
        records.addAll(responseRecords.map(RemoteRecord.fromJson));

        final returnedCursor = response['cursor'];
        if (returnedCursor is! int || returnedCursor < nextCursor) {
          throw const FormatException(
            'Sync pull response contains an invalid cursor.',
          );
        }
        nextCursor = returnedCursor;

        final hasMore = response['hasMore'];
        if (hasMore is! bool) {
          throw const FormatException(
            'Sync pull response is missing its hasMore flag.',
          );
        }
        if (!hasMore) break;
        if (responseRecords.isEmpty || returnedCursor <= pageCursor) {
          throw const FormatException(
            'Sync pull pagination did not advance its cursor.',
          );
        }
      }
    } finally {
      client.close(force: true);
    }

    return SyncOutcome(
      records: records,
      cursor: nextCursor,
      sentChanges: List.unmodifiable(changes),
    );
  }

  Future<Map<String, Object?>> _request(
    HttpClient client, {
    required String method,
    required Uri uri,
    Object? body,
  }) async {
    final request = await client.openUrl(method, uri).timeout(_timeout);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }
    final response = await request.close().timeout(_timeout);
    final responseText =
        await utf8.decoder.bind(response).join().timeout(_timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Sync request failed with HTTP ${response.statusCode}: $responseText',
        uri: uri,
      );
    }
    final decoded = jsonDecode(responseText);
    if (decoded is! Map) {
      throw const FormatException(
          'Sync server response must be a JSON object.');
    }
    return decoded.map((key, value) => MapEntry(key.toString(), value));
  }
}
