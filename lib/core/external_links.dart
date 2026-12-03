import 'dart:io';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class ExternalLinks {
  static const _channel = MethodChannel('gpfantasyadvisor/external_links');

  static Future<bool> open(Uri uri) async {
    if (uri.scheme != 'https' ||
        !(uri.host == 'formula1.com' || uri.host.endsWith('.formula1.com'))) {
      return false;
    }
    if (Platform.isWindows) {
      try {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      } on PlatformException {
        return false;
      } on MissingPluginException {
        return false;
      }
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
