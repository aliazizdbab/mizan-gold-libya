import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

bool get isAndroidPlatform => Platform.isAndroid;

/// Streams an APK release asset from GitHub to local cache with live progress
/// reporting and opens Android's native package installer.
Future<String> downloadAndInstallApk({
  required String downloadUrl,
  required String fileName,
  required void Function(double progress) onProgress,
}) async {
  if (!Platform.isAndroid) {
    onProgress(1.0);
    final uri = Uri.tryParse(downloadUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return 'تم فتح صفحة الإصدار للتحديث.';
  }

  final client = http.Client();
  try {
    final request = http.Request('GET', Uri.parse(downloadUrl));
    request.headers['Accept'] = 'application/octet-stream';
    final response = await client.send(request);
    if (response.statusCode != 200) {
      throw Exception('فشل تحميل ملف التحديث (HTTP ${response.statusCode})');
    }

    final contentLength = response.contentLength ?? 0;
    final dir = await getTemporaryDirectory();
    final safeName = fileName.endsWith('.apk') ? fileName : '$fileName.apk';
    final file = File(p.join(dir.path, safeName));
    final sink = file.openWrite();

    int received = 0;
    await for (final chunk in response.stream) {
      sink.add(chunk);
      received += chunk.length;
      if (contentLength > 0) {
        onProgress((received / contentLength).clamp(0.0, 1.0));
      }
    }
    await sink.flush();
    await sink.close();
    onProgress(1.0);

    final result = await OpenFilex.open(
      file.path,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      return 'تم التحميل إلى ${file.path} — افتحه يدوياً للتثبيت (${result.message}).';
    }
    return 'تم تحميل التحديث وفتح مثبت أندرويد بنجاح.';
  } finally {
    client.close();
  }
}
