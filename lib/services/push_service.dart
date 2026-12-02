import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Every install subscribes to this topic, so a Firebase console campaign
/// sent to topic `all_users` reaches everyone (e.g. "Update available").
const String allUsersTopic = 'all_users';

class PushService {
  PushService._();

  static bool _started = false;

  /// Asks for notification permission (Android 13+ blocks notifications
  /// until the user allows them) and subscribes to [allUsersTopic].
  static Future<void> init(GlobalKey<ScaffoldMessengerState> messengerKey) async {
    if (_started || kIsWeb) return;
    _started = true;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      await messaging.subscribeToTopic(allUsersTopic);

      // Android only shows notifications itself while the app is in the
      // background; while it's open, show them as a snackbar.
      FirebaseMessaging.onMessage.listen((message) {
        final n = message.notification;
        if (n == null) return;
        messengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text([n.title, n.body].whereType<String>().join('\n')),
            duration: const Duration(seconds: 5),
          ),
        );
      });
    } catch (e) {
      debugPrint('Push setup skipped: $e');
    }
  }
}
