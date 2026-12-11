import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'runtime/extension_runtime.dart';
import 'widgets/section_heading.dart';

const extensionMethods = <String>[
  'listSources',
  'fetchPopular',
  'fetchLatest',
  'searchEntries',
  'getEntryDetails',
  'getChapterList',
  'getPageList',
  'getEpisodeList',
  'getVideoList',
];

class ExtensionConsole extends StatefulWidget {
  const ExtensionConsole({
    required this.runtime,
    this.embedded = false,
    super.key,
  });

  final ExtensionRuntime runtime;
  final bool embedded;

  @override
  State<ExtensionConsole> createState() => _ExtensionConsoleState();
}

class _ExtensionConsoleState extends State<ExtensionConsole> {
  final _jarPathController = TextEditingController();
  final _argumentsController = TextEditingController(text: '{}');
  String _method = 'fetchPopular';
  String? _result;
  String? _error;
  bool _isRunning = false;

  @override
  void dispose() {
    _jarPathController.dispose();
    _argumentsController.dispose();
    super.dispose();
  }

  Future<void> _invoke() async {
    final jarPath = _jarPathController.text.trim();
    if (jarPath.isEmpty) {
      setState(() {
        _error = 'Enter a path to an extension JAR.';
        _result = null;
      });
      return;
    }

    late final Map<String, Object?> arguments;
    try {
      final decoded = jsonDecode(_argumentsController.text);
      if (decoded is! Map<String, dynamic>) {
        setState(() {
          _error = 'Arguments must be a JSON object.';
          _result = null;
        });
        return;
      }
      arguments = decoded.map((key, value) => MapEntry(key, value));
    } on FormatException catch (error) {
      setState(() {
        _error = 'Invalid arguments JSON: ${error.message}';
        _result = null;
      });
      return;
    }

    setState(() {
      _isRunning = true;
      _error = null;
      _result = null;
    });

    try {
      final response = await widget.runtime.invoke(
        ExtensionRequest(
          jarPath: jarPath,
          method: _method,
          arguments: arguments,
        ),
      );
      final decodedResponse = jsonDecode(response);
      final formatted =
          const JsonEncoder.withIndent('  ').convert(decodedResponse);
      if (!mounted) return;
      setState(() => _result = formatted);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isRunning = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Row(
                children: [
                  Icon(Icons.auto_stories),
                  SizedBox(width: 12),
                  Text('Dayo'),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(
                    child: Chip(
                      avatar: Icon(
                        Icons.circle,
                        size: 12,
                        color: widget.runtime.isAvailable
                            ? colors.primary
                            : colors.error,
                      ),
                      label: Text(
                        widget.runtime.isAvailable
                            ? 'Runtime connected'
                            : 'Runtime not connected',
                      ),
                    ),
                  ),
                ),
              ],
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Extension test console',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Choose an extension, call a host RPC operation, and inspect '
                'its JSON response.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              _buildRuntimeNotice(context),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionHeading(
                        title: 'Request',
                        trailing: Text(_method),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        key: const ValueKey('jar-path-input'),
                        controller: _jarPathController,
                        decoration: const InputDecoration(
                          labelText: 'Extension JAR path',
                          hintText: '/path/to/extension.jar',
                          prefixIcon: Icon(Icons.folder_open),
                          border: OutlineInputBorder(),
                        ),
                        autocorrect: false,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        key: const ValueKey('method-selector'),
                        initialValue: _method,
                        decoration: const InputDecoration(
                          labelText: 'Operation',
                          border: OutlineInputBorder(),
                        ),
                        items: extensionMethods
                            .map(
                              (method) => DropdownMenuItem(
                                value: method,
                                child: Text(method),
                              ),
                            )
                            .toList(),
                        onChanged: _isRunning
                            ? null
                            : (method) {
                                if (method != null) {
                                  setState(() => _method = method);
                                }
                              },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        key: const ValueKey('arguments-input'),
                        controller: _argumentsController,
                        minLines: 3,
                        maxLines: 8,
                        decoration: const InputDecoration(
                          labelText: 'Arguments (JSON object)',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                        ),
                        autocorrect: false,
                        enableSuggestions: false,
                        keyboardType: TextInputType.multiline,
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          key: const ValueKey('invoke-button'),
                          onPressed: _isRunning ? null : _invoke,
                          icon: _isRunning
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.play_arrow),
                          label:
                              Text(_isRunning ? 'Running…' : 'Run operation'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_error case final error?) _buildError(context, error),
              if (_result case final result?) _buildResult(context, result),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRuntimeNotice(BuildContext context) {
    final isAvailable = widget.runtime.isAvailable;
    return Material(
      color: isAvailable
          ? Theme.of(context).colorScheme.primaryContainer
          : Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(isAvailable ? Icons.check_circle_outline : Icons.info_outline),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAvailable ? 'Runtime connected' : 'Runtime not connected',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAvailable
                        ? 'The native extension runtime is connected.'
                        : 'The Flutter console is a UI scaffold. The JNI/FFI '
                            'extension runtime is not connected, so requests '
                            'are not executed yet.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, String error) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(title: 'Request failed'),
            const SizedBox(height: 8),
            SelectableText(error),
          ],
        ),
      ),
    );
  }

  Widget _buildResult(BuildContext context, String result) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(title: 'JSON response'),
            const SizedBox(height: 12),
            SelectableText(
              result,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ],
        ),
      ),
    );
  }
}
