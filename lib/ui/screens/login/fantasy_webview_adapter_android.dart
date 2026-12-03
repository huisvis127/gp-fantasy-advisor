import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'fantasy_webview_adapter.dart';

/// Android's existing WebView implementation.
class AndroidFantasyWebViewAdapter implements FantasyWebViewAdapter {
  WebViewController? _controller;

  @override
  Future<void> initialize({
    required String initialUrl,
    required Future<void> Function(String url) onPageFinished,
    required void Function(String message) onBridgeMessage,
  }) async {
    final controller = WebViewController();
    _controller = controller;
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.addJavaScriptChannel(
      'F1Bridge',
      onMessageReceived: (message) => onBridgeMessage(message.message),
    );
    await controller.setNavigationDelegate(
      NavigationDelegate(onPageFinished: onPageFinished),
    );
    await controller.loadRequest(Uri.parse(initialUrl));
  }

  WebViewController get _activeController {
    final controller = _controller;
    if (controller == null) {
      throw StateError('Fantasy WebView has not been initialized.');
    }
    return controller;
  }

  @override
  Widget buildView() => WebViewWidget(controller: _activeController);

  @override
  Future<void> loadUrl(String url) =>
      _activeController.loadRequest(Uri.parse(url));

  @override
  Future<String?> currentUrl() => _activeController.currentUrl();

  @override
  Future<void> runJavaScript(String script) =>
      _activeController.runJavaScript(script);

  @override
  Future<String> runJavaScriptReturningResult(String script) async =>
      (await _activeController.runJavaScriptReturningResult(script)).toString();

  @override
  Future<void> dispose() async {
    // webview_flutter owns the platform view lifecycle through WebViewWidget.
  }

  static Future<void> clearBrowserSession() async {
    await WebViewCookieManager().clearCookies();
    final controller = WebViewController();
    await controller.clearCache();
    await controller.clearLocalStorage();
  }
}
