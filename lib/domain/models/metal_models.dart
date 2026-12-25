import 'dart:convert';

enum MetalType {
  gold,
  silver,
  platinum;

  String get symbol => switch (this) {
    MetalType.gold => 'XAUUSD',
    MetalType.silver => 'XAGUSD',
    MetalType.platinum => 'XPTUSD',
  };

  String get tradingViewSymbol => switch (this) {
    MetalType.gold => 'OANDA:XAUUSD',
    MetalType.silver => 'OANDA:XAGUSD',
    MetalType.platinum => 'OANDA:XPTUSD',
  };
}

enum PrecisionMode {
  exact,
  videoRounded,
}

enum FxRateMode {
  parallelCash,
  checkTransfer,
  official,
}

enum SpreadUnit {
  percentage,
  fixedLydPerGram,
}

enum PieceCondition {
  scrap,
  cleanReusable,
}

enum SecondaryCurrency {
  usd,
  eur,
  tnd,
  egp;

  String get code => name.toUpperCase();
}

enum KaratPreset {
  k24(karat: 24, fineness: 999.9, purity: 1.0, videoDivisor: 31.10),
  k22(karat: 22, fineness: 916.7, purity: 22 / 24, videoDivisor: 33.93),
  k21(karat: 21, fineness: 875.0, purity: 21 / 24, videoDivisor: 35.55),
  k18(karat: 18, fineness: 750.0, purity: 18 / 24, videoDivisor: 41.47),
  k14(karat: 14, fineness: 583.3, purity: 14 / 24, videoDivisor: 53.32);

  const KaratPreset({
    required this.karat,
    required this.fineness,
    required this.purity,
    required this.videoDivisor,
  });

  final int karat;
  final double fineness;
  final double purity;
  final double videoDivisor;

  static const double exactTroyOunceGrams = 31.1034768;

  double divisor(PrecisionMode mode) {
    if (mode == PrecisionMode.videoRounded) return videoDivisor;
    return exactTroyOunceGrams / purity;
  }
}

class PuritySpec {
  const PuritySpec({
    required this.labelAr,
    required this.labelEn,
    required this.purityRatio,
    this.preset,
    this.customFineness,
  });

  factory PuritySpec.fromPreset(KaratPreset preset) {
    return PuritySpec(
      labelAr: 'عيار ${preset.karat}',
      labelEn: '${preset.karat}K',
      purityRatio: preset.purity,
      preset: preset,
      customFineness: preset.fineness,
    );
  }

  factory PuritySpec.fromCustomFineness(double finenessPerThousand) {
    final clamped = finenessPerThousand.clamp(100.0, 1000.0);
    final eqKarat = (clamped / 1000.0) * 24.0;
    return PuritySpec(
      labelAr: 'مخصص (${clamped.toStringAsFixed(0)} سهم / ${eqKarat.toStringAsFixed(1)}K)',
      labelEn: 'Custom (${clamped.toStringAsFixed(0)} / ${eqKarat.toStringAsFixed(1)}K)',
      purityRatio: clamped / 1000.0,
      customFineness: clamped,
    );
  }

  factory PuritySpec.fromCustomKarat(double karat) {
    final clamped = karat.clamp(1.0, 24.0);
    final fineness = (clamped / 24.0) * 1000.0;
    return PuritySpec(
      labelAr: 'عيار ${clamped.toStringAsFixed(1)} (${fineness.toStringAsFixed(0)} سهم)',
      labelEn: '${clamped.toStringAsFixed(1)}K (${fineness.toStringAsFixed(0)})',
      purityRatio: clamped / 24.0,
      customFineness: fineness,
    );
  }

  final String labelAr;
  final String labelEn;
  final double purityRatio;
  final KaratPreset? preset;
  final double? customFineness;

  double divisor(PrecisionMode mode) {
    if (preset != null) {
      return preset!.divisor(mode);
    }
    final ounce = mode == PrecisionMode.videoRounded
        ? 31.10
        : KaratPreset.exactTroyOunceGrams;
    return ounce / purityRatio;
  }

  double get fineness => customFineness ?? (purityRatio * 1000.0);

  Map<String, dynamic> toJson() => {
    'labelAr': labelAr,
    'labelEn': labelEn,
    'purityRatio': purityRatio,
    'preset': preset?.name,
    'customFineness': customFineness,
  };

