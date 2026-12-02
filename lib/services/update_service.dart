import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../colors.dart';

/// Compares this install's build number with the Firestore doc
/// `app_config/version`:
///
///   latestBuild  (int)    newest build; older installs get an "Update" prompt
///   minBuild     (int)    older installs are blocked until they update
///   downloadUrl  (string) where the new APK lives
///   notes        (string, optional) what's new
///
/// Missing doc, missing fields or no network: the app carries on silently.
class UpdateService {
  UpdateService._();

  static bool _shown = false;

  static Future<void> check(GlobalKey<NavigatorState> navigatorKey) async {
    if (_shown) return;
    try {
      final info = await PackageInfo.fromPlatform();
      final current = int.tryParse(info.buildNumber) ?? 0;

      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('version')
          .get()
          .timeout(const Duration(seconds: 8));
      final data = doc.data();
      if (data == null) return;

      final latest = (data['latestBuild'] as num?)?.toInt() ?? 0;
      final minimum = (data['minBuild'] as num?)?.toInt() ?? 0;
      final url = data['downloadUrl'] as String?;
      if (current >= latest || url == null || url.isEmpty) return;

      final context = navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      _shown = true;
      await showDialog<void>(
        context: context,
        barrierDismissible: current >= minimum,
        builder: (_) => _UpdateDialog(
          version: info.version,
          notes: data['notes'] as String?,
          url: url,
          required: current < minimum,
        ),
      );
    } catch (e) {
      debugPrint('Update check skipped: $e');
    }
  }
}

class _UpdateDialog extends StatelessWidget {
  final String version;
  final String? notes;
  final String url;
  final bool required;

  const _UpdateDialog({required this.version, required this.notes, required this.url, required this.required});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !required,
      child: AlertDialog(
        icon: const Icon(Icons.system_update, color: AppColors.primaryBlue, size: 36),
        title: Text(required ? 'Update required' : 'Update available'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(required
                ? 'This version ($version) is no longer supported. Please install the latest version to keep booking.'
                : 'A newer version of Bubble Wheels is ready. You have $version.'),
            if (notes != null && notes!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text("What's new", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(notes!, style: const TextStyle(color: AppColors.textSecondary)),
            ],
          ],
        ),
        actions: [
          if (!required) TextButton(onPressed: () => Navigator.pop(context), child: const Text('Later')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryBlue),
            onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            child: const Text('Download update'),
          ),
        ],
      ),
    );
  }
}
