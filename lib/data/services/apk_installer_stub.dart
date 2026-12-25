import 'package:url_launcher/url_launcher.dart';

/// Web/fallback installer that opens the GitHub Release URL in the browser.
Future<String> downloadAndInstallApk({
  required String downloadUrl,
  required String fileName,
  required void Function(double progress) onProgress,
}) async {
  onProgress(1.0);
  final uri = Uri.tryParse(downloadUrl);
  if (uri != null) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
  return 'تم فتح رابط التحميل في المتصفح.';
}

bool get isAndroidPlatform => false;
