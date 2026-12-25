import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../data/services/export_service.dart';
import '../../data/services/github_update_service.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/market_api_service.dart';
import '../../data/services/notification_service.dart';
import '../../domain/models/calculation_models.dart';
import '../../domain/models/market_snapshot.dart';
import '../../domain/models/merchant_models.dart';
import '../../domain/models/metal_models.dart';
import '../../domain/use_cases/gold_pricing_engine.dart';

class AppController extends ChangeNotifier {
  AppController({
    LocalStorageService? storage,
    MarketApiService? marketApi,
    NotificationService? notifications,
    GitHubUpdateService? updater,
    ExportService? exporter,
    this.engine = const GoldPricingEngine(),
  })  : _storage = storage ?? LocalStorageService(),
        _marketApi = marketApi ?? MarketApiService(),
        _notifications = notifications ?? NotificationService(),
        _updater = updater ?? GitHubUpdateService(),
        _exporter = exporter ?? ExportService();

  final LocalStorageService _storage;
  final MarketApiService _marketApi;
  final NotificationService _notifications;
  final GitHubUpdateService _updater;
  final ExportService _exporter;
  final GoldPricingEngine engine;

  ExportService get exporter => _exporter;
  GitHubUpdateService get updater => _updater;

  bool _isReady = false;
  bool get isReady => _isReady;

  bool _isRefreshingMarket = false;
  bool get isRefreshingMarket => _isRefreshingMarket;

  String? _marketNotice;
  String? get marketNotice => _marketNotice;

  MarketSnapshot _market = MarketSnapshot.initial();
  MarketSnapshot get market => _market;

  AppSettingsData _settings = const AppSettingsData();
  AppSettingsData get settings => _settings;

  ShopProfile _shopProfile = const ShopProfile();
  ShopProfile get shopProfile => _shopProfile;

  List<SpreadTemplate> _templates = const [];
  List<SpreadTemplate> get templates => _templates;

  List<PriceAlert> _alerts = const [];
  List<PriceAlert> get alerts => _alerts;

  List<PieceItem> _cart = const [];
  List<PieceItem> get cart => _cart;

  List<LedgerTransaction> _ledger = const [];
  List<LedgerTransaction> get ledger => _ledger;

  List<ChecklistItem> _checklist = _defaultChecklist();
  List<ChecklistItem> get checklist => _checklist;

  AppUpdateInfo? _pendingUpdate;
  AppUpdateInfo? get pendingUpdate => _pendingUpdate;

  String _currentAppVersion = '1.0.0';
  String get currentAppVersion => _currentAppVersion;

  bool _isCheckingUpdate = false;
  bool get isCheckingUpdate => _isCheckingUpdate;

  String? _triggeredAlertBanner;
  String? get triggeredAlertBanner => _triggeredAlertBanner;

  int _selectedTabIndex = 0;
  int get selectedTabIndex => _selectedTabIndex;

  Timer? _foregroundTimer;

