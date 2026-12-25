import 'metal_models.dart';

class SpreadTemplate {
  const SpreadTemplate({
    required this.id,
    required this.name,
    required this.karat,
    required this.condition,
    required this.isBuyScrap,
    required this.unit,
    required this.value,
    this.notes = '',
  });

  final String id;
  final String name;
  final KaratPreset karat;
  final PieceCondition condition;
  final bool isBuyScrap;
  final SpreadUnit unit;
  final double value;
  final String notes;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'karat': karat.name,
    'condition': condition.name,
    'isBuyScrap': isBuyScrap,
    'unit': unit.name,
    'value': value,
    'notes': notes,
  };

  factory SpreadTemplate.fromJson(Map<String, dynamic> json) {
    return SpreadTemplate(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      karat: KaratPreset.values.firstWhere(
        (e) => e.name == json['karat'],
        orElse: () => KaratPreset.k18,
      ),
      condition: PieceCondition.values.firstWhere(
        (e) => e.name == json['condition'],
        orElse: () => PieceCondition.scrap,
      ),
      isBuyScrap: (json['isBuyScrap'] as bool?) ?? true,
      unit: SpreadUnit.values.firstWhere(
        (e) => e.name == json['unit'],
        orElse: () => SpreadUnit.percentage,
      ),
      value: ((json['value'] as num?) ?? 1.9).toDouble(),
      notes: (json['notes'] as String?) ?? '',
    );
  }
}

class ShopProfile {
  const ShopProfile({
    this.shopName = 'مجوهرات ميزان الذهب',
    this.city = 'طرابلس — ليبيا',
    this.phone = '',
    this.footerNote = 'الأسعار مرجعية وقابلة للتغير حسب سعر الأونصة وسعر الصرف اللحظي.',
  });

  final String shopName;
  final String city;
  final String phone;
  final String footerNote;

  ShopProfile copyWith({
    String? shopName,
    String? city,
    String? phone,
    String? footerNote,
  }) {
    return ShopProfile(
      shopName: shopName ?? this.shopName,
      city: city ?? this.city,
      phone: phone ?? this.phone,
      footerNote: footerNote ?? this.footerNote,
    );
  }

  Map<String, dynamic> toJson() => {
    'shopName': shopName,
    'city': city,
    'phone': phone,
    'footerNote': footerNote,
  };

  factory ShopProfile.fromJson(Map<String, dynamic> json) {
    return ShopProfile(
      shopName: (json['shopName'] as String?) ?? 'مجوهرات ميزان الذهب',
      city: (json['city'] as String?) ?? 'طرابلس — ليبيا',
      phone: (json['phone'] as String?) ?? '',
      footerNote: (json['footerNote'] as String?) ??
          'الأسعار مرجعية وقابلة للتغير حسب سعر الأونصة وسعر الصرف اللحظي.',
    );
  }
}

enum DealType {
  buyScrap,
  sellGold,
}

class LedgerTransaction {
  const LedgerTransaction({
    required this.id,
    required this.timestamp,
    required this.dealType,
    required this.karat,
    required this.weightGrams,
    required this.agreedGramLyd,
    required this.spotGramLyd,
    required this.totalLyd,
    required this.estimatedProfitLyd,
    required this.paymentMode,
    this.customerName = '',
    this.notes = '',
  });

  final String id;
  final DateTime timestamp;
  final DealType dealType;
  final KaratPreset karat;
  final double weightGrams;
  final double agreedGramLyd;
  final double spotGramLyd;
  final double totalLyd;
  final double estimatedProfitLyd;
  final FxRateMode paymentMode;
  final String customerName;
  final String notes;

  Map<String, dynamic> toDbMap() => {
    'id': id,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'deal_type': dealType.name,
    'karat': karat.name,
    'weight_grams': weightGrams,
    'agreed_gram_lyd': agreedGramLyd,
    'spot_gram_lyd': spotGramLyd,
    'total_lyd': totalLyd,
    'estimated_profit_lyd': estimatedProfitLyd,
    'payment_mode': paymentMode.name,
    'customer_name': customerName,
    'notes': notes,
  };

