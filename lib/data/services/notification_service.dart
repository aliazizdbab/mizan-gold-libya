import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';
import '../../domain/models/market_snapshot.dart';
import '../../domain/models/merchant_models.dart';
import '../../domain/models/metal_models.dart';
import '../../domain/use_cases/gold_pricing_engine.dart';
import 'local_storage_service.dart';
import 'market_api_service.dart';

const String kBackgroundPriceAlertTask = 'mizan_gold_periodic_price_check';

/// Top-level WorkManager entrypoint for Android periodic background price checks.
@pragma('vm:entry-point')
void mizanBackgroundCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      final storage = LocalStorageService();
      final alerts = await storage.loadAlerts();
      final active = alerts.where((a) => a.isEnabled).toList();
      if (active.isEmpty) return true;

      final currentMarket = await storage.loadMarketSnapshot();
      final settings = await storage.loadSettings();
      final api = MarketApiService();
      final fetched = await api.fetchLatestMarket(
        current: currentMarket,
        customProvider: settings.customApiProvider,
        customApiKey: settings.customApiKey,
      );
      if (fetched.fetchedMetals || fetched.fetchedFx) {
        await storage.saveMarketSnapshot(fetched.snapshot);
      }

      final notificationService = NotificationService();
      await notificationService.initialize();
      final triggered = await notificationService.evaluateAndNotifyAlerts(
        alerts: alerts,
        market: fetched.snapshot,
        precisionMode: settings.precisionMode,
        spreadConfig: settings.spreadConfig,
      );
      if (triggered.any((e) => e)) {
        final now = DateTime.now();
        final updatedAlerts = [
          for (int i = 0; i < alerts.length; i++)
            triggered[i] ? alerts[i].copyWith(lastTriggeredAt: now) : alerts[i],
        ];
        await storage.saveAlerts(updatedAlerts);
      }
      return true;
    } catch (_) {
      return false;
    }
  });
}

class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings();
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (_) {}
  }

  Future<void> configureBackgroundPolling({required bool enabled}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Workmanager().initialize(mizanBackgroundCallbackDispatcher);
      if (enabled) {
        await Workmanager().registerPeriodicTask(
          'mizan_price_alert_worker',
          kBackgroundPriceAlertTask,
          frequency: const Duration(minutes: 15),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
          constraints: Constraints(networkType: NetworkType.connected),
        );
      } else {
        await Workmanager().cancelByUniqueName('mizan_price_alert_worker');
      }
    } catch (_) {}
  }

  Future<void> showPriceAlertNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await initialize();
    try {
      const androidDetails = AndroidNotificationDetails(
        'mizan_price_alerts',
        'تنبيهات أسعار الذهب',
        channelDescription: 'إشعارات عند وصول الأونصة أو الغرام للسعر المستهدف',
        importance: Importance.high,
        priority: Priority.high,
      );
      const darwinDetails = DarwinNotificationDetails();
      const details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } catch (_) {}
  }

  double metricCurrentValue({
    required AlertMetric metric,
    required MarketSnapshot market,
    required PrecisionMode precisionMode,
    required SpreadConfig spreadConfig,
  }) {
    const engine = GoldPricingEngine();
    return switch (metric) {
      AlertMetric.goldOunceUsd => market.goldOunceUsd,
      AlertMetric.usdLydParallel => market.parallelCashUsdLyd,
      AlertMetric.gram18kLyd => engine
          .calculateScrapQuote(
            ounceUsd: market.goldOunceUsd,
            usdLyd: market.activeUsdLyd,
            purity: PuritySpec.fromPreset(KaratPreset.k18),
            precisionMode: precisionMode,
            spreadConfig: spreadConfig,
          )
          .spotGramLyd,
      AlertMetric.gram21kLyd => engine
          .calculateScrapQuote(
            ounceUsd: market.goldOunceUsd,
            usdLyd: market.activeUsdLyd,
            purity: PuritySpec.fromPreset(KaratPreset.k21),
            precisionMode: precisionMode,
            spreadConfig: spreadConfig,
          )
          .spotGramLyd,
      AlertMetric.gram24kLyd => engine
          .calculateScrapQuote(
            ounceUsd: market.goldOunceUsd,
            usdLyd: market.activeUsdLyd,
            purity: PuritySpec.fromPreset(KaratPreset.k24),
            precisionMode: precisionMode,
            spreadConfig: spreadConfig,
          )
          .spotGramLyd,
    };
  }

  Future<List<bool>> evaluateAndNotifyAlerts({
    required List<PriceAlert> alerts,
    required MarketSnapshot market,
    required PrecisionMode precisionMode,
    required SpreadConfig spreadConfig,
  }) async {
    final now = DateTime.now();
    final fired = <bool>[];
    for (int i = 0; i < alerts.length; i++) {
      final alert = alerts[i];
      if (!alert.isEnabled) {
        fired.add(false);
        continue;
      }
      final recentlyFired = alert.lastTriggeredAt != null &&
          now.difference(alert.lastTriggeredAt!) < const Duration(minutes: 30);
      if (recentlyFired) {
        fired.add(false);
        continue;
      }

      final current = metricCurrentValue(
        metric: alert.metric,
        market: market,
        precisionMode: precisionMode,
        spreadConfig: spreadConfig,
      );
      if (alert.isConditionMet(current)) {
        final label = switch (alert.metric) {
          AlertMetric.goldOunceUsd => 'أونصة الذهب (USD)',
          AlertMetric.gram18kLyd => 'غرام عيار 18 (د.ل)',
          AlertMetric.gram21kLyd => 'غرام عيار 21 (د.ل)',
          AlertMetric.gram24kLyd => 'غرام عيار 24 (د.ل)',
          AlertMetric.usdLydParallel => 'دولار السوق الموازي (د.ل)',
        };
        await showPriceAlertNotification(
          id: 4000 + i,
          title: 'تنبيه سعر — ميزان الذهب ليبيا',
          body:
              'وصل $label إلى ${current.toStringAsFixed(2)} (الهدف: ${alert.targetValue.toStringAsFixed(2)})',
        );
        fired.add(true);
      } else {
        fired.add(false);
      }
    }
    return fired;
  }
}
