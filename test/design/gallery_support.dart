import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the same bundled typefaces shipped by the app. No network font lookup
/// or test-only replacement font is used in visual-review captures.
Future<void> loadBundledDesignFonts() async {
  const families = <String, List<String>>{
    'Syne': ['assets/fonts/Syne-Bold.ttf'],
    'DMSans': [
      'assets/fonts/DMSans-Regular.ttf',
      'assets/fonts/DMSans-Bold.ttf',
    ],
    'JetBrainsMono': [
      'assets/fonts/JetBrainsMono-Medium.ttf',
      'assets/fonts/JetBrainsMono-ExtraBold.ttf',
    ],
    'Barlow': [
      'assets/fonts/Barlow-Regular.ttf',
      'assets/fonts/Barlow-Medium.ttf',
      'assets/fonts/Barlow-SemiBold.ttf',
      'assets/fonts/Barlow-Bold.ttf',
    ],
    'BarlowCondensed': [
      'assets/fonts/BarlowCondensed-Medium.ttf',
      'assets/fonts/BarlowCondensed-Bold.ttf',
      'assets/fonts/BarlowCondensed-ExtraBold.ttf',
    ],
    'MaterialIcons': ['fonts/MaterialIcons-Regular.otf'],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final asset in entry.value) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }
}

void setGalleryViewport(
  WidgetTester tester, {
  Size size = const Size(360, 820),
  double textScale = 1,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> captureReviewImage(
  WidgetTester tester,
  String filename, {
  String boundaryKey = 'review-capture',
}) async {
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(Key(boundaryKey)),
  );
  await tester
      .runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw StateError('No se pudo codificar $filename');
          final directory = Directory('design-previews');
          await directory.create(recursive: true);
          await File(
            '${directory.path}${Platform.pathSeparator}$filename',
          ).writeAsBytes(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      })
      .timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw TimeoutException(
          'Timeout capturando $filename después de 30 segundos',
        ),
      );
}
