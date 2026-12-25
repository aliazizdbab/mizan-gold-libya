import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/merchant_models.dart';
import '../../../data/services/github_update_service.dart';

Future<void> showGitHubUpdateDialog({
  required BuildContext context,
  required AppUpdateInfo info,
  required GitHubUpdateService updater,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _UpdateDialogContent(info: info, updater: updater),
  );
}

class _UpdateDialogContent extends StatefulWidget {
  const _UpdateDialogContent({
    required this.info,
    required this.updater,
  });

  final AppUpdateInfo info;
  final GitHubUpdateService updater;

  @override
  State<_UpdateDialogContent> createState() => _UpdateDialogContentState();
}

class _UpdateDialogContentState extends State<_UpdateDialogContent> {
  bool _downloading = false;
  double _progress = 0;
  String? _statusMessage;

  Future<void> _startUpdate() async {
    setState(() {
      _downloading = true;
      _progress = 0;
      _statusMessage = null;
    });
    try {
      final msg = await widget.updater.downloadAndInstall(
        info: widget.info,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (mounted) {
        setState(() {
          _downloading = false;
          _statusMessage = msg;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _statusMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final info = widget.info;
    final sizeMb = info.apkSizeBytes != null
        ? '${(info.apkSizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB'
        : null;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.system_update_alt_rounded,
              color: AppColors.goldPrimary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              info.isUpdateAvailable
                  ? s.t('تحديث جديد متاح من GitHub!', 'New GitHub Update!')
                  : s.t('التطبيق محدث لآخر إصدار', 'App is up to date'),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${s.t('الإصدار الحالي', 'Current')}: v${info.currentVersion}  →  ${s.t('الأحدث', 'Latest')}: ${info.tagName}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (sizeMb != null) ...[
              const SizedBox(height: 4),
              Text('${s.t('حجم ملف APK', 'APK Size')}: $sizeMb',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 12),
            Text(
              s.t('ملاحظات الإصدار:', 'Release Notes:'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(info.releaseNotes, style: const TextStyle(fontSize: 12.5)),
            ),
            if (_downloading) ...[
              const SizedBox(height: 14),
              LinearProgressIndicator(value: _progress > 0 ? _progress : null),
              const SizedBox(height: 6),
              Text(
                '${s.t('جاري تحميل التحديث', 'Downloading update')}... ${(_progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(fontSize: 12),
              ),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _statusMessage!,
                style: const TextStyle(fontSize: 12, color: AppColors.goldBright),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final uri = Uri.tryParse(info.htmlUrl);
            if (uri != null) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          },
          child: Text(s.t('فتح GitHub', 'Open GitHub')),
        ),
        TextButton(
          onPressed: _downloading ? null : () => Navigator.pop(context),
          child: Text(s.t('إغلاق', 'Close')),
        ),
        if (info.isUpdateAvailable)
          ElevatedButton.icon(
            onPressed: _downloading ? null : _startUpdate,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(
              GitHubUpdateService.supportsInAppApkInstall &&
                      info.apkDownloadUrl != null
                  ? s.t('تحميل وتثبيت الآن', 'Download & Install')
                  : s.t('تنزيل الإصدار', 'Download Release'),
            ),
          ),
      ],
    );
  }
}
