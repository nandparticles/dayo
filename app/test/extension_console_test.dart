import 'package:dayo_app/main.dart';
import 'package:dayo_app/src/data/workspace_data.dart';
import 'package:dayo_app/src/runtime/extension_runtime.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> openBrowse(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('nav-browse')));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'shows that the native extension runtime is not connected',
    (tester) async {
      await tester.pumpWidget(
        DayoApp(store: MemoryWorkspaceStore()),
      );
      await tester.pumpAndSettle();
      await openBrowse(tester);

      expect(find.text('Extension test console'), findsOneWidget);
      expect(find.text('Runtime not connected'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('jar-path-input')),
        '../keiyoushi/tachiyomi-en.allanime-v1.6.32.jar',
      );
      final invokeButton = find.byKey(const ValueKey('invoke-button'));
      await tester.ensureVisible(invokeButton);
      await tester.pumpAndSettle();
      await tester.tap(invokeButton);
      await tester.pumpAndSettle();

      expect(find.text('Request failed'), findsOneWidget);
      expect(
        find.textContaining('No extension request was executed.'),
        findsOneWidget,
      );
      expect(find.text('JSON response'), findsNothing);
    },
  );

  testWidgets(
    'submits the selected operation and renders JSON',
    (tester) async {
      final runtime = _RecordingRuntime();
      await tester.pumpWidget(
        DayoApp(runtime: runtime, store: MemoryWorkspaceStore()),
      );
      await tester.pumpAndSettle();
      await openBrowse(tester);

      await tester.enterText(
        find.byKey(const ValueKey('jar-path-input')),
        '/tmp/fixture.jar',
      );
      await tester.enterText(
        find.byKey(const ValueKey('arguments-input')),
        '{"page":1}',
      );
      final invokeButton = find.byKey(const ValueKey('invoke-button'));
      await tester.ensureVisible(invokeButton);
      await tester.pumpAndSettle();
      await tester.tap(invokeButton);
      await tester.pumpAndSettle();

      expect(runtime.lastRequest?.method, 'fetchPopular');
      expect(runtime.lastRequest?.jarPath, '/tmp/fixture.jar');
      expect(runtime.lastRequest?.arguments, {'page': 1});
      expect(find.text('JSON response'), findsOneWidget);
      expect(find.textContaining('"mangas": []'), findsOneWidget);
    },
  );

  testWidgets(
    'rejects invalid arguments before calling the runtime',
    (tester) async {
      final runtime = _RecordingRuntime();
      await tester.pumpWidget(
        DayoApp(runtime: runtime, store: MemoryWorkspaceStore()),
      );
      await tester.pumpAndSettle();
      await openBrowse(tester);

      await tester.enterText(
        find.byKey(const ValueKey('jar-path-input')),
        '/tmp/fixture.jar',
      );
      await tester.enterText(
        find.byKey(const ValueKey('arguments-input')),
        '{invalid',
      );
      final invokeButton = find.byKey(const ValueKey('invoke-button'));
      await tester.ensureVisible(invokeButton);
      await tester.pumpAndSettle();
      await tester.tap(invokeButton);
      await tester.pumpAndSettle();

      expect(runtime.lastRequest, isNull);
      expect(find.text('Request failed'), findsOneWidget);
      expect(find.textContaining('Invalid arguments JSON'), findsOneWidget);
    },
  );
}

class _RecordingRuntime implements ExtensionRuntime {
  ExtensionRequest? lastRequest;

  @override
  bool get isAvailable => true;

  @override
  Future<String> invoke(ExtensionRequest request) async {
    lastRequest = request;
    return '{"mangas":[],"hasNextPage":false}';
  }
}
