import 'dart:convert';
import 'dart:io';

import 'package:dayo_app/src/data/sync_client.dart';
import 'package:dayo_app/src/data/workspace_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('workspace round-trips offline data and its empty server setting', () {
    final now = DateTime.utc(2026, 12, 11);
    final data = WorkspaceData.initial(deviceId: 'device-1').upsertEntry(
      LibraryEntry(
        id: 'entry-1',
        title: 'Example manga',
        kind: EntryKind.manga,
        source: '',
        sourceUrl: '',
        unreadCount: 0,
        updatedAt: now,
      ),
    );

    final restored =
        WorkspaceData.fromJson(jsonDecode(jsonEncode(data.toJson())));

    expect(restored.serverUrl, isEmpty);
    expect(restored.library.single.title, 'Example manga');
    expect(restored.pendingChanges.single.entity, 'library');
  });

  test('sync uses the Go server push and pull contract', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final requests = <HttpRequest>[];
    final pushBodies = <Map<String, dynamic>>[];
    final served = server.listen((request) async {
      requests.add(request);
      if (request.method == 'POST' && request.uri.path == '/v1/sync/push') {
        final decoded = jsonDecode(await utf8.decoder.bind(request).join());
        if (decoded is Map<String, dynamic>) pushBodies.add(decoded);
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'applied': 1, 'cursor': 1}));
      } else if (request.method == 'GET' &&
          request.uri.path == '/v1/sync/pull') {
        request.response
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'records': [
                {
                  'entity': 'library',
                  'id': 'entry-1',
                  'updatedAt': '2026-12-11T00:00:00Z',
                  'deviceId': 'device-1',
                  'data': {
                    'title': 'Example manga',
                    'kind': 'manga',
                    'source': 'Local',
                    'sourceUrl': '',
                    'unreadCount': 3,
                  },
                  'revision': 1,
                },
              ],
              'cursor': 1,
              'hasMore': false,
            }),
          );
      } else {
        request.response
          ..statusCode = HttpStatus.notFound
          ..write('not found');
      }
      await request.response.close();
    });

    final change = SyncChange(
      entity: 'library',
      id: 'entry-1',
      updatedAt: DateTime.utc(2026, 12, 11),
      deviceId: 'device-1',
      data: const {
        'title': 'Example manga',
        'kind': 'manga',
        'source': 'Local',
        'sourceUrl': '',
        'unreadCount': 3,
      },
    );

    try {
      final outcome = await const DayoSyncClient().synchronize(
        server: Uri.parse('http://127.0.0.1:${server.port}'),
        deviceId: 'device-1',
        cursor: 0,
        changes: [change],
      );

      expect(
        requests.map((request) => '${request.method} ${request.uri.path}'),
        [
          'POST /v1/sync/push',
          'GET /v1/sync/pull',
        ],
      );
      expect(pushBodies.single['changes'], [change.toJson()]);
      expect(outcome.cursor, 1);
      expect(outcome.records.single.id, 'entry-1');

      final workspace = WorkspaceData.initial(deviceId: 'device-1')
          .copyWith(pendingChanges: [change]).applySyncOutcome(outcome);
      expect(workspace.pendingChanges, isEmpty);
      expect(workspace.library.single.title, 'Example manga');
    } finally {
      await served.cancel();
      await server.close(force: true);
    }
  });
}
