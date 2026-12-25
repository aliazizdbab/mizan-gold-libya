import 'dart:ui_web' as ui_web;
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

/// Web TradingView interactive chart embed via HTML iframe.
class PlatformTradingViewEmbed extends StatefulWidget {
  const PlatformTradingViewEmbed({
    super.key,
    required this.symbol,
    required this.isDark,
    required this.isArabic,
  });

  final String symbol;
  final bool isDark;
  final bool isArabic;

  @override
  State<PlatformTradingViewEmbed> createState() =>
      _PlatformTradingViewEmbedState();
}

class _PlatformTradingViewEmbedState extends State<PlatformTradingViewEmbed> {
  static int _counter = 0;
  late String _viewType;

  @override
  void initState() {
    super.initState();
    _registerView();
  }

  @override
  void didUpdateWidget(covariant PlatformTradingViewEmbed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol ||
        oldWidget.isDark != widget.isDark ||
        oldWidget.isArabic != widget.isArabic) {
      _registerView();
    }
  }

  void _registerView() {
    _counter++;
    _viewType = 'tv-chart-iframe-$_counter';
    final theme = widget.isDark ? 'dark' : 'light';
    final locale = widget.isArabic ? 'ar_AE' : 'en';
    final encodedSymbol = Uri.encodeComponent(widget.symbol);
    final url =
        'https://s.tradingview.com/widgetembed/?symbol=$encodedSymbol&interval=60&hidesidetoolbar=1&symboledit=1&saveimage=0&toolbarbg=f1f3f6&theme=$theme&style=1&timezone=Africa%2FTripoli&locale=$locale';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = web.HTMLIFrameElement()
        ..src = url
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allowFullscreen = true;
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(key: ValueKey(_viewType), viewType: _viewType);
  }
}
