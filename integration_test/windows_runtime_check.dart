// Native Windows smoke entrypoint. Build explicitly with --target; never shipped.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gp_fantasy_advisor/main.dart' as app;
import 'package:gp_fantasy_advisor/data/db/database.dart';
import 'package:gp_fantasy_advisor/ui/widgets/lazy_tab_stack.dart';
import 'package:gp_fantasy_advisor/ui/screens/login/fantasy_webview_adapter.dart';

Iterable<Element> _elements() sync* {
  final root = WidgetsBinding.instance.rootElement;
  if (root == null) return;
  final pending = <Element>[root];
  while (pending.isNotEmpty) {
    final current = pending.removeLast();
    yield current;
    current.visitChildren(pending.add);
  }
}

Iterable<Element> _descendants(Element root) sync* {
  final pending = <Element>[root];
  while (pending.isNotEmpty) {
    final current = pending.removeLast();
    yield current;
    current.visitChildren(pending.add);
  }
}

Future<void> _wait(bool Function() condition, String label) async {
  final deadline = DateTime.now().add(const Duration(seconds: 45));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) throw StateError('Timeout: $label');
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

Future<void> main() async {
  final report = <String, Object?>{'platform': Platform.operatingSystem};
  final reportPath = Platform.environment['POLEWISE_WINDOWS_SMOKE_REPORT'];
  var failed = false;
  Future<void> check(String name, Future<Object?> Function() action) async {
    try {
      report[name] = {'passed': true, 'result': await action()};
    } catch (error, stack) {
      failed = true;
      report[name] = {'passed': false, 'error': '$error', 'stack': '$stack'};
    }
  }

  await check('application', () async {
    await app.main();
    await _wait(
      () => _elements().any((e) => e.widget is LazyTabStack),
      'first application frame',
    );
    final tabs = <String>[];
    for (var index = 0; index < 6; index++) {
      final navigation = _elements()
          .where((e) {
            final widget = e.widget;
            return widget is Semantics &&
                widget.properties.button == true &&
                widget.properties.selected != null &&
                _descendants(e).any((child) {
                  final text = child.widget;
                  return text is Text &&
                      const {
                        'RESUMEN',
                        'OVERVIEW',
                        'ANÁLISIS',
                        'ANALYSIS',
                        'FANTASY',
                        'GRANDES\nPREMIOS',
                        'GRANDS\nPRIX',
                        'LIGA',
                        'LEAGUE',
                        'CAMPEONATO',
                        'CHAMPIONSHIP',
                      }.contains(text.data);
                });
          })
          .toList()
          .reversed
          .toList();
      if (navigation.length != 6) {
        throw StateError(
          'Expected six navigation buttons: ${navigation.length}',
        );
      }
      final target = navigation[index];
      final button = _descendants(
        target,
      ).map((e) => e.widget).whereType<InkWell>().single;
      button.onTap!();
      await _wait(
        () =>
            _elements()
                .map((e) => e.widget)
                .whereType<LazyTabStack>()
                .first
                .index ==
            index,
        'navigation $index',
      );
      await Future<void>.delayed(const Duration(milliseconds: 700));
      final stack = _elements()
          .map((e) => e.widget)
          .whereType<LazyTabStack>()
          .first;
      tabs.add('${stack.children[index].runtimeType}');
    }
    return {'screens': tabs};
  });
  await check('sqlite', () async {
    final database = AppDatabase();
    try {
      return {
        'drivers': (await database.allDrivers()).length,
        'races': (await database.allRaces(2026)).length,
      };
    } finally {
      await database.close();
    }
  });
  await check('preferences', () async {
    final preferences = await SharedPreferences.getInstance();
    const key = 'windows_runtime_probe_v1';
    try {
      await preferences.setString(key, 'ok');
      if (preferences.getString(key) != 'ok') throw StateError('Read mismatch');
      return 'write/read/remove';
    } finally {
      await preferences.remove(key);
    }
  });
  await check('secure_storage', () async {
    const storage = FlutterSecureStorage();
    const key = 'windows_runtime_probe_v1';
    try {
      await storage.write(key: key, value: 'ok');
      if (await storage.read(key: key) != 'ok') {
        throw StateError('Read mismatch');
      }
      return 'write/read/remove';
    } finally {
      await storage.delete(key: key);
    }
  });
  await check('fantasy_webview', () async {
    final browser = FantasyWebViewAdapter();
    final loaded = Completer<void>();
    final message = Completer<String>();
    try {
      await browser.initialize(
        initialUrl: 'https://fantasy.formula1.com/',
        onPageFinished: (_) async {
          if (!loaded.isCompleted) loaded.complete();
        },
        onBridgeMessage: (value) {
          if (!message.isCompleted) message.complete(value);
        },
      );
      final navigator = _elements()
          .whereType<StatefulElement>()
          .map((e) => e.state)
          .whereType<NavigatorState>()
          .first;
      unawaited(
        navigator.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(body: browser.buildView()),
          ),
        ),
      );
      await loaded.future.timeout(const Duration(seconds: 45));
      final title = await browser.runJavaScriptReturningResult(
        'document.title',
      );
      await browser.runJavaScript(
        'F1Bridge.postMessage(JSON.stringify({probe: "ok"}))',
      );
      final decoded = jsonDecode(
        await message.future.timeout(const Duration(seconds: 5)),
      );
      if (decoded is! Map || decoded['probe'] != 'ok') {
        throw StateError('Bridge mismatch');
      }
      return {
        'url': await browser.currentUrl(),
        'title': title,
        'bridge': 'ok',
      };
    } finally {
      await browser.dispose();
    }
  });
  report['passed'] = !failed;
  if (reportPath != null) {
    await File(
      reportPath,
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(report));
  }
  exit(failed ? 1 : 0);
}
