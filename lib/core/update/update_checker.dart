import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../utils/open_external.dart';

/// A release published on the website at `/app/android.json`:
/// `{"versionCode": 5, "versionName": "1.2.0", "url": "https://…/homes.apk",
///   "notes": "…", "minVersionCode": 3}`.
class AppRelease {
  const AppRelease({
    required this.versionCode,
    required this.versionName,
    required this.url,
    this.notes = '',
    this.minVersionCode = 0,
  });
  final int versionCode;
  final String versionName;
  final Uri url;
  final String notes;

  /// Installs older than this must update before carrying on.
  final int minVersionCode;

  static AppRelease? tryParse(Object? json) {
    if (json is! Map) return null;
    final code = json['versionCode'];
    final url = Uri.tryParse('${json['url'] ?? ''}');
    if (code is! int || url == null || url.scheme != 'https') return null;
    return AppRelease(
      versionCode: code,
      versionName: '${json['versionName'] ?? ''}',
      url: url,
      notes: '${json['notes'] ?? ''}',
      minVersionCode:
          json['minVersionCode'] is int ? json['minVersionCode'] as int : 0,
    );
  }
}

/// Android builds are installed from the website, not a store, so the app
/// looks for a newer APK itself and offers it once per version.
class UpdateChecker {
  static const _dismissedKey = 'homes_update_dismissed_v1';
  static bool _checked = false;

  static Uri get feed =>
      Uri.parse(AppConfig.websiteUrl).resolve('/app/android.json');

  /// Checks once per launch. Only release Android builds check, so tests,
  /// debug runs and the web build never hit the network for this.
  static bool get enabled =>
      !kIsWeb &&
      kReleaseMode &&
      defaultTargetPlatform == TargetPlatform.android;

  /// The newest published release, or null when offline or the feed is bad.
  static Future<AppRelease?> fetchLatest({http.Client? client}) async {
    try {
      final response = await (client ?? http.Client())
          .get(feed)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      return AppRelease.tryParse(jsonDecode(response.body));
    } catch (_) {
      return null;
    }
  }

  static Future<int> installedBuild() async {
    final info = await PackageInfo.fromPlatform();
    return int.tryParse(info.buildNumber) ?? 0;
  }

  /// Opens the APK download. Used by the prompt and by Settings.
  static Future<void> install(BuildContext context, AppRelease release) =>
      openExternal(context, release.url);

  static Future<void> maybePrompt(BuildContext context,
      {http.Client? client}) async {
    if (_checked || !enabled) return;
    _checked = true;
    try {
      final release = await fetchLatest(client: client);
      if (release == null) return;
      final current = await installedBuild();
      if (release.versionCode <= current) return;
      final forced = current < release.minVersionCode;
      final prefs = await SharedPreferences.getInstance();
      if (!forced && prefs.getInt(_dismissedKey) == release.versionCode) {
        return;
      }
      if (!context.mounted) return;
      final update = await showDialog<bool>(
        context: context,
        barrierDismissible: !forced,
        builder: (context) => PopScope(
          canPop: !forced,
          child: AlertDialog(
            icon: const Icon(Icons.system_update_outlined),
            title:
                Text(forced ? 'Please update Homes' : 'A new Homes is ready'),
            content: Text([
              'Version ${release.versionName} is available.',
              if (release.notes.isNotEmpty) release.notes,
              if (forced) 'This version is no longer supported.',
              if (!forced) 'You can also update any time from Settings.',
            ].join('\n\n')),
            actions: [
              if (!forced)
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Later')),
              FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Update')),
            ],
          ),
        ),
      );
      if (update == true) {
        if (context.mounted) await install(context, release);
      } else {
        await prefs.setInt(_dismissedKey, release.versionCode);
      }
    } catch (_) {
      // Offline or a bad feed: never block the app over an update check.
    }
  }
}
