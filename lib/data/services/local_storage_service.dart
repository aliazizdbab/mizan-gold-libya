import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../domain/models/calculation_models.dart';
import '../../domain/models/market_snapshot.dart';
import '../../domain/models/merchant_models.dart';
import '../../domain/models/metal_models.dart';
import 'market_api_service.dart';

class AppSettingsData {
  const AppSettingsData({
    this.isMerchantMode = false,
    this.isArabic = true,
    this.isDarkMode = true,
    this.precisionMode = PrecisionMode.exact,
    this.spreadConfig = const SpreadConfig(),
    this.enabledCurrencies = const [
      SecondaryCurrency.usd,
      SecondaryCurrency.eur,
      SecondaryCurrency.tnd,
      SecondaryCurrency.egp,
    ],
    this.customApiProvider = CustomApiProvider.none,
    this.customApiKey = '',
    this.githubOwner = 'aliazizdbab',
    this.githubRepo = 'mizan-gold-libya',
    this.autoCheckUpdates = true,
    this.backgroundAlertsEnabled = true,
  });

  final bool isMerchantMode;
  final bool isArabic;
  final bool isDarkMode;
  final PrecisionMode precisionMode;
  final SpreadConfig spreadConfig;
  final List<SecondaryCurrency> enabledCurrencies;
  final CustomApiProvider customApiProvider;
  final String customApiKey;
  final String githubOwner;
  final String githubRepo;
  final bool autoCheckUpdates;
  final bool backgroundAlertsEnabled;

  AppSettingsData copyWith({
    bool? isMerchantMode,
    bool? isArabic,
    bool? isDarkMode,
    PrecisionMode? precisionMode,
    SpreadConfig? spreadConfig,
    List<SecondaryCurrency>? enabledCurrencies,
    CustomApiProvider? customApiProvider,
    String? customApiKey,
    String? githubOwner,
    String? githubRepo,
    bool? autoCheckUpdates,
    bool? backgroundAlertsEnabled,
  }) {
    return AppSettingsData(
      isMerchantMode: isMerchantMode ?? this.isMerchantMode,
      isArabic: isArabic ?? this.isArabic,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      precisionMode: precisionMode ?? this.precisionMode,
      spreadConfig: spreadConfig ?? this.spreadConfig,
      enabledCurrencies: enabledCurrencies ?? this.enabledCurrencies,
      customApiProvider: customApiProvider ?? this.customApiProvider,
      customApiKey: customApiKey ?? this.customApiKey,
      githubOwner: githubOwner ?? this.githubOwner,
      githubRepo: githubRepo ?? this.githubRepo,
      autoCheckUpdates: autoCheckUpdates ?? this.autoCheckUpdates,
      backgroundAlertsEnabled:
          backgroundAlertsEnabled ?? this.backgroundAlertsEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'isMerchantMode': isMerchantMode,
    'isArabic': isArabic,
    'isDarkMode': isDarkMode,
    'precisionMode': precisionMode.name,
    'spreadConfig': spreadConfig.toJson(),
    'enabledCurrencies': enabledCurrencies.map((e) => e.name).toList(),
    'customApiProvider': customApiProvider.name,
    'customApiKey': customApiKey,
    'githubOwner': githubOwner,
    'githubRepo': githubRepo,
    'autoCheckUpdates': autoCheckUpdates,
    'backgroundAlertsEnabled': backgroundAlertsEnabled,
  };

  factory AppSettingsData.fromJson(Map<String, dynamic> json) {
    final rawCurrencies = (json['enabledCurrencies'] as List<dynamic>?)
        ?.map(
          (e) => SecondaryCurrency.values.firstWhere(
            (c) => c.name == e,
            orElse: () => SecondaryCurrency.usd,
          ),
        )
        .toList();

    return AppSettingsData(
      isMerchantMode: (json['isMerchantMode'] as bool?) ?? false,
      isArabic: (json['isArabic'] as bool?) ?? true,
      isDarkMode: (json['isDarkMode'] as bool?) ?? true,
      precisionMode: PrecisionMode.values.firstWhere(
        (e) => e.name == json['precisionMode'],
        orElse: () => PrecisionMode.exact,
      ),
      spreadConfig: json['spreadConfig'] is Map<String, dynamic>
          ? SpreadConfig.fromJson(json['spreadConfig'] as Map<String, dynamic>)
          : const SpreadConfig(),
      enabledCurrencies: rawCurrencies ??
          const [
            SecondaryCurrency.usd,
            SecondaryCurrency.eur,
            SecondaryCurrency.tnd,
            SecondaryCurrency.egp,
          ],
      customApiProvider: CustomApiProvider.values.firstWhere(
        (e) => e.name == json['customApiProvider'],
        orElse: () => CustomApiProvider.none,
      ),
      customApiKey: (json['customApiKey'] as String?) ?? '',
      githubOwner: (json['githubOwner'] as String?) ?? 'aliazizdbab',
      githubRepo: (json['githubRepo'] as String?) ?? 'mizan-gold-libya',
      autoCheckUpdates: (json['autoCheckUpdates'] as bool?) ?? true,
      backgroundAlertsEnabled:
          (json['backgroundAlertsEnabled'] as bool?) ?? true,
    );
  }
}

/// 100% local persistence using SharedPreferences + SQLite (mobile) with seamless
/// SharedPreferences fallback on Web + full JSON backup & restore.
class LocalStorageService {
  static const String _kMarketKey = 'mizan_market_snapshot_v1';
  static const String _kSettingsKey = 'mizan_settings_v1';
  static const String _kTemplatesKey = 'mizan_spread_templates_v1';
  static const String _kShopProfileKey = 'mizan_shop_profile_v1';
  static const String _kAlertsKey = 'mizan_price_alerts_v1';
  static const String _kCartKey = 'mizan_piece_cart_v1';
  static const String _kChecklistKey = 'mizan_checklist_checked_v1';
  static const String _kWebLedgerKey = 'mizan_web_ledger_v1';

