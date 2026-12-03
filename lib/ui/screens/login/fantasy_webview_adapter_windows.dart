import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:webview_windows/webview_windows.dart';

import 'fantasy_webview_adapter.dart';
import 'fantasy_webview_bridge_codec.dart';
import 'fantasy_webview_origin.dart';

/// Windows uses the system WebView2 runtime. The bridge adapts the app's
/// existing F1Bridge.postMessage calls to WebView2's native message channel.
class WindowsFantasyWebViewAdapter implements FantasyWebViewAdapter {
  static Future<void>? _environmentInitialization;

  WebviewController? _controller;
  StreamSubscription<String>? _urlSubscription;
  StreamSubscription<LoadingState>? _loadingSubscription;
  StreamSubscription<dynamic>? _messageSubscription;
  Future<void> Function(String url)? _onPageFinished;
  void Function(String message)? _onBridgeMessage;
  String? _currentUrl;
  bool _initialized = false;
  bool _disposed = false;

  @override
  Future<void> initialize({
    required String initialUrl,
    required Future<void> Function(String url) onPageFinished,
    required void Function(String message) onBridgeMessage,
  }) async {
    _onPageFinished = onPageFinished;
    _onBridgeMessage = onBridgeMessage;
    if (_disposed) return;
    try {
      await _ensureEnvironmentInitialized();
      if (_disposed) return;
      final controller = WebviewController();
      _controller = controller;
      await controller.initialize();
    } on PlatformException catch (error) {
      if (error.code == 'environment_creation_failed' ||
          error.code == 'webview_creation_failed' ||
          error.code == 'unsupported_platform') {
        throw StateError(
          'Windows necesita Microsoft Edge WebView2 Runtime para abrir el inicio de sesión. '
          'Instálalo desde https://developer.microsoft.com/microsoft-edge/webview2/ y vuelve a intentarlo.',
        );
      }
      rethrow;
    }
    if (_disposed) {
      final controller = _controller;
      if (controller?.value.isInitialized ?? false) {
        await controller!.dispose();
      }
      return;
    }
    final controller = _controller!;
    _initialized = true;
    await controller.setPopupWindowPolicy(WebviewPopupWindowPolicy.sameWindow);
    _urlSubscription = controller.url.listen((url) => _currentUrl = url);
    _messageSubscription = controller.webMessage.listen((message) {
      try {
        final encoded = encodeWindowsBridgeMessage(message);
        _onBridgeMessage?.call(encoded);
      } catch (_) {
        // Ignore malformed browser messages; capture remains user initiated.
      }
    }, onError: (Object _) {});
    _loadingSubscription = controller.loadingState.listen((state) {
      if (state == LoadingState.navigationCompleted) {
        unawaited(_notifyPageFinished());
      }
    });
    await controller.loadUrl(initialUrl);
  }

  Future<void> _notifyPageFinished() async {
    if (_disposed) return;
    final url = _currentUrl;
    // Keep the native message bridge scoped to the exact trusted capture host.
    if (url == null || !isOfficialFantasyOrigin(url)) return;
    try {
      await _installBridge();
      if (!_disposed) await _onPageFinished?.call(url);
    } catch (_) {
      // Transient navigation errors remain recoverable through the capture
      // button after the official page finishes loading.
    }
  }

  Future<void> _installBridge() async {
    try {
      await _activeController.executeScript(r'''
(function () {
  if (!window.chrome || !window.chrome.webview) return;
  window.F1Bridge = {
    postMessage: function (message) {
      try {
        window.chrome.webview.postMessage(JSON.parse(message));
      } catch (_) {
        window.chrome.webview.postMessage(message);
      }
    }
  };
})()
''');
    } catch (_) {
      // Identity interstitials can reject script execution during navigation.
    }
  }

  WebviewController get _activeController {
    if (!_initialized) {
      throw StateError('Fantasy WebView has not been initialized.');
    }
    final controller = _controller;
    if (controller == null) {
      throw StateError('Fantasy WebView has not been initialized.');
    }
    return controller;
  }

  @override
  Widget buildView() => Webview(_activeController);

  @override
  Future<void> loadUrl(String url) => _activeController.loadUrl(url);

  @override
  Future<String?> currentUrl() async => _currentUrl;

  @override
  Future<void> runJavaScript(String script) async {
    await _activeController.executeScript(script);
  }

  @override
  Future<String> runJavaScriptReturningResult(String script) async {
    final result = await _activeController.executeScript(script);
    return result is String ? result : jsonEncode(result);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _urlSubscription?.cancel();
    await _loadingSubscription?.cancel();
    await _messageSubscription?.cancel();
    final controller = _controller;
    if (_initialized && controller != null) await controller.dispose();
  }

  static Future<void> clearBrowserSession() async {
    await _ensureEnvironmentInitialized();
    final controller = WebviewController();
    try {
      await controller.initialize();
      await controller.clearCookies();
      await controller.clearCache();
      final navigated = controller.loadingState.firstWhere(
        (state) => state == LoadingState.navigationCompleted,
      );
      await controller.loadUrl('https://fantasy.formula1.com/');
      await navigated.timeout(const Duration(seconds: 20));
      try {
        await controller.executeScript(
          'try { localStorage.clear(); sessionStorage.clear(); } catch (_) {}',
        );
      } catch (_) {
        // Cookie and cache cleanup still succeeds if storage is unavailable.
      }
    } finally {
      if (controller.value.isInitialized) await controller.dispose();
    }
  }

  static Future<void> _ensureEnvironmentInitialized() async {
    final existing = _environmentInitialization;
    if (existing != null) {
      await existing;
      return;
    }

    final initialization = _initializeEnvironment();
    _environmentInitialization = initialization;
    try {
      await initialization;
    } catch (_) {
      if (identical(_environmentInitialization, initialization)) {
        _environmentInitialization = null;
      }
      rethrow;
    }
  }

  static Future<void> _initializeEnvironment() async {
    final appSupport = await getApplicationSupportDirectory();
    final userData = Directory(p.join(appSupport.path, 'fantasy_webview'));
    await userData.create(recursive: true);
    await WebviewController.initializeEnvironment(userDataPath: userData.path);
  }
}
