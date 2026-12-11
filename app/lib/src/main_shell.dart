import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'data/sync_client.dart';
import 'data/workspace_data.dart';
import 'extension_console.dart';
import 'runtime/extension_runtime.dart';
import 'widgets/section_heading.dart';

class DayoApp extends StatefulWidget {
  const DayoApp({
    this.runtime,
    this.store,
    super.key,
  });

  final ExtensionRuntime? runtime;
  final WorkspaceStore? store;

  @override
  State<DayoApp> createState() => _DayoAppState();
}

class _DayoAppState extends State<DayoApp> {
  late final WorkspaceStore _store =
      widget.store ?? SharedPreferencesWorkspaceStore();
  late Future<WorkspaceData> _load = _store.load();
  WorkspaceData? _data;

  Future<void> _save(WorkspaceData data) async {
    setState(() => _data = data);
    await _store.save(data);
  }

  void _retryLoad() {
    setState(() => _load = _store.load());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WorkspaceData>(
      future: _load,
      builder: (context, snapshot) {
        final data = _data ?? snapshot.data;
        if (snapshot.hasError) {
          return MaterialApp(
            title: 'Dayo',
            theme: _theme(Brightness.dark),
            home: Scaffold(
              body: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.storage_outlined, size: 40),
                        const SizedBox(height: 16),
                        Text(
                          'Could not load local Dayo data',
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        SelectableText('${snapshot.error}'),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _retryLoad,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        if (data == null) {
          return MaterialApp(
            title: 'Dayo',
            theme: _theme(Brightness.dark),
            home: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        return MaterialApp(
          title: 'Dayo',
          theme: _theme(data.darkMode ? Brightness.dark : Brightness.light),
          home: _DayoHome(
            data: data,
            runtime: widget.runtime ?? const UnavailableExtensionRuntime(),
            onDataChanged: _save,
          ),
        );
      },
    );
  }

  ThemeData _theme(Brightness brightness) => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B5CE7),
          brightness: brightness,
        ),
        useMaterial3: true,
      );
}

enum _MorePage { history, settings, engine }

class _DayoHome extends StatefulWidget {
  const _DayoHome({
    required this.data,
    required this.runtime,
    required this.onDataChanged,
  });

  final WorkspaceData data;
  final ExtensionRuntime runtime;
  final Future<void> Function(WorkspaceData) onDataChanged;

  @override
  State<_DayoHome> createState() => _DayoHomeState();
}

class _DayoHomeState extends State<_DayoHome> {
  int _selectedIndex = 0;
  _MorePage? _morePage;
  String? _operationError;

  Future<void> _saveData(WorkspaceData data) async {
    try {
      await widget.onDataChanged(data);
      if (mounted) setState(() => _operationError = null);
    } on Exception catch (error) {
      if (mounted) setState(() => _operationError = error.toString());
    }
  }

  Future<void> _addEntry({EntryKind kind = EntryKind.manga}) async {
    final entry = await showDialog<LibraryEntry>(
      context: context,
      builder: (_) => _AddEntryDialog(initialKind: kind),
    );
    if (entry == null || !mounted) return;
    await _saveData(widget.data.upsertEntry(entry));
  }

  Future<void> _recordActivity(LibraryEntry entry) async {
    await _saveData(widget.data.recordActivity(entry));
  }

  Future<void> _markUnread(LibraryEntry entry) async {
    final updated = entry.copyWith(
      unreadCount: entry.unreadCount + 1,
      updatedAt: DateTime.now().toUtc(),
    );
    await _saveData(widget.data.upsertEntry(updated));
  }

  Future<void> _removeEntry(LibraryEntry entry) async {
    await _saveData(widget.data.deleteEntry(entry));
  }

  Future<int> _synchronize() async {
    final baseUrl = widget.data.serverUrl.trim();
    if (baseUrl.isEmpty) {
      throw const FormatException(
        'Set the Dayo sync server URL in Settings before syncing.',
      );
    }
    final outcome = await const DayoSyncClient().synchronize(
      server: Uri.parse(baseUrl),
      deviceId: widget.data.deviceId,
      cursor: widget.data.syncCursor,
      changes: widget.data.pendingChanges,
    );
    await _saveData(widget.data.applySyncOutcome(outcome));
    return outcome.records.length;
  }

  @override
  Widget build(BuildContext context) {
    final title = _title;
    final consolePage = _selectedIndex == 2 ||
        (_selectedIndex == 4 && _morePage == _MorePage.engine);
    final showBack = _selectedIndex == 4 && _morePage != null;

    return Scaffold(
      appBar: consolePage
          ? AppBar(
              leading: showBack
                  ? IconButton(
                      tooltip: 'Back to More',
                      onPressed: () => setState(() => _morePage = null),
                      icon: const Icon(Icons.arrow_back),
                    )
                  : null,
              title: Text(title),
            )
          : AppBar(
              leading: showBack
                  ? IconButton(
                      tooltip: 'Back to More',
                      onPressed: () => setState(() => _morePage = null),
                      icon: const Icon(Icons.arrow_back),
                    )
                  : null,
              title: Text(title),
              actions: [
                if (_selectedIndex == 0)
                  IconButton(
                    key: const ValueKey('add-library-entry'),
                    tooltip: 'Add to library',
                    onPressed: _addEntry,
                    icon: const Icon(Icons.add),
                  ),
                if (_selectedIndex == 3)
                  IconButton(
                    key: const ValueKey('add-anime-entry'),
                    tooltip: 'Add anime entry',
                    onPressed: () => _addEntry(kind: EntryKind.anime),
                    icon: const Icon(Icons.add),
                  ),
              ],
            ),
      body: Column(
        children: [
          if (_operationError != null)
            MaterialBanner(
              content: Text(_operationError!),
              leading: const Icon(Icons.error_outline),
              actions: [
                TextButton(
                  onPressed: () => setState(() => _operationError = null),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(child: _buildPage()),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
            if (index != 4) _morePage = null;
            _operationError = null;
          });
        },
        destinations: const [
          NavigationDestination(
            key: ValueKey('nav-library'),
            icon: Icon(Icons.local_library_outlined),
            selectedIcon: Icon(Icons.local_library),
            label: 'Library',
          ),
          NavigationDestination(
            key: ValueKey('nav-updates'),
            icon: Icon(Icons.new_releases_outlined),
            selectedIcon: Icon(Icons.new_releases),
            label: 'Updates',
          ),
          NavigationDestination(
            key: ValueKey('nav-browse'),
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Browse',
          ),
          NavigationDestination(
            key: ValueKey('nav-anime'),
            icon: Icon(Icons.movie_outlined),
            selectedIcon: Icon(Icons.movie),
            label: 'Anime',
          ),
          NavigationDestination(
            key: ValueKey('nav-more'),
            icon: Icon(Icons.more_horiz),
            selectedIcon: Icon(Icons.more_horiz),
            label: 'More',
          ),
        ],
      ),
    );
  }

  String get _title {
    if (_selectedIndex == 0) return 'Library';
    if (_selectedIndex == 1) return 'Updates';
    if (_selectedIndex == 2) return 'Browse extensions';
    if (_selectedIndex == 3) return 'Anime';
    return switch (_morePage) {
      _MorePage.history => 'History',
      _MorePage.settings => 'Settings',
      _MorePage.engine => 'Extension engine',
      null => 'More',
    };
  }

  Widget _buildPage() {
    if (_selectedIndex == 0) {
      return _LibraryPage(
        entries: widget.data.library,
        onActivity: _recordActivity,
        onMarkUnread: _markUnread,
        onRemove: _removeEntry,
      );
    }
    if (_selectedIndex == 1) {
      return _UpdatesPage(
        entries: widget.data.library,
        onActivity: _recordActivity,
        onMarkUnread: _markUnread,
      );
    }
    if (_selectedIndex == 2 ||
        (_selectedIndex == 4 && _morePage == _MorePage.engine)) {
      return ExtensionConsole(runtime: widget.runtime, embedded: true);
    }
    if (_selectedIndex == 3) {
      return _AnimePage(
        entries: widget.data.library
            .where((entry) => entry.kind == EntryKind.anime)
            .toList(),
        runtime: widget.runtime,
        onActivity: _recordActivity,
        onMarkUnread: _markUnread,
        onRemove: _removeEntry,
        onOpenBrowse: () => setState(() {
          _selectedIndex = 2;
          _morePage = null;
        }),
      );
    }
    if (_morePage == _MorePage.history) {
      return _HistoryPage(items: widget.data.history);
    }
    if (_morePage == _MorePage.settings) {
      return _SettingsPage(
        data: widget.data,
        onSave: (serverUrl, deviceId) => _saveData(
          widget.data.copyWith(serverUrl: serverUrl, deviceId: deviceId),
        ),
        onDarkModeChanged: (value) =>
            _saveData(widget.data.withDarkMode(value)),
        onSync: _synchronize,
      );
    }
    return _MorePageContent(
      onHistory: () => setState(() => _morePage = _MorePage.history),
      onSettings: () => setState(() => _morePage = _MorePage.settings),
      onEngine: () => setState(() => _morePage = _MorePage.engine),
      pendingSyncCount: widget.data.pendingChanges.length,
    );
  }
}

class _LibraryPage extends StatefulWidget {
  const _LibraryPage({
    required this.entries,
    required this.onActivity,
    required this.onMarkUnread,
    required this.onRemove,
  });

  final List<LibraryEntry> entries;
  final ValueChanged<LibraryEntry> onActivity;
  final ValueChanged<LibraryEntry> onMarkUnread;
  final ValueChanged<LibraryEntry> onRemove;

  @override
  State<_LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<_LibraryPage> {
  String _query = '';
  EntryKind? _kind;

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries.where((entry) {
      final matchesKind = _kind == null || entry.kind == _kind;
      final matchesQuery = entry.title.toLowerCase().contains(_query);
      return matchesKind && matchesQuery;
    }).toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

    return _PageContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('library-search'),
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
            decoration: const InputDecoration(
              hintText: 'Search your library',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              _kindChip('All', null),
              _kindChip('Manga', EntryKind.manga),
              _kindChip('Anime', EntryKind.anime),
            ],
          ),
          const SizedBox(height: 16),
          SectionHeading(title: 'Your library', count: entries.length),
          Expanded(
            child: _EntryList(
              entries: entries,
              emptyTitle: widget.entries.isEmpty
                  ? 'Your library is empty'
                  : 'No entries match',
              emptyMessage: widget.entries.isEmpty
                  ? 'Add manga or anime to keep your reading and watch list here.'
                  : 'Try a different search or filter.',
              onActivity: widget.onActivity,
              onMarkUnread: widget.onMarkUnread,
              onRemove: widget.onRemove,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kindChip(String label, EntryKind? kind) => FilterChip(
        label: Text(label),
        selected: _kind == kind,
        onSelected: (_) => setState(() => _kind = kind),
      );
}

class _UpdatesPage extends StatelessWidget {
  const _UpdatesPage({
    required this.entries,
    required this.onActivity,
    required this.onMarkUnread,
  });

  final List<LibraryEntry> entries;
  final ValueChanged<LibraryEntry> onActivity;
  final ValueChanged<LibraryEntry> onMarkUnread;

  @override
  Widget build(BuildContext context) {
    final updates = entries.where((entry) => entry.unreadCount > 0).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return _PageContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _InfoCard(
            icon: Icons.new_releases_outlined,
            text:
                'Updates lists saved entries with unread chapters or episodes. '
                'Automatic source refresh will be available when the extension '
                'runtime is connected.',
          ),
          const SizedBox(height: 16),
          SectionHeading(title: 'Unread entries', count: updates.length),
          Expanded(
            child: _EntryList(
              entries: updates,
              emptyTitle: 'You are all caught up',
              emptyMessage: 'Unread chapters and episodes will appear here.',
              onActivity: onActivity,
              onMarkUnread: onMarkUnread,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimePage extends StatelessWidget {
  const _AnimePage({
    required this.entries,
    required this.runtime,
    required this.onActivity,
    required this.onMarkUnread,
    required this.onRemove,
    required this.onOpenBrowse,
  });

  final List<LibraryEntry> entries;
  final ExtensionRuntime runtime;
  final ValueChanged<LibraryEntry> onActivity;
  final ValueChanged<LibraryEntry> onMarkUnread;
  final ValueChanged<LibraryEntry> onRemove;
  final VoidCallback onOpenBrowse;

  @override
  Widget build(BuildContext context) {
    return _PageContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InfoCard(
            icon: Icons.movie_outlined,
            text: runtime.isAvailable
                ? 'Anime titles are kept separate from manga. Use the extension '
                    'engine to discover sources and fetch episodes or video streams.'
                : 'Anime has its own library and activity history. Episode and '
                    'stream discovery becomes available when the native extension '
                    'runtime is connected.',
            action: TextButton.icon(
              onPressed: onOpenBrowse,
              icon: const Icon(Icons.extension_outlined),
              label: const Text('Open extensions'),
            ),
          ),
          const SizedBox(height: 16),
          SectionHeading(title: 'Anime library', count: entries.length),
          Expanded(
            child: _EntryList(
              entries: entries,
              emptyTitle: 'No anime entries yet',
              emptyMessage: 'Add an anime entry to start your watch list.',
              onActivity: onActivity,
              onMarkUnread: onMarkUnread,
              onRemove: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryPage extends StatelessWidget {
  const _HistoryPage({required this.items});

  final List<HistoryItem> items;

  @override
  Widget build(BuildContext context) {
    return _PageContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(title: 'Recent activity', count: items.length),
          Expanded(
            child: items.isEmpty
                ? const _EmptyState(
                    icon: Icons.history,
                    title: 'No history yet',
                    message: 'Reading and playback activity will appear here.',
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (context, _) => Divider(
                      height: 4,
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            item.kind == EntryKind.manga
                                ? Icons.menu_book_outlined
                                : Icons.play_circle_outline,
                          ),
                          title: Text(item.title),
                          subtitle: Text(
                            '${item.action} · ${_formatDate(item.occurredAt)}',
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _MorePageContent extends StatelessWidget {
  const _MorePageContent({
    required this.onHistory,
    required this.onSettings,
    required this.onEngine,
    required this.pendingSyncCount,
  });

  final VoidCallback onHistory;
  final VoidCallback onSettings;
  final VoidCallback onEngine;
  final int pendingSyncCount;

  @override
  Widget build(BuildContext context) {
    return _PageContent(
      child: ListView(
        children: [
          Text(
            'Dayo',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Local-first manga and anime reader',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('History'),
                  subtitle: const Text('Recent reading and playback activity'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onHistory,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Settings'),
                  subtitle: Text(
                    pendingSyncCount == 0
                        ? 'Appearance and sync server'
                        : '$pendingSyncCount local changes waiting to sync',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onSettings,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.extension_outlined),
                  title: const Text('Extension engine'),
                  subtitle: const Text('Runtime status and RPC operations'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onEngine,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsPage extends StatefulWidget {
  const _SettingsPage({
    required this.data,
    required this.onSave,
    required this.onDarkModeChanged,
    required this.onSync,
  });

  final WorkspaceData data;
  final Future<void> Function(String serverUrl, String deviceId) onSave;
  final Future<void> Function(bool value) onDarkModeChanged;
  final Future<int> Function() onSync;

  @override
  State<_SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<_SettingsPage> {
  late final _serverController =
      TextEditingController(text: widget.data.serverUrl);
  late final _deviceController =
      TextEditingController(text: widget.data.deviceId);
  bool _saving = false;
  bool _syncing = false;
  String? _message;
  String? _error;

  @override
  void dispose() {
    _serverController.dispose();
    _deviceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final deviceId = _deviceController.text.trim();
    final serverUrl = _serverController.text.trim();
    if (deviceId.isEmpty) {
      setState(() => _error = 'Device ID cannot be empty.');
      return;
    }
    if (serverUrl.isNotEmpty) {
      final uri = Uri.tryParse(serverUrl);
      if (uri == null ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.hasQuery ||
          uri.hasFragment) {
        setState(() {
          _error = 'Enter a valid HTTP or HTTPS base URL without credentials.';
        });
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
      _message = null;
    });
    try {
      await widget.onSave(serverUrl, deviceId);
      if (mounted) setState(() => _message = 'Settings saved on this device.');
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sync() async {
    setState(() {
      _syncing = true;
      _error = null;
      _message = null;
    });
    try {
      final count = await widget.onSync();
      if (mounted) {
        setState(
            () => _message = 'Sync complete. $count server records received.');
      }
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _PageContent(
      child: ListView(
        children: [
          const SectionHeading(title: 'Appearance'),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Dark theme'),
              value: widget.data.darkMode,
              onChanged: (value) => widget.onDarkModeChanged(value),
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeading(title: 'Sync'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const ValueKey('sync-server-url'),
                    controller: _serverController,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Dayo sync server URL',
                      hintText: 'http://127.0.0.1:8080',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('sync-device-id'),
                    controller: _deviceController,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Device ID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sync sends local history, library entries, and appearance '
                    'preferences to the Dayo sync API.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  if (widget.data.lastSyncedAt != null)
                    Text(
                      'Last synced ${_formatDate(widget.data.lastSyncedAt!)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        key: const ValueKey('save-sync-settings'),
                        onPressed: _saving || _syncing ? null : _save,
                        child: Text(_saving ? 'Saving…' : 'Save settings'),
                      ),
                      FilledButton.icon(
                        key: const ValueKey('sync-now'),
                        onPressed: _saving || _syncing ? null : _sync,
                        icon: _syncing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sync),
                        label: Text(_syncing ? 'Syncing…' : 'Sync now'),
                      ),
                    ],
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _message!,
                      key: const ValueKey('settings-message'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      key: const ValueKey('settings-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const _InfoCard(
            icon: Icons.storage_outlined,
            text:
                'Your library and history are stored locally first. Configure a '
                'server above to sync between devices.',
          ),
        ],
      ),
    );
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList({
    required this.entries,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.onActivity,
    required this.onMarkUnread,
    this.onRemove,
  });

  final List<LibraryEntry> entries;
  final String emptyTitle;
  final String emptyMessage;
  final ValueChanged<LibraryEntry> onActivity;
  final ValueChanged<LibraryEntry> onMarkUnread;
  final ValueChanged<LibraryEntry>? onRemove;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return _EmptyState(
        icon: Icons.auto_stories_outlined,
        title: emptyTitle,
        message: emptyMessage,
      );
    }
    return ListView.separated(
      itemCount: entries.length,
      separatorBuilder: (context, _) => Divider(
        height: 4,
        color: Theme.of(context).colorScheme.outlineVariant,
      ),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final isManga = entry.kind == EntryKind.manga;
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Icon(isManga ? Icons.menu_book_outlined : Icons.movie),
            ),
            title:
                Text(entry.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              [
                isManga ? 'Manga' : 'Anime',
                entry.source.isEmpty ? 'Local entry' : entry.source,
                if (entry.unreadCount > 0)
                  '${entry.unreadCount} unread ${isManga ? 'chapters' : 'episodes'}',
              ].join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: isManga
                      ? 'Record reading activity'
                      : 'Record playback activity',
                  onPressed: () => onActivity(entry),
                  icon: Icon(isManga ? Icons.menu_book : Icons.play_arrow),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Entry actions',
                  onSelected: (action) {
                    if (action == 'unread') onMarkUnread(entry);
                    if (action == 'remove') onRemove?.call(entry);
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'unread',
                      child: Text('Add one unread item'),
                    ),
                    if (onRemove != null)
                      const PopupMenuItem(
                        value: 'remove',
                        child: Text('Remove from library'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AddEntryDialog extends StatefulWidget {
  const _AddEntryDialog({required this.initialKind});

  final EntryKind initialKind;

  @override
  State<_AddEntryDialog> createState() => _AddEntryDialogState();
}

class _AddEntryDialogState extends State<_AddEntryDialog> {
  final _titleController = TextEditingController();
  final _sourceController = TextEditingController();
  final _unreadController = TextEditingController(text: '0');
  late EntryKind _kind = widget.initialKind;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _sourceController.dispose();
    _unreadController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    final unreadCount = int.tryParse(_unreadController.text.trim());
    if (title.isEmpty) {
      setState(() => _error = 'Enter a title.');
      return;
    }
    if (unreadCount == null || unreadCount < 0) {
      setState(() => _error = 'Unread count must be a non-negative number.');
      return;
    }
    final now = DateTime.now().toUtc();
    final id = 'local-${now.microsecondsSinceEpoch}-'
        '${Random.secure().nextInt(1 << 32)}';
    Navigator.of(context).pop(
      LibraryEntry(
        id: id,
        title: title,
        kind: _kind,
        source: _sourceController.text.trim(),
        sourceUrl: '',
        unreadCount: unreadCount,
        updatedAt: now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_kind == EntryKind.manga ? 'Add manga' : 'Add anime'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('new-entry-title'),
              controller: _titleController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<EntryKind>(
              key: const ValueKey('new-entry-kind'),
              initialValue: _kind,
              decoration: const InputDecoration(labelText: 'Type'),
              items: const [
                DropdownMenuItem(
                  value: EntryKind.manga,
                  child: Text('Manga'),
                ),
                DropdownMenuItem(
                  value: EntryKind.anime,
                  child: Text('Anime'),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _kind = value);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('new-entry-source'),
              controller: _sourceController,
              decoration: const InputDecoration(labelText: 'Source (optional)'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('new-entry-unread'),
              controller: _unreadController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Unread chapters or episodes',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('save-new-entry'),
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class _PageContent extends StatelessWidget {
  const _PageContent({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.text,
    this.action,
  });

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon),
                  const SizedBox(width: 12),
                  Expanded(child: Text(text)),
                ],
              ),
              if (action != null) ...[
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: action),
              ],
            ],
          ),
        ),
      );
}

String _formatDate(DateTime dateTime) {
  final local = dateTime.toLocal();
  final date =
      '${local.year}-${_twoDigits(local.month)}-${_twoDigits(local.day)}';
  final time = '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
  return '$date $time';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