  Database? _db;

  Future<Database?> _getDatabase() async {
    if (kIsWeb) return null;
    if (_db != null) return _db;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'mizan_gold_libya.db');
    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE ledger_transactions (
            id TEXT PRIMARY KEY,
            timestamp INTEGER NOT NULL,
            deal_type TEXT NOT NULL,
            karat TEXT NOT NULL,
            weight_grams REAL NOT NULL,
            agreed_gram_lyd REAL NOT NULL,
            spot_gram_lyd REAL NOT NULL,
            total_lyd REAL NOT NULL,
            estimated_profit_lyd REAL NOT NULL,
            payment_mode TEXT NOT NULL,
            customer_name TEXT,
            notes TEXT
          )
        ''');
      },
    );
    return _db;
  }

  Future<MarketSnapshot> loadMarketSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kMarketKey);
    if (raw == null) return MarketSnapshot.initial();
    try {
      return MarketSnapshot.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return MarketSnapshot.initial();
    }
  }

  Future<void> saveMarketSnapshot(MarketSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMarketKey, jsonEncode(snapshot.toJson()));
  }

  Future<AppSettingsData> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSettingsKey);
    if (raw == null) return const AppSettingsData();
    try {
      return AppSettingsData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettingsData();
    }
  }

  Future<void> saveSettings(AppSettingsData settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettingsKey, jsonEncode(settings.toJson()));
  }

  Future<ShopProfile> loadShopProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kShopProfileKey);
    if (raw == null) return const ShopProfile();
    try {
      return ShopProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ShopProfile();
    }
  }

  Future<void> saveShopProfile(ShopProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kShopProfileKey, jsonEncode(profile.toJson()));
  }

  Future<List<SpreadTemplate>> loadTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kTemplatesKey);
    if (raw == null) return defaultSpreadTemplates();
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => SpreadTemplate.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return defaultSpreadTemplates();
    }
  }

  Future<void> saveTemplates(List<SpreadTemplate> templates) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kTemplatesKey,
      jsonEncode(templates.map((e) => e.toJson()).toList()),
    );
  }

  static List<SpreadTemplate> defaultSpreadTemplates() => const [
    SpreadTemplate(
      id: 'tpl_18_scrap',
      name: 'شراء كسر عيار 18 (السوق)',
      karat: KaratPreset.k18,
      condition: PieceCondition.scrap,
      isBuyScrap: true,
      unit: SpreadUnit.percentage,
      value: 1.9,
      notes: 'متوسط هامش الكسر من الفيديو',
    ),
    SpreadTemplate(
      id: 'tpl_18_clean',
      name: 'شراء عيار 18 «حاجة نظيفة»',
      karat: KaratPreset.k18,
      condition: PieceCondition.cleanReusable,
      isBuyScrap: true,
      unit: SpreadUnit.percentage,
      value: 0.6,
      notes: 'قطع قابلة لإعادة العرض مباشرة',
    ),
    SpreadTemplate(
      id: 'tpl_21_scrap',
      name: 'شراء كسر عيار 21',
      karat: KaratPreset.k21,
      condition: PieceCondition.scrap,
      isBuyScrap: true,
      unit: SpreadUnit.percentage,
      value: 1.5,
      notes: 'هامش قياسي لعيار 21',
    ),
    SpreadTemplate(
      id: 'tpl_18_sell_new',
      name: 'بيع جديد عيار 18 (مصنعية)',
      karat: KaratPreset.k18,
      condition: PieceCondition.cleanReusable,
      isBuyScrap: false,
      unit: SpreadUnit.fixedLydPerGram,
      value: 45.0,
      notes: 'مصنعية + هامش بيع بالتجزئة',
    ),
  ];

  Future<List<PriceAlert>> loadAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAlertsKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => PriceAlert.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAlerts(List<PriceAlert> alerts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kAlertsKey,
      jsonEncode(alerts.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<PieceItem>> loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCartKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => PieceItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCart(List<PieceItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kCartKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<Set<String>> loadCheckedChecklistIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_kChecklistKey) ?? const []).toSet();
  }

  Future<void> saveCheckedChecklistIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kChecklistKey, ids.toList());
  }

  Future<List<LedgerTransaction>> loadLedger() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kWebLedgerKey);
      if (raw == null) return [];
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        return list
            .map((e) => LedgerTransaction.fromDbMap(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      } catch (_) {
        return [];
      }
    }

    final db = await _getDatabase();
    if (db == null) return [];
    final rows = await db.query(
      'ledger_transactions',
      orderBy: 'timestamp DESC',
    );
    return rows.map(LedgerTransaction.fromDbMap).toList();
  }

  Future<void> insertLedgerTransaction(LedgerTransaction tx) async {
    if (kIsWeb) {
      final current = await loadLedger();
      current.insert(0, tx);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kWebLedgerKey,
        jsonEncode(current.map((e) => e.toDbMap()).toList()),
      );
      return;
    }

    final db = await _getDatabase();
    await db?.insert(
      'ledger_transactions',
      tx.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteLedgerTransaction(String id) async {
    if (kIsWeb) {
      final current = await loadLedger();
      current.removeWhere((e) => e.id == id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kWebLedgerKey,
        jsonEncode(current.map((e) => e.toDbMap()).toList()),
      );
      return;
    }

    final db = await _getDatabase();
    await db?.delete('ledger_transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceAllLedger(List<LedgerTransaction> transactions) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kWebLedgerKey,
        jsonEncode(transactions.map((e) => e.toDbMap()).toList()),
      );
      return;
    }
    final db = await _getDatabase();
    if (db == null) return;
    await db.transaction((txn) async {
      await txn.delete('ledger_transactions');
      for (final tx in transactions) {
        await txn.insert(
          'ledger_transactions',
          tx.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<String> exportFullBackupJson() async {
    final market = await loadMarketSnapshot();
    final settings = await loadSettings();
    final shop = await loadShopProfile();
    final templates = await loadTemplates();
    final alerts = await loadAlerts();
    final cart = await loadCart();
    final ledger = await loadLedger();
    final checklist = await loadCheckedChecklistIds();

    final payload = {
      'app': 'mizan_gold_libya',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'market': market.toJson(),
      'settings': settings.toJson(),
      'shopProfile': shop.toJson(),
      'templates': templates.map((e) => e.toJson()).toList(),
      'alerts': alerts.map((e) => e.toJson()).toList(),
      'cart': cart.map((e) => e.toJson()).toList(),
      'ledger': ledger.map((e) => e.toDbMap()).toList(),
      'checklist': checklist.toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importFullBackupJson(String rawJson) async {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    if (map['app'] != 'mizan_gold_libya') {
      throw const FormatException('ملف النسخ الاحتياطي لا يخص ميزان الذهب ليبيا');
    }
    if (map['market'] is Map<String, dynamic>) {
      await saveMarketSnapshot(
        MarketSnapshot.fromJson(map['market'] as Map<String, dynamic>),
      );
    }
    if (map['settings'] is Map<String, dynamic>) {
      await saveSettings(
        AppSettingsData.fromJson(map['settings'] as Map<String, dynamic>),
      );
    }
    if (map['shopProfile'] is Map<String, dynamic>) {
      await saveShopProfile(
        ShopProfile.fromJson(map['shopProfile'] as Map<String, dynamic>),
      );
    }
    if (map['templates'] is List<dynamic>) {
      await saveTemplates(
        (map['templates'] as List<dynamic>)
            .map((e) => SpreadTemplate.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }
    if (map['alerts'] is List<dynamic>) {
      await saveAlerts(
        (map['alerts'] as List<dynamic>)
            .map((e) => PriceAlert.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }
    if (map['cart'] is List<dynamic>) {
      await saveCart(
        (map['cart'] as List<dynamic>)
            .map((e) => PieceItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }
    if (map['ledger'] is List<dynamic>) {
      await replaceAllLedger(
        (map['ledger'] as List<dynamic>)
            .map((e) => LedgerTransaction.fromDbMap(e as Map<String, dynamic>))
            .toList(),
      );
    }
    if (map['checklist'] is List<dynamic>) {
      await saveCheckedChecklistIds(
        (map['checklist'] as List<dynamic>).map((e) => e.toString()).toSet(),
      );
    }
  }
}
