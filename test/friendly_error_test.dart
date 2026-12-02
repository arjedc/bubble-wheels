import 'dart:async';

import 'package:carwash_app/utils/friendly_error.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('wrong password on newer Firebase projects gets a clear message', () {
    final e = FirebaseAuthException(code: 'invalid-credential');
    expect(friendlyError(e), 'Email or password is incorrect.');
  });

  test('offline errors say to check the connection', () {
    expect(friendlyError(FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')), contains('connection'));
    expect(friendlyError(TimeoutException('slow')), contains('connection'));
  });

  test('messages written for users pass through unchanged', () {
    expect(friendlyError(const UserMessage('Owner account not found')), 'Owner account not found');
  });

  test('unknown errors never leak technical text', () {
    final msg = friendlyError(StateError('Bad state: field does not exist within the DocumentSnapshotPlatform'));
    expect(msg, 'Something went wrong. Please try again.');
  });
}
