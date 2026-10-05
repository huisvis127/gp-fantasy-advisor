import 'package:flutter/services.dart';

class ExternalLinks {
  static const _channel = MethodChannel('gpfantasyadvisor/external_links');

  static Future<bool> open(Uri uri) async {
    if (uri.scheme != 'https' ||
        !(uri.host == 'formula1.com' || uri.host.endsWith('.formula1.com'))) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('open', uri.toString()) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
