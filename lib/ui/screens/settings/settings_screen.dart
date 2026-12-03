import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/app_providers.dart';
import '../../../core/app_locale.dart';
import '../../../core/alert_settings.dart';
import '../../../core/local_diagnostics.dart';
import '../../../core/theme.dart';
import '../../../core/app_appearance.dart';
import '../../widgets/ref_widgets.dart';
import '../../widgets/telemetry_preferences_card.dart';
import '../login/fantasy_login_screen.dart';

/// Pantalla «Ajustes»: sincronización manual con informe visible, pesos del
/// modelo, y el login de F1 Fantasy como algo TOTALMENTE OPCIONAL (solo para
/// importar tu equipo; toda la app funciona sin cuenta y sin liga).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Theme.of(context);
    final sync = ref.watch(syncControllerProvider);
    final alerts = ref.watch(alertSettingsProvider);
    final live = ref.watch(liveFantasyProvider);
    final diagnosticsEnabled = ref.watch(localDiagnosticsEnabledProvider);
    final diagnosticsRevision = ref.watch(localDiagnosticsRevisionProvider);
    final deadlineAlertsSupported = ref
        .read(alertServiceProvider)
        .canScheduleDeadlineAlerts;
    final languageCode = ref.watch(appLocaleProvider);
    final strings = AppStrings(languageCode);

    return Scaffold(
      appBar: AppBar(title: Text(strings.t('settings'))),
      body: ListView(
        padding: AppSpacing.screen,
        children: [
          const SectionHead(
            kicker: 'Preferencias',
            title: 'Tu app, a tu manera',
          ),
          const SizedBox(height: 16),
          RefCard(
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                Icons.light_mode_rounded,
                color: AppColors.textPrimary,
              ),
              title: Text('Modo claro', style: AppText.syne(22)),
              subtitle: Text(
                'Fondos suaves y colores con buen contraste.',
                style: AppText.body(12, color: AppColors.textSecondary),
              ),
              value: ref.watch(appAppearanceProvider) == Brightness.light,
              onChanged: (enabled) => ref
                  .read(appAppearanceProvider.notifier)
                  .setLightMode(enabled),
            ),
          ),
          const SizedBox(height: 14),
          RefCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(
                  kicker: strings.t('settings'),
                  title: strings.t('language'),
                ),
                const SizedBox(height: 8),
                Text(
                  strings.t('language_sub'),
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final code in supportedLanguageCodes)
                      ChoiceChip(
                        label: Text(AppStrings.languageNames[code]!),
                        selected: languageCode == code,
                        onSelected: (_) => ref
                            .read(appLocaleProvider.notifier)
                            .setLanguage(code),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RefCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHead(kicker: 'Datos', title: 'Sincronización'),
                const SizedBox(height: 8),
                Text(
                  sync.lastSync == null
                      ? 'Todavía no se ha sincronizado en esta sesión.'
                      : 'Última sincronización: ${DateFormat('dd/MM HH:mm').format(sync.lastSync!)}.',
                  style: AppText.body(12.5, color: AppColors.textSecondary),
                ),
                if (sync.report != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${sync.report!.racesSynced} carreras de calendario · '
                    '${sync.report!.resultsSynced} resultados nuevos · '
                    '${sync.report!.pricesSynced} precios.',
                    style: AppText.body(11.5, color: AppColors.textTertiary),
                  ),
                ],
                if (sync.report?.errors.isNotEmpty ?? false) ...[
                  const SizedBox(height: 8),
                  StatusBanner(
                    message: sync.report!.errors.join('\n'),
                    isError: true,
                  ),
                ],
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: sync.syncing
                      ? null
                      : () =>
                            ref.read(syncControllerProvider.notifier).syncNow(),
                  child: Text(
                    sync.syncing ? 'SINCRONIZANDO…' : 'SINCRONIZAR AHORA',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RefCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHead(
                  kicker: 'Recordatorios',
                  title: 'Avisos de F1 Fantasy',
                ),
                const SizedBox(height: 7),
                Text(
                  deadlineAlertsSupported
                      ? 'Los avisos usan el cierre oficial del feed de F1 Fantasy y '
                            'se programan en la hora local de este dispositivo.'
                      : 'En Windows, los recordatorios de cierre requieren la '
                            'versión instalada como MSIX. Windows no permite '
                            'cancelar avisos programados en la versión portátil.',
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Avisarme antes del cierre oficial',
                    style: AppText.body(13, weight: FontWeight.w700),
                  ),
                  value: alerts.valueOrNull?.enabled ?? false,
                  onChanged: alerts.isLoading
                      ? null
                      : (value) async {
                          final accepted = await ref
                              .read(alertSettingsProvider.notifier)
                              .setEnabled(value);
                          if (context.mounted && value && !accepted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  deadlineAlertsSupported
                                      ? 'No se concedió permiso para avisos.'
                                      : 'Los recordatorios de cierre requieren '
                                            'la versión instalada como MSIX.',
                                ),
                              ),
                            );
                          }
                        },
                ),
                if (alerts.valueOrNull case final config?) ...[
                  const Divider(height: 20),
                  Text(
                    'Cuándo avisar',
                    style: AppText.body(13, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ReminderMode>(
                    segments: const [
                      ButtonSegment(
                        value: ReminderMode.beforeDeadline,
                        label: Text('Antes del cierre'),
                      ),
                      ButtonSegment(
                        value: ReminderMode.localTime,
                        label: Text('Hora fija local'),
                      ),
                    ],
                    selected: {config.mode},
                    onSelectionChanged: (selection) => ref
                        .read(alertSettingsProvider.notifier)
                        .updatePreferences(
                          config.copyWith(mode: selection.first),
                        ),
                  ),
                  if (config.mode == ReminderMode.beforeDeadline) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final hours in [24, 12, 3, 1])
                          FilterChip(
                            label: Text(
                              hours >= 24 ? '24 h antes' : '$hours h antes',
                            ),
                            selected: config.leadHours.contains(hours),
                            onSelected: (selected) {
                              final leads = [...config.leadHours];
                              if (selected) {
                                leads.add(hours);
                              } else {
                                leads.remove(hours);
                              }
                              leads.sort((a, b) => b.compareTo(a));
                              ref
                                  .read(alertSettingsProvider.notifier)
                                  .updatePreferences(
                                    config.copyWith(leadHours: leads),
                                  );
                            },
                          ),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text(
                        'Elegir hora · ${config.hour.toString().padLeft(2, '0')}:${config.minute.toString().padLeft(2, '0')}',
                      ),
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(
                            hour: config.hour,
                            minute: config.minute,
                          ),
                        );
                        if (picked != null) {
                          await ref
                              .read(alertSettingsProvider.notifier)
                              .updatePreferences(
                                config.copyWith(
                                  hour: picked.hour,
                                  minute: picked.minute,
                                ),
                              );
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 9),
                  if (live.valueOrNull?.deadline case final deadline?)
                    _ReminderPreview(
                      meeting: live.valueOrNull!.meetingName,
                      occurrences: config.occurrences(deadline),
                    )
                  else
                    const StatusBanner(
                      message: 'Cargando el próximo cierre oficial…',
                    ),
                  if (config.enabled)
                    TextButton.icon(
                      onPressed: () async {
                        try {
                          await ref
                              .read(alertServiceProvider)
                              .showTestNotification();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Aviso de prueba enviado a este dispositivo.',
                                ),
                              ),
                            );
                          }
                        } catch (error) {
                          await ref
                              .read(localDiagnosticsProvider)
                              .recordError('reminders', error);
                        }
                      },
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Enviar aviso de prueba'),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          RefCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHead(
                  kicker: 'Privacidad',
                  title: 'Diagnóstico local',
                ),
                const SizedBox(height: 8),
                Text(
                  'Opcional: cuenta las aperturas y el tiempo en las pestañas y guarda hasta 20 errores recientes. Este diagnóstico queda en el dispositivo. Los permisos de envío a Google se controlan por separado.',
                  style: AppText.body(12, color: AppColors.textSecondary),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Guardar uso y errores en este dispositivo',
                    style: AppText.body(13, weight: FontWeight.w700),
                  ),
                  value: diagnosticsEnabled.valueOrNull ?? false,
                  onChanged: diagnosticsEnabled.isLoading
                      ? null
                      : (value) => ref
                            .read(localDiagnosticsEnabledProvider.notifier)
                            .setEnabled(value),
                ),
                if (diagnosticsEnabled.valueOrNull ?? false) ...[
                  FutureBuilder<Map<String, dynamic>>(
                    key: ValueKey(diagnosticsRevision),
                    future: ref.read(localDiagnosticsProvider).snapshot(),
                    builder: (context, snapshot) {
                      final data = snapshot.data;
                      final counts = Map<String, dynamic>.from(
                        data?['counts'] as Map? ?? {},
                      );
                      final seconds = Map<String, dynamic>.from(
                        data?['seconds'] as Map? ?? {},
                      );
                      final errors = List<dynamic>.from(
                        data?['errors'] as List? ?? [],
                      );
                      final labels = {
                        'settings': 'Ajustes',
                        'summary': 'Resumen',
                        'analysis': 'Análisis',
                        'fantasy': 'Fantasy',
                        'circuit': 'Grandes Premios',
                        'championship': 'Campeonato',
                        'league': 'Liga',
                        'fantasy.ideal': 'Fantasy · Ideal',
                        'fantasy.my_team': 'Fantasy · Mi equipo',
                        'fantasy.market': 'Fantasy · Mercado',
                        'fantasy.plan': 'Fantasy · Plan',
                        'fantasy.live': 'Fantasy · Directo',
                        'fantasy.history': 'Fantasy · Historial',
                      };
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (snapshot.connectionState != ConnectionState.done)
                            const StatusBanner(
                              message: 'Cargando uso guardado…',
                              isLoading: true,
                            )
                          else if (counts.isEmpty)
                            const StatusBanner(
                              message: 'Aún no hay aperturas registradas.',
                            )
                          else
                            for (final entry
                                in (counts.entries.toList()..sort(
                                  (a, b) => (b.value as num).compareTo(
                                    a.value as num,
                                  ),
                                ))) ...[
                              const Divider(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          labels[entry.key] ?? entry.key,
                                          style: AppText.body(
                                            14,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '${_formatLocalDuration((seconds[entry.key] as num?)?.toInt() ?? 0)} en pantalla',
                                          style: AppText.body(
                                            12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${entry.value}',
                                        style: AppText.syne(28),
                                      ),
                                      Text(
                                        'APERTURAS',
                                        style: AppText.mono(11),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          if (errors.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Problemas recientes',
                              style: AppText.body(12, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            for (final error in errors.reversed.take(3))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '${error['source']} · ${error['message']}',
                                  style: AppText.body(
                                    11,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(
                              text: await ref
                                  .read(localDiagnosticsProvider)
                                  .exportText(),
                            ),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Diagnóstico copiado al portapapeles.',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Copiar diagnóstico'),
                      ),
                      TextButton(
                        onPressed: () async {
                          await ref.read(localDiagnosticsProvider).clear();
                          ref
                              .read(localDiagnosticsRevisionProvider.notifier)
                              .state++;
                        },
                        child: const Text('Borrar diagnóstico local'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          const TelemetryPreferencesCard(),
          const SizedBox(height: 14),
          RefCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHead(
                  kicker: 'Modelo',
                  title: 'Pesos de predicción',
                ),
                const SizedBox(height: 8),
                Text(
                  'Los sliders están en la pestaña Análisis. Desde aquí puedes '
                  'volver a los valores calibrados del modelo.',
                  style: AppText.body(12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(userWeightsProvider.notifier).reset(),
                  child: const Text('Restaurar pesos calibrados'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RefCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHead(
                  kicker: 'Tu cuenta',
                  title: 'Cuenta F1 Fantasy',
                ),
                const SizedBox(height: 8),
                Text(
                  'Inicia sesión para importar tu equipo real y consultar tus ligas. '
                  'El análisis público y el editor manual siguen disponibles si el '
                  'servicio oficial no responde.',
                  style: AppText.body(12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const FantasyLoginScreen(),
                      ),
                    );
                  },
                  child: const Text('Gestionar sesión'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RefCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHead(kicker: 'Legal', title: 'Aviso'),
                const SizedBox(height: 8),
                Text(
                  'App no oficial. No afiliada a Formula One Licensing B.V. '
                  'Datos de Jolpica-F1 y OpenF1. Las predicciones son estimaciones '
                  'estadísticas, no garantías. Tus datos no salen del dispositivo.',
                  style: AppText.body(12, color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatLocalDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final minutes = seconds ~/ 60;
    return minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h ${minutes % 60}m';
  }
}

class _ReminderPreview extends StatelessWidget {
  const _ReminderPreview({required this.meeting, required this.occurrences});
  final String meeting;
  final List<DateTime> occurrences;
  @override
  Widget build(BuildContext context) {
    if (occurrences.isEmpty) {
      return const StatusBanner(
        message: 'No hay avisos futuros para programar en este momento.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(meeting, style: AppText.body(14, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        for (final date in occurrences) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface3,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    DateFormat('EEE d MMM', 'es').format(date),
                    style: AppText.body(13),
                  ),
                ),
                Text(DateFormat('HH:mm').format(date), style: AppText.syne(28)),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          'Hora local del dispositivo',
          style: AppText.body(12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
