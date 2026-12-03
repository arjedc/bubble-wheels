// Renders key screens to PNGs for a visual check:
//   flutter test test_shots --update-goldens
// Output lands in test_shots/out/. Not part of the normal test run.
import 'dart:io';

import 'package:carwash_app/screens/auth_screen.dart';
import 'package:carwash_app/screens/booking_screen_new.dart';
import 'package:carwash_app/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

const _fonts = 'D:/flutter_windows_3.29.0-stable/flutter/bin/cache/artifacts/material_fonts';

Future<void> _loadFonts() async {
  final roboto = FontLoader('Roboto');
  for (final w in ['regular', 'medium', 'bold']) {
    roboto.addFont(Future.value(ByteData.sublistView(File('$_fonts/roboto-$w.ttf').readAsBytesSync())));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File('$_fonts/materialicons-regular.otf').readAsBytesSync())));
  await icons.load();
}

Future<void> _shot(WidgetTester t, Widget screen, String name, {Future<void> Function()? act}) async {
  t.view.physicalSize = const Size(1080, 2220);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: buildAppTheme(), home: screen));
  await t.pumpAndSettle();
  if (act != null) await act();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
}

void main() {
  setUpAll(_loadFonts);

  final premium = {
    'serviceName': 'Premium Car Wash',
    'serviceDescription': 'Exterior wash, interior vacuum and tyre shine.',
    'checklist': [
      {'task': 'Exterior wash', 'price': 300},
      {'task': 'Interior vacuum', 'price': 250},
      {'task': 'Tyre shine', 'price': 150},
    ],
  };

  testWidgets('sign in', (t) => _shot(t, const AuthScreen(), 'auth_signin'));

  testWidgets('sign up as owner', (t) => _shot(t, const AuthScreen(), 'auth_signup', act: () async {
        await t.tap(find.text('Create an account'));
        await t.pumpAndSettle();
        await t.tap(find.text('Offer washes'));
        await t.pumpAndSettle();
      }));

  testWidgets('booking empty', (t) => _shot(t, BookingScreen(serviceId: 's', providerId: 'p', serviceData: premium), 'booking_empty'));

  testWidgets('booking filled', (t) => _shot(t, BookingScreen(serviceId: 's', providerId: 'p', serviceData: premium), 'booking_filled',
          act: () async {
        await t.tap(find.text('Exterior wash'));
        await t.tap(find.text('Tyre shine'));
        await t.tap(find.text(DateFormat('d MMM').format(DateTime.now().add(const Duration(days: 1)))));
        await t.pumpAndSettle();
      }));
}