  factory LedgerTransaction.fromDbMap(Map<String, dynamic> map) {
    return LedgerTransaction(
      id: (map['id'] as String?) ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        ((map['timestamp'] as num?) ?? 0).toInt(),
      ),
      dealType: DealType.values.firstWhere(
        (e) => e.name == map['deal_type'],
        orElse: () => DealType.buyScrap,
      ),
      karat: KaratPreset.values.firstWhere(
        (e) => e.name == map['karat'],
        orElse: () => KaratPreset.k18,
      ),
      weightGrams: ((map['weight_grams'] as num?) ?? 0).toDouble(),
      agreedGramLyd: ((map['agreed_gram_lyd'] as num?) ?? 0).toDouble(),
      spotGramLyd: ((map['spot_gram_lyd'] as num?) ?? 0).toDouble(),
      totalLyd: ((map['total_lyd'] as num?) ?? 0).toDouble(),
      estimatedProfitLyd:
          ((map['estimated_profit_lyd'] as num?) ?? 0).toDouble(),
      paymentMode: FxRateMode.values.firstWhere(
        (e) => e.name == map['payment_mode'],
        orElse: () => FxRateMode.parallelCash,
      ),
      customerName: (map['customer_name'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
    );
  }
}

enum AlertMetric {
  goldOunceUsd,
  gram18kLyd,
  gram21kLyd,
  gram24kLyd,
  usdLydParallel,
}

enum AlertDirection {
  aboveOrEqual,
  belowOrEqual,
}

class PriceAlert {
  const PriceAlert({
    required this.id,
    required this.metric,
    required this.direction,
    required this.targetValue,
    this.isEnabled = true,
    this.lastTriggeredAt,
    this.note = '',
  });

  final String id;
  final AlertMetric metric;
  final AlertDirection direction;
  final double targetValue;
  final bool isEnabled;
  final DateTime? lastTriggeredAt;
  final String note;

  bool isConditionMet(double currentValue) {
    return switch (direction) {
      AlertDirection.aboveOrEqual => currentValue >= targetValue,
      AlertDirection.belowOrEqual => currentValue <= targetValue,
    };
  }

  PriceAlert copyWith({
    bool? isEnabled,
    DateTime? lastTriggeredAt,
  }) {
    return PriceAlert(
      id: id,
      metric: metric,
      direction: direction,
      targetValue: targetValue,
      isEnabled: isEnabled ?? this.isEnabled,
      lastTriggeredAt: lastTriggeredAt ?? this.lastTriggeredAt,
      note: note,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'metric': metric.name,
    'direction': direction.name,
    'targetValue': targetValue,
    'isEnabled': isEnabled,
    'lastTriggeredAt': lastTriggeredAt?.toIso8601String(),
    'note': note,
  };

  factory PriceAlert.fromJson(Map<String, dynamic> json) {
    return PriceAlert(
      id: (json['id'] as String?) ?? '',
      metric: AlertMetric.values.firstWhere(
        (e) => e.name == json['metric'],
        orElse: () => AlertMetric.gram18kLyd,
      ),
      direction: AlertDirection.values.firstWhere(
        (e) => e.name == json['direction'],
        orElse: () => AlertDirection.aboveOrEqual,
      ),
      targetValue: ((json['targetValue'] as num?) ?? 0).toDouble(),
      isEnabled: (json['isEnabled'] as bool?) ?? true,
      lastTriggeredAt: json['lastTriggeredAt'] != null
          ? DateTime.tryParse(json['lastTriggeredAt'] as String)
          : null,
      note: (json['note'] as String?) ?? '',
    );
  }
}

class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.detailAr,
    required this.detailEn,
    this.isChecked = false,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String detailAr;
  final String detailEn;
  final bool isChecked;

  ChecklistItem copyWith({bool? isChecked}) {
    return ChecklistItem(
      id: id,
      titleAr: titleAr,
      titleEn: titleEn,
      detailAr: detailAr,
      detailEn: detailEn,
      isChecked: isChecked ?? this.isChecked,
    );
  }
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.tagName,
    required this.releaseTitle,
    required this.releaseNotes,
    required this.htmlUrl,
    required this.isUpdateAvailable,
    this.apkDownloadUrl,
    this.apkFileName,
    this.apkSizeBytes,
    this.publishedAt,
  });

  final String currentVersion;
  final String latestVersion;
  final String tagName;
  final String releaseTitle;
  final String releaseNotes;
  final String htmlUrl;
  final bool isUpdateAvailable;
  final String? apkDownloadUrl;
  final String? apkFileName;
  final int? apkSizeBytes;
  final DateTime? publishedAt;
}
