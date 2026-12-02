import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Throw this when the message is already written for the user.
class UserMessage implements Exception {
  final String message;
  const UserMessage(this.message);
  @override
  String toString() => message;
}

/// Turns an exception into a sentence a customer can act on.
/// The raw error still goes to the debug log for developers.
String friendlyError(Object? error) {
  debugPrint('Error shown to user: $error');
  if (error is UserMessage) return error.message;

  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'That email address doesn\'t look right.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try signing in.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'requires-recent-login':
        return 'For your security, please sign out and sign in again, then retry.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
    }
  }

  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You don\'t have permission to do that.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Can\'t reach the server. Check your connection and try again.';
      case 'not-found':
        return 'That item no longer exists.';
      case 'failed-precondition':
        return 'This list isn\'t ready yet. Please try again shortly.';
      case 'already-exists':
        return 'That already exists.';
    }
  }

  if (error is TimeoutException) {
    return 'This is taking too long. Check your connection and try again.';
  }

  return 'Something went wrong. Please try again.';
}
