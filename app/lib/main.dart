import 'package:material_ui/material_ui.dart';

import 'src/extension_console.dart';
import 'src/runtime/extension_runtime.dart';

void main() {
  runApp(const DayoApp());
}

class DayoApp extends StatelessWidget {
  const DayoApp({
    super.key,
    this.runtime,
  });

  final ExtensionRuntime? runtime;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dayo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B5CE7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: ExtensionConsole(
        runtime: runtime ?? const UnavailableExtensionRuntime(),
      ),
    );
  }
}
