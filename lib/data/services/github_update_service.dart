import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import '../../domain/models/merchant_models.dart';
import 'apk_installer_stub.dart'
    if (dart.library.io) 'apk_installer_io.dart' as installer;

/// Checks GitHub Releases for newer versions of Mizan Gold Libya and supports
/// direct in-app APK download & installation on Android.
class GitHubUpdateService {
  GitHubUpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static bool get supportsInAppApkInstall => installer.isAndroidPlatform;

  Future<String> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '1.0.0';
    }
  }

  /// Compares semantic versions (e.g., "1.2.0" vs "1.1.9" or "v1.2.0+3").
  /// Returns > 0 if [latest] is newer than [current].
  static int compareSemVer(String latest, String current) {
    List<int> parse(String v) {
      final clean = v.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
      final parts = clean.split('-').first.split('.');
      return [
        for (int i = 0; i < 3; i++)
          i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
      ];
    }

    final a = parse(latest);
    final b = parse(current);
    for (int i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return 0;
  }

  Future<AppUpdateInfo> checkForUpdate({
    required String owner,
    required String repo,
  }) async {
    final currentVersion = await getCurrentVersion();
    final cleanOwner = owner.trim();
    final cleanRepo = repo.trim();
    final uri = Uri.parse(
      'https://api.github.com/repos/$cleanOwner/$cleanRepo/releases/latest',
    );

    final response = await _client.get(
      uri,
      headers: const {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'MizanGoldLibya-Updater',
      },
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 404) {
      return AppUpdateInfo(
        currentVersion: currentVersion,
        latestVersion: currentVersion,
        tagName: 'v$currentVersion',
        releaseTitle: 'الإصدار الحالي',
        releaseNotes: 'لا توجد إصدارات منشورة بعد على GitHub.',
        htmlUrl: 'https://github.com/$cleanOwner/$cleanRepo/releases',
        isUpdateAvailable: false,
      );
    }

    if (response.statusCode != 200) {
      throw Exception('تعذر التحقق من تحديثات GitHub (HTTP ${response.statusCode})');
    }

    final map = jsonDecode(response.body) as Map<String, dynamic>;
    final tagName = (map['tag_name'] as String?) ?? 'v$currentVersion';
    final latestVersion = tagName.replaceFirst(RegExp(r'^[vV]'), '');
    final title = (map['name'] as String?)?.trim();
    final body = (map['body'] as String?) ?? '';
    final htmlUrl = (map['html_url'] as String?) ??
        'https://github.com/$cleanOwner/$cleanRepo/releases';
    final publishedAt = DateTime.tryParse((map['published_at'] as String?) ?? '');

    String? apkUrl;
    String? apkName;
    int? apkSize;
    final assets = (map['assets'] as List<dynamic>?) ?? const [];
    for (final raw in assets) {
      final asset = raw as Map<String, dynamic>;
      final name = (asset['name'] as String?) ?? '';
      if (name.toLowerCase().endsWith('.apk')) {
        apkUrl = asset['browser_download_url'] as String?;
        apkName = name;
        apkSize = (asset['size'] as num?)?.toInt();
        break;
      }
    }

    final isNewer = compareSemVer(latestVersion, currentVersion) > 0;

    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      tagName: tagName,
      releaseTitle: (title == null || title.isEmpty) ? tagName : title,
      releaseNotes: body.trim().isEmpty
          ? 'تحديث جديد لتحسين الأداء والميزات.'
          : body.trim(),
      htmlUrl: htmlUrl,
      isUpdateAvailable: isNewer,
      apkDownloadUrl: apkUrl,
      apkFileName: apkName,
      apkSizeBytes: apkSize,
      publishedAt: publishedAt,
    );
  }

  Future<String> downloadAndInstall({
    required AppUpdateInfo info,
    required void Function(double progress) onProgress,
  }) {
    final targetUrl = info.apkDownloadUrl ?? info.htmlUrl;
    final fileName = info.apkFileName ?? 'mizan-gold-libya-${info.latestVersion}.apk';
    return installer.downloadAndInstallApk(
      downloadUrl: targetUrl,
      fileName: fileName,
      onProgress: onProgress,
    );
  }
}
