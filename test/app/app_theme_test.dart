import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_planner_flutter_challenge/app/app_theme.dart';

void main() {
  testWidgets(
    'the app bar casts a shadow and keeps its colour when scrolling',
    (tester) async {
      final theme = buildAppTheme();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            appBar: AppBar(title: const Text('Title')),
            body: ListView(
              children: const [SizedBox(height: 5000, child: Text('Content'))],
            ),
          ),
        ),
      );

      void expectElevated() {
        final bar = tester.widget<Material>(
          find
              .descendant(
                of: find.byType(AppBar),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(bar.color, theme.colorScheme.surface);
        expect(bar.elevation, greaterThan(0));
        // Material 3 app bars have a transparent shadow by default.
        expect(bar.shadowColor?.a, 1);
      }

      expectElevated();
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expectElevated();
    },
  );
}
