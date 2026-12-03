import 'package:carwash_app/screens/booking_screen_new.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester t, Map<String, dynamic> service) async {
  t.view.physicalSize = const Size(400, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: BookingScreen(serviceId: 's1', providerId: 'p1', serviceData: service)));
}

void main() {
  testWidgets('a service without a checklist shows its listed price instead of being unbookable', (t) async {
    await _pump(t, {'serviceName': 'Basic Car Wash', 'totalPrice': 150});
    expect(find.text('This service is booked as a whole'), findsOneWidget);
    expect(find.text('₱150.00'), findsOneWidget);
  });

  testWidgets('typing the address rebuilds the form', (t) async {
    await _pump(t, {
      'serviceName': 'Premium Car Wash',
      'checklist': [
        {'task': 'Exterior wash', 'price': 300},
      ],
    });
    await t.tap(find.text('Exterior wash'));
    await t.pump();
    expect(find.text('₱300.00'), findsOneWidget);
    // Without a day and time the button still asks for them, but typing must not throw
    // and must leave the address in place for the next rebuild.
    await t.enterText(find.byType(TextField), '12 Mabini St');
    await t.pump();
    expect(find.text('12 Mabini St'), findsOneWidget);
    expect(find.text('Select date, time & tasks'), findsOneWidget);
  });
}