  static List<ChecklistItem> _defaultChecklist() => const [
    ChecklistItem(
      id: 'chk_xauusd',
      titleAr: 'التحقق من السعر العالمي للأونصة (XAUUSD)',
      titleEn: 'Check live global ounce price (XAUUSD)',
      detailAr:
          'راقب رمز XAUUSD أو GOLD قبل دخول المحل؛ تذكر أن الفارق الطفيف بينهما طبيعي لكن XAUUSD هو المرجع الفوري.',
      detailEn:
          'Check XAUUSD or GOLD before entering the shop; XAUUSD is the standard spot reference.',
    ),
    ChecklistItem(
      id: 'chk_fx',
      titleAr: 'معرفة سعر صرف الدولار الفعلي في السوق الموازي',
      titleEn: 'Verify actual parallel-market USD/LYD rate',
      detailAr:
          'تأكد من سعر الصرف اللحظي (كاش مقابل صك)، لأن تغيّر الدولار بنسبة 1% يعادل تغيّر الأونصة بـ 1%.',
      detailEn:
          'Check live cash vs check exchange rate; a 1% FX shift offsets a 1% global gold move.',
    ),
    ChecklistItem(
      id: 'chk_stones',
      titleAr: 'وزن القطعة وفحص الفصوص والأحجار واللحام',
      titleEn: 'Check weight, stones/zircon, and solder',
      detailAr:
          'تأكد من خصم وزن الفصوص غير الذهبية والانتباه للقطع ذات اللحام الكثيف قبل اعتماد الوزن الصافي.',
      detailEn:
          'Deduct non-gold stones and check heavy solder before calculating net gold weight.',
    ),
    ChecklistItem(
      id: 'chk_clean',
      titleAr: 'تمييز «الحاجة النظيفة» عن ذهب الكسر',
      titleEn: 'Distinguish clean reusable pieces from scrap',
      detailAr:
          'القطعة السليمة النظيفة التي لا تحتاج تسييحاً تستحق سعراً أقرب للسعر العالمي المسبوك مقارنة بالكسر.',
      detailEn:
          'Clean undamaged pieces that can be resold deserve a rate much closer to global spot.',
    ),
    ChecklistItem(
      id: 'chk_spread',
      titleAr: 'مقارنة عرض المحل بالسقف العالمي المسبوك',
      titleEn: 'Compare dealer offer against global spot ceiling',
      detailAr:
          'السعر العالمي المسبوك هو السقف الأعلى؛ الخصم المنطقي للسوق يتراوح عادة بين 1.4% و 2.5% حسب القطعة والسيولة.',
      detailEn:
          'Global spot is the ceiling; a realistic dealer margin is typically 1.4% to 2.5%.',
    ),
  ];

  Future<void> initialize() async {
    _market = await _storage.loadMarketSnapshot();
    _settings = await _storage.loadSettings();
    _shopProfile = await _storage.loadShopProfile();
    _templates = await _storage.loadTemplates();
    _alerts = await _storage.loadAlerts();
    _cart = await _storage.loadCart();
    _ledger = await _storage.loadLedger();
    _currentAppVersion = await _updater.getCurrentVersion();

    final checkedIds = await _storage.loadCheckedChecklistIds();
    _checklist = _defaultChecklist()
        .map((c) => c.copyWith(isChecked: checkedIds.contains(c.id)))
        .toList();

    _isReady = true;
    notifyListeners();

    await _notifications.initialize();
    await _notifications.configureBackgroundPolling(
      enabled: _settings.backgroundAlertsEnabled,
    );

    // Refresh live prices on startup (non-blocking).
    unawaited(refreshMarketPrices(silent: true));

    // Periodic foreground check every 3 minutes.
    _foregroundTimer?.cancel();
    _foregroundTimer = Timer.periodic(
      const Duration(minutes: 3),
      (_) => unawaited(refreshMarketPrices(silent: true)),
    );

    // Automatic GitHub Releases update check on startup if enabled.
    if (_settings.autoCheckUpdates) {
      unawaited(checkForGitHubUpdates(silent: true));
    }
  }

  @override
  void dispose() {
    _foregroundTimer?.cancel();
    super.dispose();
  }

