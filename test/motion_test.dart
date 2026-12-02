import 'package:carwash_app/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {bool reduced = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Scaffold(body: child),
      ),
    );

double _opacity(WidgetTester t) => t.widget<Opacity>(find.byType(Opacity).first).opacity;

void main() {
  testWidgets('FadeSlideIn starts hidden and ends fully visible', (t) async {
    await t.pumpWidget(_app(const FadeSlideIn(index: 2, child: Text('card'))));
    expect(_opacity(t), 0);
    await t.pumpAndSettle(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(_opacity(t), 1);
    expect(find.text('card'), findsOneWidget);
  });

  testWidgets('FadeSlideIn shows instantly when animations are turned off', (t) async {
    await t.pumpWidget(_app(const FadeSlideIn(child: Text('card')), reduced: true));
    await t.pump();
    expect(_opacity(t), 1);
  });

  testWidgets('Pressable still passes taps through', (t) async {
    var taps = 0;
    await t.pumpWidget(_app(Pressable(child: ElevatedButton(onPressed: () => taps++, child: const Text('Book')))));
    await t.tap(find.text('Book'));
    await t.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('FadeIndexedStack switches tabs and keeps their state', (t) async {
    final controller = TextEditingController();
    Widget stack(int i) => _app(FadeIndexedStack(index: i, children: [
          TextField(controller: controller),
          const Text('tab two'),
        ]));

    await t.pumpWidget(stack(0));
    await t.enterText(find.byType(TextField), 'kept');
    await t.pumpWidget(stack(1));
    await t.pumpAndSettle();
    expect(find.text('tab two'), findsOneWidget);
    await t.pumpWidget(stack(0));
    await t.pumpAndSettle();
    expect(controller.text, 'kept');
  });
}
