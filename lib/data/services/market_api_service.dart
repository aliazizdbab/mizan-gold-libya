import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/models/market_snapshot.dart';

enum CustomApiProvider {
  none,
  goldApiIo,
  metalpriceApi,
}

class MarketFetchResult {
  const MarketFetchResult({
    required this.snapshot,
    required this.fetchedMetals,
    required this.fetchedFx,
    this.errorMessage,
  });

  final MarketSnapshot snapshot;
  final bool fetchedMetals;
  final bool fetchedFx;
  final String? errorMessage;
}

/// Fetches live global precious metal prices (XAU, XAG, XPT) and official FX
/// rates (LYD, EUR, TND, EGP) using free no-key APIs with automatic multi-source
/// fallbacks plus optional user-supplied custom API keys.
class MarketApiService {
  MarketApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 9);

  Future<MarketFetchResult> fetchLatestMarket({
    required MarketSnapshot current,
    CustomApiProvider customProvider = CustomApiProvider.none,
    String customApiKey = '',
  }) async {
    double gold = current.goldOunceUsd;
    double silver = current.silverOunceUsd;
    double platinum = current.platinumOunceUsd;
    String metalSource = current.sourceLabel;
    bool fetchedMetals = false;

    double officialLyd = current.officialUsdLyd;
    double usdPerEur = current.usdPerEur;
    double tndPerUsd = current.tndPerUsd;
    double egpPerUsd = current.egpPerUsd;
    bool fetchedFx = false;

    // 1. Optional Custom API Key provider
    if (customProvider != CustomApiProvider.none &&
        customApiKey.trim().isNotEmpty) {
      final customRes = await _fetchFromCustomProvider(
        provider: customProvider,
        apiKey: customApiKey.trim(),
      );
      if (customRes != null) {
        gold = customRes.$1 ?? gold;
        silver = customRes.$2 ?? silver;
        platinum = customRes.$3 ?? platinum;
        metalSource = customProvider == CustomApiProvider.goldApiIo
            ? 'GoldAPI.io (مخصص)'
            : 'MetalpriceAPI (مخصص)';
        fetchedMetals = true;
      }
    }

    // 2. Free no-key Primary: api.gold-api.com (XAU, XAG, XPT)
    if (!fetchedMetals) {
      final goldApiRes = await _fetchFromGoldApiFree();
      if (goldApiRes != null) {
        gold = goldApiRes.$1 ?? gold;
        silver = goldApiRes.$2 ?? silver;
        platinum = goldApiRes.$3 ?? platinum;
        metalSource = 'Gold-API Live (XAUUSD)';
        fetchedMetals = true;
      }
    }

    // 3. Free Fallback 1: goldprice.org dbXRates
    if (!fetchedMetals) {
      final gpRes = await _fetchFromGoldPriceOrg();
      if (gpRes != null) {
        gold = gpRes.$1 ?? gold;
        silver = gpRes.$2 ?? silver;
        metalSource = 'GoldPrice.org Live';
        fetchedMetals = true;
      }
    }

    // 4. Free Fallback 2: CoinGecko PAXG proxy for Gold
    if (!fetchedMetals) {
      final paxg = await _fetchPaxgFallback();
      if (paxg != null) {
        gold = paxg;
        metalSource = 'PAXG Reference Live';
        fetchedMetals = true;
      }
    }

    // 5. Official FX rates (USD -> LYD, EUR, TND, EGP)
    final fxRes = await _fetchFxRates();
    if (fxRes != null) {
      officialLyd = fxRes['LYD'] ?? officialLyd;
      final eurPerUsd = fxRes['EUR'];
      if (eurPerUsd != null && eurPerUsd > 0) {
        usdPerEur = 1.0 / eurPerUsd;
      }
      tndPerUsd = fxRes['TND'] ?? tndPerUsd;
      egpPerUsd = fxRes['EGP'] ?? egpPerUsd;
      fetchedFx = true;
    }

    final updated = current.copyWith(
      goldOunceUsd: current.isManualOunceOverride ? current.goldOunceUsd : gold,
      silverOunceUsd: silver,
      platinumOunceUsd: platinum,
      officialUsdLyd: officialLyd,
      usdPerEur: usdPerEur,
      tndPerUsd: tndPerUsd,
      egpPerUsd: egpPerUsd,
      lastUpdated: (fetchedMetals || fetchedFx)
          ? DateTime.now()
          : current.lastUpdated,
      sourceLabel: fetchedMetals ? metalSource : current.sourceLabel,
      isOfflineFallback: !fetchedMetals && !fetchedFx,
    );

    return MarketFetchResult(
      snapshot: updated,
      fetchedMetals: fetchedMetals,
      fetchedFx: fetchedFx,
      errorMessage: (!fetchedMetals && !fetchedFx)
          ? 'تعذر الاتصال بمصادر الأسعار الحية — يتم عرض آخر أسعار محفوظة.'
          : null,
    );
  }

  Future<(double?, double?, double?)?> _fetchFromCustomProvider({
    required CustomApiProvider provider,
    required String apiKey,
  }) async {
    try {
      if (provider == CustomApiProvider.goldApiIo) {
        final headers = {'x-access-token': apiKey, 'Accept': 'application/json'};
        final xauResp = await _client
            .get(Uri.parse('https://www.goldapi.io/api/XAU/USD'), headers: headers)
            .timeout(_timeout);
        if (xauResp.statusCode != 200) return null;
        final xauJson = jsonDecode(xauResp.body) as Map<String, dynamic>;
        final xau = (xauJson['price'] as num?)?.toDouble();

        double? xag;
        double? xpt;
        try {
          final xagResp = await _client
              .get(Uri.parse('https://www.goldapi.io/api/XAG/USD'), headers: headers)
              .timeout(_timeout);
          if (xagResp.statusCode == 200) {
            xag = ((jsonDecode(xagResp.body) as Map<String, dynamic>)['price']
                    as num?)
                ?.toDouble();
          }
          final xptResp = await _client
              .get(Uri.parse('https://www.goldapi.io/api/XPT/USD'), headers: headers)
              .timeout(_timeout);
          if (xptResp.statusCode == 200) {
            xpt = ((jsonDecode(xptResp.body) as Map<String, dynamic>)['price']
                    as num?)
                ?.toDouble();
          }
        } catch (_) {}
        return xau != null ? (xau, xag, xpt) : null;
      }

      if (provider == CustomApiProvider.metalpriceApi) {
        final uri = Uri.parse(
          'https://api.metalpriceapi.com/v1/latest?api_key=$apiKey&base=USD&currencies=XAU,XAG,XPT',
        );
        final resp = await _client.get(uri).timeout(_timeout);
        if (resp.statusCode != 200) return null;
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final rates = data['rates'] as Map<String, dynamic>?;
        if (rates == null) return null;
        double? invert(String code) {
          final v = (rates[code] as num?)?.toDouble();
          if (v == null || v <= 0) return null;
          return v < 1 ? (1.0 / v) : v;
        }

        final xau = (rates['USDXAU'] as num?)?.toDouble() ?? invert('XAU');
        final xag = (rates['USDXAG'] as num?)?.toDouble() ?? invert('XAG');
        final xpt = (rates['USDXPT'] as num?)?.toDouble() ?? invert('XPT');
        return xau != null ? (xau, xag, xpt) : null;
      }
    } catch (_) {}
    return null;
  }

  Future<(double?, double?, double?)?> _fetchFromGoldApiFree() async {
    try {
      final results = await Future.wait([
        _getSingleGoldApiPrice('XAU'),
        _getSingleGoldApiPrice('XAG'),
        _getSingleGoldApiPrice('XPT'),
      ]);
      if (results[0] != null && results[0]! > 500) {
        return (results[0], results[1], results[2]);
      }
    } catch (_) {}
    return null;
  }

  Future<double?> _getSingleGoldApiPrice(String symbol) async {
    try {
      final resp = await _client
          .get(
            Uri.parse('https://api.gold-api.com/price/$symbol'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(_timeout);
      if (resp.statusCode == 200) {
        final map = jsonDecode(resp.body) as Map<String, dynamic>;
        return (map['price'] as num?)?.toDouble();
      }
    } catch (_) {}
    return null;
  }

  Future<(double?, double?)?> _fetchFromGoldPriceOrg() async {
    try {
      final resp = await _client
          .get(
            Uri.parse('https://data-asg.goldprice.org/dbXRates/USD'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(_timeout);
      if (resp.statusCode == 200) {
        final map = jsonDecode(resp.body) as Map<String, dynamic>;
        final items = map['items'] as List<dynamic>?;
        if (items != null && items.isNotEmpty) {
          final first = items.first as Map<String, dynamic>;
          final xau = (first['xauPrice'] as num?)?.toDouble();
          final xag = (first['xagPrice'] as num?)?.toDouble();
          if (xau != null && xau > 500) return (xau, xag);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<double?> _fetchPaxgFallback() async {
    try {
      final resp = await _client
          .get(
            Uri.parse(
              'https://api.coingecko.com/api/v3/simple/price?ids=pax-gold&vs_currencies=usd',
            ),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(_timeout);
      if (resp.statusCode == 200) {
        final map = jsonDecode(resp.body) as Map<String, dynamic>;
        final pax = map['pax-gold'] as Map<String, dynamic>?;
        final usd = (pax?['usd'] as num?)?.toDouble();
        if (usd != null && usd > 500) return usd;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, double>?> _fetchFxRates() async {
    // Primary: open.er-api.com (no key required)
    try {
      final resp = await _client
          .get(
            Uri.parse('https://open.er-api.com/v6/latest/USD'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(_timeout);
      if (resp.statusCode == 200) {
        final map = jsonDecode(resp.body) as Map<String, dynamic>;
        final rates = map['rates'] as Map<String, dynamic>?;
        if (rates != null) {
          return {
            if (rates['LYD'] is num) 'LYD': (rates['LYD'] as num).toDouble(),
            if (rates['EUR'] is num) 'EUR': (rates['EUR'] as num).toDouble(),
            if (rates['TND'] is num) 'TND': (rates['TND'] as num).toDouble(),
            if (rates['EGP'] is num) 'EGP': (rates['EGP'] as num).toDouble(),
          };
        }
      }
    } catch (_) {}

    // Fallback: fawazahmed0 currency-api
    try {
      final resp = await _client
          .get(
            Uri.parse(
              'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.json',
            ),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(_timeout);
      if (resp.statusCode == 200) {
        final map = jsonDecode(resp.body) as Map<String, dynamic>;
        final rates = map['usd'] as Map<String, dynamic>?;
        if (rates != null) {
          return {
            if (rates['lyd'] is num) 'LYD': (rates['lyd'] as num).toDouble(),
            if (rates['eur'] is num) 'EUR': (rates['eur'] as num).toDouble(),
            if (rates['tnd'] is num) 'TND': (rates['tnd'] as num).toDouble(),
            if (rates['egp'] is num) 'EGP': (rates['egp'] as num).toDouble(),
          };
        }
      }
    } catch (_) {}

    return null;
  }
}
