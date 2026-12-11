import 'package:dayo_app/main.dart';
import 'package:dayo_app/src/data/workspace_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('library updates and history share local entry state', (
    tester,
  ) async {
    await tester.pumpWidget(DayoApp(store: MemoryWorkspaceStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('add-library-entry')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-entry-title')),
      'Local manga',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-entry-unread')),
      '2',
    );
    await tester.tap(find.byKey(const ValueKey('save-new-entry')));
    await tester.pumpAndSettle();

    expect(find.text('Local manga'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav-updates')));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 unread chapters'), findsOneWidget);

    await tester.tap(find.byTooltip('Record reading activity'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 unread chapters'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Reading activity'), findsOneWidget);
  });

  testWidgets('anime tab adds and filters anime entries natively', (
    tester,
  ) async {
    await tester.pumpWidget(DayoApp(store: MemoryWorkspaceStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-anime')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-anime-entry')));
    await tester.pumpAndSettle();
    expect(find.text('Add anime'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('new-entry-title')),
      'Local anime',
    );
    await tester.tap(find.byKey(const ValueKey('save-new-entry')));
    await tester.pumpAndSettle();

    expect(find.text('Local anime'), findsOneWidget);
    expect(find.text('Anime library'), findsOneWidget);
  });
}
