import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/market_api_service.dart';
import '../../../domain/models/metal_models.dart';
import '../../core/app_controller.dart';
import '../../core/widgets/gold_card.dart';
import '../../core/widgets/update_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _apiKeyCtrl;
  late TextEditingController _ghOwnerCtrl;
  late TextEditingController _ghRepoCtrl;

  @override
  void initState() {
    super.initState();
    final st = widget.controller.settings;
    _apiKeyCtrl = TextEditingController(text: st.customApiKey);
    _ghOwnerCtrl = TextEditingController(text: st.githubOwner);
    _ghRepoCtrl = TextEditingController(text: st.githubRepo);
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _ghOwnerCtrl.dispose();
    _ghRepoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = widget.controller;
    final st = c.settings;
    final sp = st.spreadConfig;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // 1. Mode, Language, Theme
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('الوضع والواجهة واللغة', 'Mode, Appearance & Language'),
                icon: Icons.tune_rounded,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('تفعيل وضع التاجر / الصائغ', 'Merchant / Jeweler Mode')),
                subtitle: Text(
                  s.t('يفتح تبويب التاجر الكامل (اللوحة اليومية، الإيصالات، القوالب، والدفتر)',
                      'Unlocks Daily Price Board, PDF Quotes, Spread Templates & Ledger'),
                  style: const TextStyle(fontSize: 11.5),
                ),
                value: st.isMerchantMode,
                onChanged: (_) => c.toggleMerchantMode(),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('الوضع الداكن الذهبي الفاخر', 'Luxury Dark Gold Theme')),
                value: st.isDarkMode,
                onChanged: (_) => c.toggleTheme(),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('اللغة العربية (مصطلحات السوق الليبي)', 'Arabic Language (RTL)')),
                subtitle: Text(st.isArabic ? 'العربية (RTL)' : 'English (LTR)'),
                value: st.isArabic,
                onChanged: (_) => c.toggleLanguage(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Formula Precision & Spread Customization
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('دقة المعادلة وهوامش التفاوض', 'Math Precision & Spreads'),
                icon: Icons.calculate_rounded,
                trailing: TextButton(
                  onPressed: () => c.updateSettings(
                    st.copyWith(
                      precisionMode: PrecisionMode.exact,
                      spreadConfig: const SpreadConfig(),
                    ),
                  ),
                  child: Text(s.t('افتراضي الفيديو', 'Video Defaults')),
                ),
              ),
              SegmentedButton<PrecisionMode>(
                segments: [
                  ButtonSegment(
                    value: PrecisionMode.exact,
                    label: Text(s.t('دقيق (31.1035)', 'Exact (31.1035)')),
                  ),
                  ButtonSegment(
                    value: PrecisionMode.videoRounded,
                    label: Text(s.t('ثوابت الفيديو (41.47)', 'Video (41.47)')),
                  ),
                ],
                selected: {st.precisionMode},
                onSelectionChanged: (v) =>
                    c.updateSettings(st.copyWith(precisionMode: v.first)),
              ),
              const SizedBox(height: 12),
              Text(
                s.t('وحدة هامش التفاوض:', 'Negotiation Spread Unit:'),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 6),
              SegmentedButton<SpreadUnit>(
                segments: [
                  ButtonSegment(
                    value: SpreadUnit.percentage,
                    label: Text(s.t('نسبة مئوية (%)', 'Percentage (%)')),
                  ),
                  ButtonSegment(
                    value: SpreadUnit.fixedLydPerGram,
                    label: Text(s.t('مبلغ ثابت (د.ل/غ)', 'Fixed (LYD/g)')),
                  ),
                ],
                selected: {sp.unit},
                onSelectionChanged: (v) => c.updateSettings(
                  st.copyWith(spreadConfig: sp.copyWith(unit: v.first)),
                ),
              ),
              const SizedBox(height: 10),
              if (sp.unit == SpreadUnit.percentage) ...[
                _SpreadSlider(
                  label: s.t('خصم «حاجة نظيفة»', 'Clean Piece Discount'),
                  value: sp.cleanPieceDiscount,
                  min: 0,
                  max: 5,
                  suffix: '%',
                  onChanged: (v) => c.updateSettings(
                    st.copyWith(
                      spreadConfig: sp.copyWith(cleanPieceDiscount: v),
                    ),
                  ),
                ),
                _SpreadSlider(
                  label: s.t('بيع ممتاز', 'Excellent Tier'),
                  value: sp.excellentDiscount,
                  min: 0.2,
                  max: 8,
                  suffix: '%',
                  onChanged: (v) => c.updateSettings(
                    st.copyWith(
                      spreadConfig: sp.copyWith(excellentDiscount: v),
                    ),
                  ),
                ),
                _SpreadSlider(
                  label: s.t('بيع جيد (متوسط السوق)', 'Good Tier'),
                  value: sp.goodDiscount,
                  min: 0.5,
                  max: 10,
                  suffix: '%',
                  onChanged: (v) => c.updateSettings(
                    st.copyWith(spreadConfig: sp.copyWith(goodDiscount: v)),
                  ),
                ),
                _SpreadSlider(
                  label: s.t('الحد الأدنى المقبول', 'Minimum Acceptable'),
                  value: sp.minAcceptableDiscount,
                  min: 1.0,
                  max: 15,
                  suffix: '%',
                  onChanged: (v) => c.updateSettings(
                    st.copyWith(
                      spreadConfig: sp.copyWith(minAcceptableDiscount: v),
                    ),
                  ),
                ),
              ] else ...[
                _SpreadSlider(
                  label: s.t('خصم «حاجة نظيفة»', 'Clean Piece Fixed'),
                  value: sp.cleanPieceFixedLyd,
                  min: 0,
                  max: 50,
                  suffix: ' ${s.lyd}',
                  onChanged: (v) => c.updateSettings(
                    st.copyWith(
                      spreadConfig: sp.copyWith(cleanPieceFixedLyd: v),
                    ),
                  ),
                ),
                _SpreadSlider(
                  label: s.t('بيع ممتاز', 'Excellent Fixed'),
                  value: sp.excellentFixedLyd,
                  min: 0,
                  max: 80,
                  suffix: ' ${s.lyd}',
                  onChanged: (v) => c.updateSettings(
                    st.copyWith(
                      spreadConfig: sp.copyWith(excellentFixedLyd: v),
                    ),
                  ),
                ),
                _SpreadSlider(
                  label: s.t('بيع جيد', 'Good Fixed'),
                  value: sp.goodFixedLyd,
                  min: 0,
                  max: 100,
                  suffix: ' ${s.lyd}',
                  onChanged: (v) => c.updateSettings(
                    st.copyWith(spreadConfig: sp.copyWith(goodFixedLyd: v)),
                  ),
                ),
                _SpreadSlider(
                  label: s.t('الحد الأدنى المقبول', 'Minimum Fixed'),
                  value: sp.minAcceptableFixedLyd,
                  min: 0,
                  max: 150,
                  suffix: ' ${s.lyd}',
                  onChanged: (v) => c.updateSettings(
                    st.copyWith(
                      spreadConfig: sp.copyWith(minAcceptableFixedLyd: v),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Secondary Currencies
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('العملات الثانوية المعروضة', 'Displayed Secondary Currencies'),
                icon: Icons.currency_exchange_rounded,
              ),
              Wrap(
                spacing: 8,
                children: SecondaryCurrency.values.map((cur) {
                  final enabled = st.enabledCurrencies.contains(cur);
                  return FilterChip(
                    label: Text(cur.code),
                    selected: enabled,
                    onSelected: (v) {
                      final next = [...st.enabledCurrencies];
                      if (v && !next.contains(cur)) {
                        next.add(cur);
                      } else if (!v && next.length > 1) {
                        next.remove(cur);
                      }
                      c.updateSettings(st.copyWith(enabledCurrencies: next));
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Custom API Provider & Background Alerts
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('مصادر الأسعار الحية والتنبيهات الخلفية',
                    'Live API & Background Alerts'),
                icon: Icons.cloud_sync_rounded,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('فحص التنبيهات في الخلفية (أندرويد)',
                    'Android Background Price Checks')),
                subtitle: Text(
                  s.t('يفحص الأسعار كل 15–30 دقيقة ويرسل إشعاراً عند تحقق الهدف',
                      'Checks prices every 15–30 min in background'),
                  style: const TextStyle(fontSize: 11.5),
                ),
                value: st.backgroundAlertsEnabled,
                onChanged: (v) =>
                    c.updateSettings(st.copyWith(backgroundAlertsEnabled: v)),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<CustomApiProvider>(
                initialValue: st.customApiProvider,
                decoration: InputDecoration(
                  labelText: s.t('مزود أسعار المعادن', 'Metals API Provider'),
                ),
                items: [
                  DropdownMenuItem(
                    value: CustomApiProvider.none,
                    child: Text(s.t('المصادر المجانية التلقائية (بدون مفتاح)',
                        'Free Automatic Multi-Fallback (No Key)')),
                  ),
                  const DropdownMenuItem(
                    value: CustomApiProvider.goldApiIo,
                    child: Text('GoldAPI.io (مفتاح مخصص)'),
                  ),
                  const DropdownMenuItem(
                    value: CustomApiProvider.metalpriceApi,
                    child: Text('MetalpriceAPI (مفتاح مخصص)'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) {
                    c.updateSettings(st.copyWith(customApiProvider: v));
                  }
                },
              ),
              if (st.customApiProvider != CustomApiProvider.none) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _apiKeyCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: s.t('مفتاح API المخصص', 'Custom API Key'),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.save_rounded),
                      onPressed: () {
                        c.updateSettings(
                          st.copyWith(customApiKey: _apiKeyCtrl.text.trim()),
                        );
                        c.refreshMarketPrices();
                      },
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 5. GitHub Automatic Updates
        GoldCard(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('التحديث التلقائي من GitHub Releases',
                    'GitHub Automatic Updates'),
                subtitle: s.t(
                  'الإصدار المثبت حالياً: v${c.currentAppVersion}',
                  'Installed Version: v${c.currentAppVersion}',
                ),
                icon: Icons.system_update_rounded,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('فحص التحديثات تلقائياً عند فتح التطبيق',
                    'Auto-check GitHub Releases on startup')),
                value: st.autoCheckUpdates,
                onChanged: (v) =>
                    c.updateSettings(st.copyWith(autoCheckUpdates: v)),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ghOwnerCtrl,
                      decoration: InputDecoration(
                        labelText: s.t('حساب GitHub', 'GitHub Owner'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _ghRepoCtrl,
                      decoration: InputDecoration(
                        labelText: s.t('اسم المستودع', 'Repository'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: c.isCheckingUpdate
                      ? null
                      : () async {
                          await c.updateSettings(
                            st.copyWith(
                              githubOwner: _ghOwnerCtrl.text.trim(),
                              githubRepo: _ghRepoCtrl.text.trim(),
                            ),
                          );
                          try {
                            final info = await c.checkForGitHubUpdates();
                            if (info != null && context.mounted) {
                              await showGitHubUpdateDialog(
                                context: context,
                                info: info,
                                updater: c.updater,
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.toString())),
                              );
                            }
                          }
                        },
                  icon: c.isCheckingUpdate
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_download_rounded, size: 18),
                  label: Text(s.t('التحقق من تحديثات GitHub الآن',
                      'Check for GitHub Updates Now')),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 6. Local JSON Backup & Restore
        GoldCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: s.t('النسخ الاحتياطي والاستعادة (JSON)',
                    'Local JSON Backup & Restore'),
                subtitle: s.t(
                  'احفظ دفتر الصفقات والقوالب والتنبيهات والإعدادات في ملف JSON محلي',
                  'Export or restore ledger, templates, alerts, and settings as JSON',
                ),
                icon: Icons.backup_rounded,
              ),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final jsonStr = await c.exportBackupJson();
                        await c.exporter.shareJsonBackup(jsonStr);
                      },
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: Text(s.t('تصدير JSON', 'Export JSON')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _importJsonBackup(context, s),
                      icon: const Icon(Icons.download_for_offline_rounded, size: 18),
                      label: Text(s.t('استعادة JSON', 'Restore JSON')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _importJsonBackup(BuildContext context, AppStrings s) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final content = utf8.decode(bytes);
      await widget.controller.importBackupJson(content);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t('تمت استعادة النسخة الاحتياطية بنجاح!',
                'Backup restored successfully!')),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${s.t('فشل الاستيراد', 'Import failed')}: $e'),
          ),
        );
      }
    }
  }
}

class _SpreadSlider extends StatelessWidget {
  const _SpreadSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.suffix,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String suffix;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final safeVal = value.clamp(min, max);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12.5)),
            Text(
              '${safeVal.toStringAsFixed(1)}$suffix',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.goldBright,
              ),
            ),
          ],
        ),
        Slider(
          value: safeVal,
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