  void selectTab(int index) {
    if (_selectedTabIndex == index) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  void dismissAlertBanner() {
    _triggeredAlertBanner = null;
    notifyListeners();
  }

  Future<void> refreshMarketPrices({bool silent = false}) async {
    if (_isRefreshingMarket) return;
    _isRefreshingMarket = true;
    if (!silent) _marketNotice = null;
    notifyListeners();

    try {
      final result = await _marketApi.fetchLatestMarket(
        current: _market,
        customProvider: _settings.customApiProvider,
        customApiKey: _settings.customApiKey,
      );
      _market = result.snapshot;
      _marketNotice = result.errorMessage;
      await _storage.saveMarketSnapshot(_market);
      await _evaluateAlertsNow();
    } finally {
      _isRefreshingMarket = false;
      notifyListeners();
    }
  }

  Future<void> updateManualOunce(MetalType metal, double value) async {
    if (value <= 0) return;
    _market = switch (metal) {
      MetalType.gold => _market.copyWith(
        goldOunceUsd: value,
        isManualOunceOverride: true,
        sourceLabel: 'تعديل يدوي',
        lastUpdated: DateTime.now(),
      ),
      MetalType.silver => _market.copyWith(
        silverOunceUsd: value,
        lastUpdated: DateTime.now(),
      ),
      MetalType.platinum => _market.copyWith(
        platinumOunceUsd: value,
        lastUpdated: DateTime.now(),
      ),
    };
    await _storage.saveMarketSnapshot(_market);
    await _evaluateAlertsNow();
    notifyListeners();
  }

  Future<void> clearManualOunceOverride() async {
    _market = _market.copyWith(isManualOunceOverride: false);
    await _storage.saveMarketSnapshot(_market);
    notifyListeners();
    await refreshMarketPrices();
  }

  Future<void> updateFxRate({
    required FxRateMode mode,
    required double value,
  }) async {
    if (value <= 0) return;
    _market = switch (mode) {
      FxRateMode.parallelCash => _market.copyWith(
        parallelCashUsdLyd: value,
        activeFxMode: mode,
        lastUpdated: DateTime.now(),
      ),
      FxRateMode.checkTransfer => _market.copyWith(
        checkTransferUsdLyd: value,
        activeFxMode: mode,
        lastUpdated: DateTime.now(),
      ),
      FxRateMode.official => _market.copyWith(
        officialUsdLyd: value,
        activeFxMode: mode,
        lastUpdated: DateTime.now(),
      ),
    };
    await _storage.saveMarketSnapshot(_market);
    await _evaluateAlertsNow();
    notifyListeners();
  }

  Future<void> setFxMode(FxRateMode mode) async {
    _market = _market.copyWith(activeFxMode: mode);
    await _storage.saveMarketSnapshot(_market);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettingsData next) async {
    final bgChanged =
        next.backgroundAlertsEnabled != _settings.backgroundAlertsEnabled;
    _settings = next;
    await _storage.saveSettings(_settings);
    if (bgChanged) {
      await _notifications.configureBackgroundPolling(
        enabled: _settings.backgroundAlertsEnabled,
      );
    }
    notifyListeners();
  }

  Future<void> toggleMerchantMode() async {
    await updateSettings(
      _settings.copyWith(isMerchantMode: !_settings.isMerchantMode),
    );
  }

  Future<void> toggleLanguage() async {
    await updateSettings(_settings.copyWith(isArabic: !_settings.isArabic));
  }

  Future<void> toggleTheme() async {
    await updateSettings(_settings.copyWith(isDarkMode: !_settings.isDarkMode));
  }

  Future<void> updateShopProfile(ShopProfile profile) async {
    _shopProfile = profile;
    await _storage.saveShopProfile(profile);
    notifyListeners();
  }

  // --- Cart management ---
  CartSummary get cartSummary => engine.calculateCart(
    items: _cart,
    market: _market,
    precisionMode: _settings.precisionMode,
    spreadConfig: _settings.spreadConfig,
  );

  Future<void> addPieceToCart(PieceItem item) async {
    _cart = [..._cart, item];
    await _storage.saveCart(_cart);
    notifyListeners();
  }

  Future<void> removePieceFromCart(String id) async {
    _cart = _cart.where((e) => e.id != id).toList();
    await _storage.saveCart(_cart);
    notifyListeners();
  }

  Future<void> clearCart() async {
    _cart = const [];
    await _storage.saveCart(_cart);
    notifyListeners();
  }

  // --- Spread templates ---
  Future<void> addOrUpdateTemplate(SpreadTemplate template) async {
    final idx = _templates.indexWhere((e) => e.id == template.id);
    if (idx == -1) {
      _templates = [template, ..._templates];
    } else {
      final copy = [..._templates];
      copy[idx] = template;
      _templates = copy;
    }
    await _storage.saveTemplates(_templates);
    notifyListeners();
  }

  Future<void> deleteTemplate(String id) async {
    _templates = _templates.where((e) => e.id != id).toList();
    await _storage.saveTemplates(_templates);
    notifyListeners();
  }

  // --- Daily Ledger ---
  Future<void> addLedgerTransaction(LedgerTransaction tx) async {
    await _storage.insertLedgerTransaction(tx);
    _ledger = [tx, ..._ledger];
    notifyListeners();
  }

  Future<void> deleteLedgerTransaction(String id) async {
    await _storage.deleteLedgerTransaction(id);
    _ledger = _ledger.where((e) => e.id != id).toList();
    notifyListeners();
  }

  // --- Price Alerts ---
  Future<void> addAlert(PriceAlert alert) async {
    _alerts = [alert, ..._alerts];
    await _storage.saveAlerts(_alerts);
    await _evaluateAlertsNow();
    notifyListeners();
  }

  Future<void> toggleAlert(String id, bool enabled) async {
    _alerts = _alerts
        .map((a) => a.id == id ? a.copyWith(isEnabled: enabled) : a)
        .toList();
    await _storage.saveAlerts(_alerts);
    notifyListeners();
  }

  Future<void> deleteAlert(String id) async {
    _alerts = _alerts.where((a) => a.id != id).toList();
    await _storage.saveAlerts(_alerts);
    notifyListeners();
  }

  double currentAlertMetricValue(AlertMetric metric) {
    return _notifications.metricCurrentValue(
      metric: metric,
      market: _market,
      precisionMode: _settings.precisionMode,
      spreadConfig: _settings.spreadConfig,
    );
  }

  Future<void> _evaluateAlertsNow() async {
    if (_alerts.isEmpty) return;
    final triggered = await _notifications.evaluateAndNotifyAlerts(
      alerts: _alerts,
      market: _market,
      precisionMode: _settings.precisionMode,
      spreadConfig: _settings.spreadConfig,
    );
    if (triggered.any((e) => e)) {
      final now = DateTime.now();
      final updated = <PriceAlert>[];
      String? banner;
      for (int i = 0; i < _alerts.length; i++) {
        if (triggered[i]) {
          updated.add(_alerts[i].copyWith(lastTriggeredAt: now));
          final val = currentAlertMetricValue(_alerts[i].metric);
          banner =
              'تنبيه سعر متحقق! القيمة الحالية ${val.toStringAsFixed(2)} (الهدف: ${_alerts[i].targetValue.toStringAsFixed(2)})';
        } else {
          updated.add(_alerts[i]);
        }
      }
      _alerts = updated;
      _triggeredAlertBanner = banner;
      await _storage.saveAlerts(_alerts);
    }
  }

  // --- Interactive Pre-Sale Checklist ---
  Future<void> toggleChecklistItem(String id) async {
    _checklist = _checklist
        .map((c) => c.id == id ? c.copyWith(isChecked: !c.isChecked) : c)
        .toList();
    await _storage.saveCheckedChecklistIds(
      _checklist.where((c) => c.isChecked).map((c) => c.id).toSet(),
    );
    notifyListeners();
  }

  Future<void> resetChecklist() async {
    _checklist = _checklist.map((c) => c.copyWith(isChecked: false)).toList();
    await _storage.saveCheckedChecklistIds(const {});
    notifyListeners();
  }

  // --- JSON Backup & Restore ---
  Future<String> exportBackupJson() => _storage.exportFullBackupJson();

  Future<void> importBackupJson(String rawJson) async {
    await _storage.importFullBackupJson(rawJson);
    await initialize();
  }

  // --- GitHub Automatic Updates ---
  Future<AppUpdateInfo?> checkForGitHubUpdates({bool silent = false}) async {
    if (_isCheckingUpdate) return _pendingUpdate;
    _isCheckingUpdate = true;
    notifyListeners();
    try {
      final info = await _updater.checkForUpdate(
        owner: _settings.githubOwner,
        repo: _settings.githubRepo,
      );
      if (info.isUpdateAvailable) {
        _pendingUpdate = info;
      } else if (!silent) {
        _pendingUpdate = info;
      }
      return info;
    } catch (_) {
      if (!silent) rethrow;
      return null;
    } finally {
      _isCheckingUpdate = false;
      notifyListeners();
    }
  }
}
