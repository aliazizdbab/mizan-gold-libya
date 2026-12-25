import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Mobile (Android/iOS) TradingView embedded widget using WebView.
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
  late WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(
        widget.isDark ? const Color(0xFF14151B) : const Color(0xFFFFFFFF),
      )
      ..loadHtmlString(_buildHtml());
  }

  @override
  void didUpdateWidget(covariant PlatformTradingViewEmbed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol ||
        oldWidget.isDark != widget.isDark ||
        oldWidget.isArabic != widget.isArabic) {
      _controller.loadHtmlString(_buildHtml());
    }
  }

  String _buildHtml() {
    final theme = widget.isDark ? 'dark' : 'light';
    final locale = widget.isArabic ? 'ar_AE' : 'en';
    final bg = widget.isDark ? '#14151B' : '#FFFFFF';
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>
    html, body { margin: 0; padding: 0; width: 100%; height: 100%; background: $bg; overflow: hidden; }
  </style>
</head>
<body>
  <div class="tradingview-widget-container" style="height:100%;width:100%">
    <div class="tradingview-widget-container__widget" style="height:100%;width:100%"></div>
    <script type="text/javascript" src="https://s3.tradingview.com/external-embedding/embed-widget-advanced-chart.js" async>
    {
      "autosize": true,
      "symbol": "${widget.symbol}",
      "interval": "60",
      "timezone": "Africa/Tripoli",
      "theme": "$theme",
      "style": "1",
      "locale": "$locale",
      "allow_symbol_change": true,
      "hide_top_toolbar": false,
      "save_image": false,
      "calendar": false
    }
    </script>
  </div>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _controller);
  }
}
