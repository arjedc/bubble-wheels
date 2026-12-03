import 'package:carwash_app/screens/booking_screen_new.dart';
import 'package:carwash_app/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

Finder _tomorrow() => find.text(DateFormat('d MMM').format(DateTime.now().add(const Duration(days: 1))));

Future<void> _pump(WidgetTester t, Map<String, dynamic> service) async {
  t.view.physicalSize = const Size(360, 740);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    theme: buildAppTheme(),
    home: BookingScreen(serviceId: 's1', providerId: 'p1', serviceData: service),
  ));
}

FilledButton _bookButton(WidgetTester t) => t.widget<FilledButton>(find.byType(FilledButton));

void main() {
  final premium = {
    'serviceName': 'Premium Car Wash',
    'serviceDescription': 'Exterior wash, interior vacuum and tyre shine',
    'checklist': [
      {'task': 'Exterior wash', 'price': 300},
      {'task': 'Interior vacuum', 'price': 250},
      {'task': 'Tyre shine', 'price': 150},
    ],
  };

  testWidgets('the Book button names the next missing step until the form is complete', (t) async {
    await _pump(t, premium);
    expect(find.text('Choose at least one task'), findsOneWidget);
    expect(_bookButton(t).onPressed, isNull);

    await t.tap(find.text('Exterior wash'));
    await t.pump();
    expect(find.text('₱300'), findsWidgets);
    expect(find.text('Choose a day'), findsOneWidget);

    // Tomorrow, so no slot is in the past.
    await t.tap(_tomorrow());
    await t.pump();
    expect(find.text('Choose a time'), findsOneWidget);

    await t.ensureVisible(find.byType(ChoiceChip).first);
    await t.pumpAndSettle();
    await t.tap(find.byType(ChoiceChip).first);
    await t.pump();
    expect(find.text('Add your address'), findsOneWidget);

    // Typing alone must enable the button (it didn't before).
    await t.ensureVisible(find.byType(TextField));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '12 Mabini St, Quezon City');
    await t.pump();
    expect(find.text('Book'), findsOneWidget);
    expect(_bookButton(t).onPressed, isNotNull);
  });

  testWidgets('a service without a checklist can be booked at its listed price', (t) async {
    await _pump(t, {'serviceName': 'Basic Car Wash', 'totalPrice': 150});
    expect(find.text('What should we do?'), findsNothing);
    expect(find.text('₱150'), findsOneWidget);
    expect(find.text('Choose a day'), findsOneWidget);
  });

  testWidgets('booking form fits a small phone without overflow', (t) async {
    await _pump(t, premium);
    await t.tap(_tomorrow());
    await t.pump();
    expect(t.takeException(), isNull);
  });
}
