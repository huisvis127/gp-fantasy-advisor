import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/usage_telemetry.dart';
import '../../core/theme.dart';
import '../screens/settings/privacy_screen.dart';
import 'ref_widgets.dart';

class TelemetryPreferencesCard extends ConsumerWidget {
  const TelemetryPreferencesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncStatus = ref.watch(usageTelemetryStatusProvider);
    final status = asyncStatus.valueOrNull;
    final canChange = status?.available == true && !asyncStatus.isLoading;
    return RefCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHead(
            kicker: 'Privacidad',
            title: 'Ayudar a mejorar la app',
          ),
          const SizedBox(height: 8),
          Text(
            'Opcional: comparte con el desarrollador estadísticas de uso y '
            'diagnósticos mediante los servicios de Google. Puedes cambiar '
            'cada permiso aquí. La app funciona igual si no los activas.',
            style: AppText.body(12, color: AppColors.textSecondary),
          ),
          if (!asyncStatus.isLoading && status?.available != true) ...[
            const SizedBox(height: 8),
            const StatusBanner(
              message:
                  'El envío de estadísticas no está disponible en esta versión.',
            ),
          ],
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Compartir estadísticas de uso'),
            subtitle: const Text(
              'Pantallas y funciones utilizadas. Google procesa un identificador de instalación y datos técnicos; no enviamos tu cuenta ni tus equipos de F1 Fantasy.',
            ),
            value: status?.analyticsEnabled ?? false,
            onChanged: canChange
                ? (value) => ref
                      .read(usageTelemetryStatusProvider.notifier)
                      .setAnalyticsEnabled(value)
                : null,
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Compartir informes de fallos'),
            subtitle: const Text(
              'Diagnóstico de errores y datos técnicos del dispositivo mediante Google Crashlytics.',
            ),
            value: status?.crashReportsEnabled ?? false,
            onChanged: canChange
                ? (value) => ref
                      .read(usageTelemetryStatusProvider.notifier)
                      .setCrashReportsEnabled(value)
                : null,
          ),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()),
            ),
            icon: const Icon(Icons.privacy_tip_outlined),
            label: const Text('Leer política de privacidad'),
          ),
          Text(
            'Desarrollador: Luis priet arenal\nContacto: mayorprietoarenal@gmail.com',
            style: AppText.body(12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