  factory PuritySpec.fromJson(Map<String, dynamic> json) {
    final presetName = json['preset'] as String?;
    if (presetName != null) {
      final preset = KaratPreset.values.firstWhere(
        (e) => e.name == presetName,
        orElse: () => KaratPreset.k18,
      );
      return PuritySpec.fromPreset(preset);
    }
    return PuritySpec(
      labelAr: (json['labelAr'] as String?) ?? 'عيار 18',
      labelEn: (json['labelEn'] as String?) ?? '18K',
      purityRatio: ((json['purityRatio'] as num?) ?? 0.75).toDouble(),
      customFineness: (json['customFineness'] as num?)?.toDouble(),
    );
  }
}

class SpreadConfig {
  const SpreadConfig({
    this.unit = SpreadUnit.percentage,
    this.excellentDiscount = 1.4,
    this.goodDiscount = 1.9,
    this.minAcceptableDiscount = 2.5,
    this.cleanPieceDiscount = 0.5,
    this.excellentFixedLyd = 13.0,
    this.goodFixedLyd = 18.0,
    this.minAcceptableFixedLyd = 23.0,
    this.cleanPieceFixedLyd = 5.0,
  });

  final SpreadUnit unit;
  final double excellentDiscount;
  final double goodDiscount;
  final double minAcceptableDiscount;
  final double cleanPieceDiscount;
  final double excellentFixedLyd;
  final double goodFixedLyd;
  final double minAcceptableFixedLyd;
  final double cleanPieceFixedLyd;

  SpreadConfig copyWith({
    SpreadUnit? unit,
    double? excellentDiscount,
    double? goodDiscount,
    double? minAcceptableDiscount,
    double? cleanPieceDiscount,
    double? excellentFixedLyd,
    double? goodFixedLyd,
    double? minAcceptableFixedLyd,
    double? cleanPieceFixedLyd,
  }) {
    return SpreadConfig(
      unit: unit ?? this.unit,
      excellentDiscount: excellentDiscount ?? this.excellentDiscount,
      goodDiscount: goodDiscount ?? this.goodDiscount,
      minAcceptableDiscount:
          minAcceptableDiscount ?? this.minAcceptableDiscount,
      cleanPieceDiscount: cleanPieceDiscount ?? this.cleanPieceDiscount,
      excellentFixedLyd: excellentFixedLyd ?? this.excellentFixedLyd,
      goodFixedLyd: goodFixedLyd ?? this.goodFixedLyd,
      minAcceptableFixedLyd:
          minAcceptableFixedLyd ?? this.minAcceptableFixedLyd,
      cleanPieceFixedLyd: cleanPieceFixedLyd ?? this.cleanPieceFixedLyd,
    );
  }

  Map<String, dynamic> toJson() => {
    'unit': unit.name,
    'excellentDiscount': excellentDiscount,
    'goodDiscount': goodDiscount,
    'minAcceptableDiscount': minAcceptableDiscount,
    'cleanPieceDiscount': cleanPieceDiscount,
    'excellentFixedLyd': excellentFixedLyd,
    'goodFixedLyd': goodFixedLyd,
    'minAcceptableFixedLyd': minAcceptableFixedLyd,
    'cleanPieceFixedLyd': cleanPieceFixedLyd,
  };

  factory SpreadConfig.fromJson(Map<String, dynamic> json) {
    return SpreadConfig(
      unit: SpreadUnit.values.firstWhere(
        (e) => e.name == json['unit'],
        orElse: () => SpreadUnit.percentage,
      ),
      excellentDiscount: ((json['excellentDiscount'] as num?) ?? 1.4).toDouble(),
      goodDiscount: ((json['goodDiscount'] as num?) ?? 1.9).toDouble(),
      minAcceptableDiscount:
          ((json['minAcceptableDiscount'] as num?) ?? 2.5).toDouble(),
      cleanPieceDiscount:
          ((json['cleanPieceDiscount'] as num?) ?? 0.5).toDouble(),
      excellentFixedLyd: ((json['excellentFixedLyd'] as num?) ?? 13.0).toDouble(),
      goodFixedLyd: ((json['goodFixedLyd'] as num?) ?? 18.0).toDouble(),
      minAcceptableFixedLyd:
          ((json['minAcceptableFixedLyd'] as num?) ?? 23.0).toDouble(),
      cleanPieceFixedLyd:
          ((json['cleanPieceFixedLyd'] as num?) ?? 5.0).toDouble(),
    );
  }

  String encode() => jsonEncode(toJson());
}
