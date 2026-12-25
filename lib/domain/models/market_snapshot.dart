import 'metal_models.dart';

class MarketSnapshot {
  const MarketSnapshot({
    required this.goldOunceUsd,
    required this.silverOunceUsd,
    required this.platinumOunceUsd,
    required this.parallelCashUsdLyd,
    required this.checkTransferUsdLyd,
    required this.officialUsdLyd,
    required this.usdPerEur,
    required this.tndPerUsd,
    required this.egpPerUsd,
    required this.activeFxMode,
    required this.lastUpdated,
    required this.sourceLabel,
    this.isManualOunceOverride = false,
    this.isOfflineFallback = false,
  });

  factory MarketSnapshot.initial() {
    // Realistic defaults anchored to the video analysis snapshot until live sync completes.
    return MarketSnapshot(
      goldOunceUsd: 3568.0,
      silverOunceUsd: 42.50,
      platinumOunceUsd: 1085.0,
      parallelCashUsdLyd: 11.08,
      checkTransferUsdLyd: 11.45,
      officialUsdLyd: 4.88,
      usdPerEur: 1.08,
      tndPerUsd: 3.12,
      egpPerUsd: 49.50,
      activeFxMode: FxRateMode.parallelCash,
      lastUpdated: DateTime.now(),
      sourceLabel: 'مرجع محلي محفوظ',
      isOfflineFallback: true,
    );
  }

  final double goldOunceUsd;
  final double silverOunceUsd;
  final double platinumOunceUsd;
  final double parallelCashUsdLyd;
  final double checkTransferUsdLyd;
  final double officialUsdLyd;
  final double usdPerEur;
  final double tndPerUsd;
  final double egpPerUsd;
  final FxRateMode activeFxMode;
  final DateTime lastUpdated;
  final String sourceLabel;
  final bool isManualOunceOverride;
  final bool isOfflineFallback;

  double get activeUsdLyd => switch (activeFxMode) {
    FxRateMode.parallelCash => parallelCashUsdLyd,
    FxRateMode.checkTransfer => checkTransferUsdLyd,
    FxRateMode.official => officialUsdLyd,
  };

  double ounceUsdFor(MetalType metal) => switch (metal) {
    MetalType.gold => goldOunceUsd,
    MetalType.silver => silverOunceUsd,
    MetalType.platinum => platinumOunceUsd,
  };

  double convertFromLyd(double amountLyd, SecondaryCurrency currency) {
    if (activeUsdLyd <= 0) return 0;
    final usd = amountLyd / activeUsdLyd;
    return switch (currency) {
      SecondaryCurrency.usd => usd,
      SecondaryCurrency.eur => usdPerEur > 0 ? usd / usdPerEur : 0,
      SecondaryCurrency.tnd => usd * tndPerUsd,
      SecondaryCurrency.egp => usd * egpPerUsd,
    };
  }

  MarketSnapshot copyWith({
    double? goldOunceUsd,
    double? silverOunceUsd,
    double? platinumOunceUsd,
    double? parallelCashUsdLyd,
    double? checkTransferUsdLyd,
    double? officialUsdLyd,
    double? usdPerEur,
    double? tndPerUsd,
    double? egpPerUsd,
    FxRateMode? activeFxMode,
    DateTime? lastUpdated,
    String? sourceLabel,
    bool? isManualOunceOverride,
    bool? isOfflineFallback,
  }) {
    return MarketSnapshot(
      goldOunceUsd: goldOunceUsd ?? this.goldOunceUsd,
      silverOunceUsd: silverOunceUsd ?? this.silverOunceUsd,
      platinumOunceUsd: platinumOunceUsd ?? this.platinumOunceUsd,
      parallelCashUsdLyd: parallelCashUsdLyd ?? this.parallelCashUsdLyd,
      checkTransferUsdLyd: checkTransferUsdLyd ?? this.checkTransferUsdLyd,
      officialUsdLyd: officialUsdLyd ?? this.officialUsdLyd,
      usdPerEur: usdPerEur ?? this.usdPerEur,
      tndPerUsd: tndPerUsd ?? this.tndPerUsd,
      egpPerUsd: egpPerUsd ?? this.egpPerUsd,
      activeFxMode: activeFxMode ?? this.activeFxMode,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      sourceLabel: sourceLabel ?? this.sourceLabel,
      isManualOunceOverride:
          isManualOunceOverride ?? this.isManualOunceOverride,
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
    );
  }

  Map<String, dynamic> toJson() => {
    'goldOunceUsd': goldOunceUsd,
    'silverOunceUsd': silverOunceUsd,
    'platinumOunceUsd': platinumOunceUsd,
    'parallelCashUsdLyd': parallelCashUsdLyd,
    'checkTransferUsdLyd': checkTransferUsdLyd,
    'officialUsdLyd': officialUsdLyd,
    'usdPerEur': usdPerEur,
    'tndPerUsd': tndPerUsd,
    'egpPerUsd': egpPerUsd,
    'activeFxMode': activeFxMode.name,
    'lastUpdated': lastUpdated.toIso8601String(),
    'sourceLabel': sourceLabel,
    'isManualOunceOverride': isManualOunceOverride,
    'isOfflineFallback': isOfflineFallback,
  };

  factory MarketSnapshot.fromJson(Map<String, dynamic> json) {
    return MarketSnapshot(
      goldOunceUsd: ((json['goldOunceUsd'] as num?) ?? 3568.0).toDouble(),
      silverOunceUsd: ((json['silverOunceUsd'] as num?) ?? 42.5).toDouble(),
      platinumOunceUsd: ((json['platinumOunceUsd'] as num?) ?? 1085.0).toDouble(),
      parallelCashUsdLyd:
          ((json['parallelCashUsdLyd'] as num?) ?? 11.08).toDouble(),
      checkTransferUsdLyd:
          ((json['checkTransferUsdLyd'] as num?) ?? 11.45).toDouble(),
      officialUsdLyd: ((json['officialUsdLyd'] as num?) ?? 4.88).toDouble(),
      usdPerEur: ((json['usdPerEur'] as num?) ?? 1.08).toDouble(),
      tndPerUsd: ((json['tndPerUsd'] as num?) ?? 3.12).toDouble(),
      egpPerUsd: ((json['egpPerUsd'] as num?) ?? 49.50).toDouble(),
      activeFxMode: FxRateMode.values.firstWhere(
        (e) => e.name == json['activeFxMode'],
        orElse: () => FxRateMode.parallelCash,
      ),
      lastUpdated:
          DateTime.tryParse((json['lastUpdated'] as String?) ?? '') ??
          DateTime.now(),
      sourceLabel: (json['sourceLabel'] as String?) ?? 'محفوظ محلياً',
      isManualOunceOverride: (json['isManualOunceOverride'] as bool?) ?? false,
      isOfflineFallback: (json['isOfflineFallback'] as bool?) ?? false,
    );
  }
}
