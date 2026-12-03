import 'dart:convert';

/// Converts WebView2's decoded web-message value to the same JSON string the
/// Android JavaScript channel delivers to the capture flow.
String encodeWindowsBridgeMessage(Object? message) =>
    message is String ? message : jsonEncode(message);
