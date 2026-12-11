import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

enum EntryKind { manga, anime }

class LibraryEntry {
  const LibraryEntry({
    required this.id,
    required this.title,
    required this.kind,
    required this.source,
    required this.sourceUrl,
    required this.unreadCount,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final EntryKind kind;
  final String source;
  final String sourceUrl;
  final int unreadCount;
  final DateTime updatedAt;

  LibraryEntry copyWith({
    String? title,
    EntryKind? kind,
    String? source,
    String? sourceUrl,
    int? unreadCount,
    DateTime? updatedAt,
  }) =>
      LibraryEntry(
        id: id,
        title: title ?? this.title,
        kind: kind ?? this.kind,
        source: source ?? this.source,
        sourceUrl: sourceUrl ?? this.sourceUrl,
        unreadCount: unreadCount ?? this.unreadCount,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'kind': kind.name,
        'source': source,
        'sourceUrl': sourceUrl,
        'unreadCount': unreadCount,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  Map<String, Object?> toSyncData() => {
        'title': title,
        'kind': kind.name,
        'source': source,
        'sourceUrl': sourceUrl,
        'unreadCount': unreadCount,
      };

  factory LibraryEntry.fromJson(Object? value) {
    final json = _object(value, 'library entry');
    return LibraryEntry(
      id: _string(json['id'], 'library entry id'),
      title: _string(json['title'], 'library entry title'),
      kind: _entryKind(json['kind']),
      source: _optionalString(json['source']),
      sourceUrl: _optionalString(json['sourceUrl']),
      unreadCount: _integer(json['unreadCount'], 'library entry unreadCount'),
      updatedAt: _dateTime(json['updatedAt'], 'library entry updatedAt'),
    );
  }

  WorkspaceData deleteEntry(LibraryEntry entry) => copyWith(
        library: library.where((current) => current.id != entry.id).toList(),
        pendingChanges: _upsertPending(
          SyncChange(
            entity: 'library',
            id: entry.id,
            updatedAt: DateTime.now().toUtc(),
            deviceId: deviceId,
            data: const {},
            deleted: true,
          ),
        ),
      );

  factory LibraryEntry.fromSync({
    required String id,
    required DateTime updatedAt,
    required Object? value,
  }) {
    final json = _object(value, 'synced library entry');
    return LibraryEntry(
      id: id,
      title: _string(json['title'], 'synced library entry title'),
      kind: _entryKind(json['kind']),
      source: _optionalString(json['source']),
      sourceUrl: _optionalString(json['sourceUrl']),
      unreadCount: _optionalInteger(json['unreadCount']) ?? 0,
      updatedAt: updatedAt,
    );
  }
}

class HistoryItem {
  const HistoryItem({
    required this.id,
    required this.entryId,
    required this.title,
    required this.kind,
    required this.action,
    required this.occurredAt,
  });

  final String id;
  final String entryId;
  final String title;
  final EntryKind kind;
  final String action;
  final DateTime occurredAt;

  Map<String, Object?> toJson() => {
        'id': id,
        'entryId': entryId,
        'title': title,
        'kind': kind.name,
        'action': action,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
      };

  Map<String, Object?> toSyncData() => {
        'entryId': entryId,
        'title': title,
        'kind': kind.name,
        'action': action,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
      };

  factory HistoryItem.fromJson(Object? value) {
    final json = _object(value, 'history item');
    return HistoryItem(
      id: _string(json['id'], 'history item id'),
      entryId: _string(json['entryId'], 'history item entryId'),
      title: _string(json['title'], 'history item title'),
      kind: _entryKind(json['kind']),
      action: _string(json['action'], 'history item action'),
      occurredAt: _dateTime(json['occurredAt'], 'history item occurredAt'),
    );
  }

  factory HistoryItem.fromSync({
    required String id,
    required Object? value,
  }) {
    final json = _object(value, 'synced history item');
    return HistoryItem(
      id: id,
      entryId: _string(json['entryId'], 'synced history item entryId'),
      title: _string(json['title'], 'synced history item title'),
      kind: _entryKind(json['kind']),
      action: _string(json['action'], 'synced history item action'),
      occurredAt:
          _dateTime(json['occurredAt'], 'synced history item occurredAt'),
    );
  }
}

class SyncChange {
  const SyncChange({
    required this.entity,
    required this.id,
    required this.updatedAt,
    required this.deviceId,
    required this.data,
    this.deleted = false,
  });

  final String entity;
  final String id;
  final DateTime updatedAt;
  final String deviceId;
  final Map<String, Object?> data;
  final bool deleted;

  Map<String, Object?> toJson() => {
        'entity': entity,
        'id': id,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'deviceId': deviceId,
        if (deleted) 'deleted': true,
        'data': deleted ? null : data,
      };

  factory SyncChange.fromJson(Object? value) {
    final json = _object(value, 'pending sync change');
    return SyncChange(
      entity: _string(json['entity'], 'sync entity'),
      id: _string(json['id'], 'sync id'),
      updatedAt: _dateTime(json['updatedAt'], 'sync updatedAt'),
      deviceId: _string(json['deviceId'], 'sync deviceId'),
      data:
          json['data'] == null ? const {} : _object(json['data'], 'sync data'),
      deleted: json['deleted'] == true,
    );
  }

  bool matches(SyncChange other) =>
      entity == other.entity &&
      id == other.id &&
      updatedAt.isAtSameMomentAs(other.updatedAt) &&
      deviceId == other.deviceId &&
      deleted == other.deleted &&
      jsonEncode(data) == jsonEncode(other.data);
}

class RemoteRecord {
  const RemoteRecord({
    required this.entity,
    required this.id,
    required this.updatedAt,
    required this.deviceId,
    required this.deleted,
    required this.data,
    required this.revision,
  });

  final String entity;
  final String id;
  final DateTime updatedAt;
  final String deviceId;
  final bool deleted;
  final Object? data;
  final int revision;

  factory RemoteRecord.fromJson(Object? value) {
    final json = _object(value, 'sync record');
    return RemoteRecord(
      entity: _string(json['entity'], 'record entity'),
      id: _string(json['id'], 'record id'),
      updatedAt: _dateTime(json['updatedAt'], 'record updatedAt'),
      deviceId: _string(json['deviceId'], 'record deviceId'),
      deleted: json['deleted'] == true,
      data: json['data'],
      revision: _integer(json['revision'], 'record revision'),
    );
  }
}

class SyncOutcome {
  const SyncOutcome({
    required this.records,
    required this.cursor,
    required this.sentChanges,
  });

  final List<RemoteRecord> records;
  final int cursor;
  final List<SyncChange> sentChanges;
}

class WorkspaceData {
  const WorkspaceData({
    required this.library,
    required this.history,
    required this.pendingChanges,
    required this.serverUrl,
    required this.deviceId,
    required this.darkMode,
    required this.syncCursor,
    required this.settingsUpdatedAt,
    this.lastSyncedAt,
  });

  final List<LibraryEntry> library;
  final List<HistoryItem> history;
  final List<SyncChange> pendingChanges;
  final String serverUrl;
  final String deviceId;
  final bool darkMode;
  final int syncCursor;
  final DateTime settingsUpdatedAt;
  final DateTime? lastSyncedAt;

  factory WorkspaceData.initial({required String deviceId}) => WorkspaceData(
        library: const [],
        history: const [],
        pendingChanges: const [],
        serverUrl: '',
        deviceId: deviceId,
        darkMode: true,
        syncCursor: 0,
        settingsUpdatedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );

  factory WorkspaceData.fromJson(Object? value) {
    final json = _object(value, 'workspace data');
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported local workspace schema.');
    }
    return WorkspaceData(
      library:
          _list(json['library'], 'library').map(LibraryEntry.fromJson).toList(),
      history:
          _list(json['history'], 'history').map(HistoryItem.fromJson).toList(),
      pendingChanges: _list(json['pendingChanges'], 'pendingChanges')
          .map(SyncChange.fromJson)
          .toList(),
      serverUrl: _optionalString(json['serverUrl']),
      deviceId: _string(json['deviceId'], 'deviceId'),
      darkMode: _boolean(json['darkMode'], 'darkMode'),
      syncCursor: _integer(json['syncCursor'], 'syncCursor'),
      settingsUpdatedAt:
          _dateTime(json['settingsUpdatedAt'], 'settingsUpdatedAt'),
      lastSyncedAt: json['lastSyncedAt'] == null
          ? null
          : _dateTime(json['lastSyncedAt'], 'lastSyncedAt'),
    );
  }

  WorkspaceData copyWith({
    List<LibraryEntry>? library,
    List<HistoryItem>? history,
    List<SyncChange>? pendingChanges,
    String? serverUrl,
    String? deviceId,
    bool? darkMode,
    int? syncCursor,
    DateTime? settingsUpdatedAt,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
  }) =>
      WorkspaceData(
        library: library ?? this.library,
        history: history ?? this.history,
        pendingChanges: pendingChanges ?? this.pendingChanges,
        serverUrl: serverUrl ?? this.serverUrl,
        deviceId: deviceId ?? this.deviceId,
        darkMode: darkMode ?? this.darkMode,
        syncCursor: syncCursor ?? this.syncCursor,
        settingsUpdatedAt: settingsUpdatedAt ?? this.settingsUpdatedAt,
        lastSyncedAt:
            clearLastSyncedAt ? null : lastSyncedAt ?? this.lastSyncedAt,
      );

  Map<String, Object?> toJson() => {
        'schemaVersion': 1,
        'library': library.map((entry) => entry.toJson()).toList(),
        'history': history.map((item) => item.toJson()).toList(),
        'pendingChanges':
            pendingChanges.map((change) => change.toJson()).toList(),
        'serverUrl': serverUrl,
        'deviceId': deviceId,
        'darkMode': darkMode,
        'syncCursor': syncCursor,
        'settingsUpdatedAt': settingsUpdatedAt.toUtc().toIso8601String(),
        'lastSyncedAt': lastSyncedAt?.toUtc().toIso8601String(),
      };

  WorkspaceData upsertEntry(LibraryEntry entry) {
    final now = entry.updatedAt.toUtc();
    final entries = [
      ...library.where((current) => current.id != entry.id),
      entry,
    ];
    return copyWith(
      library: entries,
      pendingChanges: _upsertPending(
        SyncChange(
          entity: 'library',
          id: entry.id,
          updatedAt: now,
          deviceId: deviceId,
          data: entry.toSyncData(),
        ),
      ),
    );
  }

  WorkspaceData addHistoryItem(HistoryItem item) => copyWith(
        history: [item, ...history.where((current) => current.id != item.id)],
        pendingChanges: _upsertPending(
          SyncChange(
            entity: 'history',
            id: item.id,
            updatedAt: item.occurredAt.toUtc(),
            deviceId: deviceId,
            data: item.toSyncData(),
          ),
        ),
      );

  WorkspaceData recordActivity(LibraryEntry entry) {
    final now = DateTime.now().toUtc();
    final unreadCount = entry.unreadCount > 0 ? entry.unreadCount - 1 : 0;
    final updated = entry.copyWith(
      unreadCount: unreadCount,
      updatedAt: now,
    );
    final withEntry = upsertEntry(updated);
    return withEntry.addHistoryItem(
      HistoryItem(
        id: '${entry.id}:${now.microsecondsSinceEpoch}',
        entryId: entry.id,
        title: entry.title,
        kind: entry.kind,
        action: entry.kind == EntryKind.manga
            ? 'Reading activity'
            : 'Playback activity',
        occurredAt: now,
      ),
    );
  }

  WorkspaceData withDarkMode(bool value) {
    final now = DateTime.now().toUtc();
    return copyWith(
      darkMode: value,
      settingsUpdatedAt: now,
      pendingChanges: _upsertPending(
        SyncChange(
          entity: 'settings',
          id: 'preferences',
          updatedAt: now,
          deviceId: deviceId,
          data: {'darkMode': value},
        ),
      ),
    );
  }

  WorkspaceData applySyncOutcome(SyncOutcome outcome) {
    var nextLibrary = [...library];
    var nextHistory = [...history];
    var nextDarkMode = darkMode;
    var nextSettingsUpdatedAt = settingsUpdatedAt;

    for (final record in outcome.records) {
      if (record.entity == 'library') {
        nextLibrary.removeWhere((entry) => entry.id == record.id);
        if (!record.deleted) {
          final remote = LibraryEntry.fromSync(
            id: record.id,
            updatedAt: record.updatedAt,
            value: record.data,
          );
          final local = library.where((entry) => entry.id == record.id);
          if (local.isEmpty ||
              !record.updatedAt.isBefore(local.first.updatedAt)) {
            nextLibrary.add(remote);
          } else {
            nextLibrary.add(local.first);
          }
        }
      } else if (record.entity == 'history') {
        nextHistory.removeWhere((item) => item.id == record.id);
        if (!record.deleted) {
          nextHistory.add(
            HistoryItem.fromSync(id: record.id, value: record.data),
          );
        }
      } else if (record.entity == 'settings' &&
          record.id == 'preferences' &&
          !record.deleted &&
          !record.updatedAt.isBefore(settingsUpdatedAt)) {
        final remote = _object(record.data, 'synced preferences');
        nextDarkMode = _boolean(remote['darkMode'], 'synced darkMode');
        nextSettingsUpdatedAt = record.updatedAt;
      }
    }

    final sent = outcome.sentChanges;
    final pending = pendingChanges.where((change) {
      return !sent.any((sentChange) => change.matches(sentChange));
    }).toList();

    nextHistory.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return copyWith(
      library: nextLibrary,
      history: nextHistory,
      pendingChanges: pending,
      darkMode: nextDarkMode,
      settingsUpdatedAt: nextSettingsUpdatedAt,
      syncCursor: outcome.cursor,
      lastSyncedAt: DateTime.now().toUtc(),
    );
  }

  List<SyncChange> _upsertPending(SyncChange change) => [
        ...pendingChanges.where(
          (existing) =>
              existing.entity != change.entity || existing.id != change.id,
        ),
        change,
      ];
}

abstract interface class WorkspaceStore {
  Future<WorkspaceData> load();

  Future<void> save(WorkspaceData data);
}

class SharedPreferencesWorkspaceStore implements WorkspaceStore {
  static const _storageKey = 'dayo.workspace.v1';
  Future<SharedPreferences>? _preferences;

  Future<SharedPreferences> get _prefs =>
      _preferences ??= SharedPreferences.getInstance();

  @override
  Future<WorkspaceData> load() async {
    final saved = (await _prefs).getString(_storageKey);
    if (saved == null) {
      return WorkspaceData.initial(deviceId: _newDeviceId());
    }
    final decoded = jsonDecode(saved);
    return WorkspaceData.fromJson(decoded);
  }

  @override
  Future<void> save(WorkspaceData data) async {
    final saved = await (await _prefs).setString(
      _storageKey,
      jsonEncode(data.toJson()),
    );
    if (!saved) {
      throw StateError('The workspace could not be saved to local storage.');
    }
  }
}

class MemoryWorkspaceStore implements WorkspaceStore {
  MemoryWorkspaceStore({WorkspaceData? initial})
      : _data = initial ?? WorkspaceData.initial(deviceId: 'test-device');

  WorkspaceData _data;

  @override
  Future<WorkspaceData> load() async => _data;

  @override
  Future<void> save(WorkspaceData data) async {
    _data = data;
  }
}

String _newDeviceId() {
  final random = Random.secure();
  return List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
}

Map<String, Object?> _object(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('$field must be a JSON object.');
  }
  return value.map((key, value) => MapEntry(key.toString(), value));
}

List<Object?> _list(Object? value, String field) {
  if (value is! List) {
    throw FormatException('$field must be a JSON array.');
  }
  return value.cast<Object?>();
}

String _string(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$field must be a non-empty string.');
  }
  return value;
}

String _optionalString(Object? value) {
  if (value == null) return '';
  if (value is String) return value;
  throw const FormatException('Optional string values must be strings.');
}

int _integer(Object? value, String field) {
  if (value is! int || value < 0) {
    throw FormatException('$field must be a non-negative integer.');
  }
  return value;
}

int? _optionalInteger(Object? value) =>
    value == null ? null : _integer(value, 'integer value');

bool _boolean(Object? value, String field) {
  if (value is! bool) {
    throw FormatException('$field must be a boolean.');
  }
  return value;
}

DateTime _dateTime(Object? value, String field) {
  if (value is! String) {
    throw FormatException('$field must be an ISO-8601 timestamp.');
  }
  try {
    return DateTime.parse(value).toUtc();
  } on FormatException {
    throw FormatException('$field must be an ISO-8601 timestamp.');
  }
}

EntryKind _entryKind(Object? value) {
  return switch (value) {
    'manga' => EntryKind.manga,
    'anime' => EntryKind.anime,
    _ => throw const FormatException('Entry kind must be manga or anime.'),
  };
}
