import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:ui' show PlatformDispatcher;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/app_providers.dart';
import 'core/app_locale.dart';
import 'core/alert_settings.dart';
import 'core/providers.dart' show remoteConfigProvider;
import 'core/remote_config.dart';
import 'core/theme.dart';
import 'core/app_appearance.dart';
import 'core/advisor_history.dart';
import 'core/local_diagnostics.dart';
import 'core/usage_telemetry.dart';
import 'ui/screens/root_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  final remoteConfig = await RemoteConfig.load();
  final telemetry = UsageTelemetry();
  await telemetry.initialize();
  final diagnostics = LocalDiagnostics(telemetry: telemetry);
  final originalFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    originalFlutterError?.call(details);
    unawaited(
      diagnostics
          .recordError('flutter', details.exception)
          .catchError((Object _) {}),
    );
  };
  final originalPlatformError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(
      diagnostics
          .recordError('async', error, fatal: true)
          .catchError((Object _) {}),
    );
    return originalPlatformError?.call(error, stack) ?? false;
  };

  runApp(
    ProviderScope(
      overrides: [
        remoteConfigProvider.overrideWithValue(remoteConfig),
        localDiagnosticsProvider.overrideWithValue(diagnostics),
        usageTelemetryProvider.overrideWithValue(telemetry),
      ],
      observers: [DiagnosticsObserver(diagnostics)],
      child: const GpFantasyAdvisorApp(),
    ),
  );
}

class GpFantasyAdvisorApp extends ConsumerStatefulWidget {
  const GpFantasyAdvisorApp({super.key});

  @override
  ConsumerState<GpFantasyAdvisorApp> createState() =>
      _GpFantasyAdvisorAppState();
}

class _GpFantasyAdvisorAppState extends ConsumerState<GpFantasyAdvisorApp> {
  @override
  void initState() {
    super.initState();
    // Sincronización inicial en segundo plano (Fase 1, sección 3): la UI se
    // muestra al instante con lo que haya en caché (o vacío la primera vez)
    // y se refresca sola en cuanto llega la respuesta de red. El estado y
    // los errores de la sync son visibles en la UI (syncControllerProvider).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(syncControllerProvider.notifier).syncNow(forceCurrent: false);
      ref.read(alertSettingsProvider.future);
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final languageCode = ref.watch(appLocaleProvider);
    AppColors.brightness = ref.watch(appAppearanceProvider);
    ref.watch(automaticAdvisorCaptureProvider);
    ref.listen(liveFantasyProvider, (previous, next) {
      final before = previous?.valueOrNull;
      final after = next.valueOrNull;
      if (after != null &&
          (before?.deadline != after.deadline ||
              before?.round != after.round ||
              before?.season != after.season)) {
        unawaited(
          ref
              .read(alertSettingsProvider.notifier)
              .refreshSchedule()
              .catchError((Object _) {}),
        );
      }
    });
    ref.listen(syncControllerProvider, (previous, next) {
      if (previous?.syncing == true && !next.syncing && next.hasWarnings) {
        unawaited(
          ref
              .read(localDiagnosticsProvider)
              .recordError(
                'sync',
                next.fatalError ?? next.report!.errors.join(' '),
              )
              .catchError((Object _) {}),
        );
      }
    });
    ref.listen(driverPredictionsProvider, (previous, next) {
      next.whenData((predictions) {
        final stage =
            ref.read(weekendDataProvider).valueOrNull?.stageLabel ??
            'PRE-FINDE';
        ref
            .read(alertSettingsProvider.notifier)
            .notifyIfRecommendationChanged(predictions, stage);
      });
    });
    return MaterialApp(
      title: 'Polewise car',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: Locale(languageCode),
      supportedLocales: const [
        Locale('es'),
        Locale('en'),
        Locale('it'),
        Locale('de'),
        Locale('id'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const RootShell(),
    );
  }
}

class DiagnosticsObserver extends ProviderObserver {
  DiagnosticsObserver(this.diagnostics);
  final LocalDiagnostics diagnostics;

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    // Use a fixed category for both local and optional remote diagnostics.
    unawaited(
      diagnostics.recordError('provider', error).catchError((Object _) {}),
    );
  }
}
