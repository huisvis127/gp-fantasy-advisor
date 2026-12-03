import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/ui/screens/login/fantasy_webview_bridge_codec.dart';

void main() {
  test('WebView2 decoded payloads become valid capture JSON', () {
    final encoded = encodeWindowsBridgeMessage({
      'captureRequestId': 17,
      'teams': {
        '1': {'gameDay': 4},
      },
    });

    expect(jsonDecode(encoded), {
      'captureRequestId': 17,
      'teams': {
        '1': {'gameDay': 4},
      },
    });
  });

  test('already encoded messages preserve the Android bridge format', () {
    const encoded = '{"captureRequestId":17,"error":"offline"}';

    expect(encodeWindowsBridgeMessage(encoded), encoded);
    expect(jsonDecode(encodeWindowsBridgeMessage(encoded)), {
      'captureRequestId': 17,
      'error': 'offline',
    });
  });
}
