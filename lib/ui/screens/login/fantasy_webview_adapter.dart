import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'fantasy_webview_adapter_android.dart';
import 'fantasy_webview_adapter_windows.dart';

/// Small platform boundary for the official Fantasy login browser.
///
/// The capture flow stays shared so both embedded browsers use the same
/// origin checks, API requests, timeout handling, and persistence behavior.
abstract interface class FantasyWebViewAdapter {
  factory FantasyWebViewAdapter() => switch (defaultTargetPlatform) {
    TargetPlatform.windows => WindowsFantasyWebViewAdapter(),
    _ => AndroidFantasyWebViewAdapter(),
  };

  Future<void> initialize({
    required String initialUrl,
    required Future<void> Function(String url) onPageFinished,
    required void Function(String message) onBridgeMessage,
  });

  Widget buildView();

  Future<void> loadUrl(String url);

  Future<String?> currentUrl();

  Future<void> runJavaScript(String script);

  Future<String> runJavaScriptReturningResult(String script);

  Future<void> dispose();

  static Future<void> clearBrowserSession() async {
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
        await WindowsFantasyWebViewAdapter.clearBrowserSession();
      default:
        await AndroidFantasyWebViewAdapter.clearBrowserSession();
    }
  }
}
