import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/app_providers.dart';
import '../../../core/theme.dart';
import '../../../core/home_insights_provider.dart';
import '../../../core/league_team_details_provider.dart';
import '../../../core/league_current_board_provider.dart';
import '../../../data/sources/fantasy_auth_service.dart';
import '../../widgets/ref_widgets.dart';
import '../my_team/manual_team_entry_screen.dart';
import 'fantasy_login_webview_screen.dart';

class FantasyLoginScreen extends ConsumerStatefulWidget {
  const FantasyLoginScreen({super.key, this.leagueId});

  final String? leagueId;

  @override
  ConsumerState<FantasyLoginScreen> createState() => _FantasyLoginScreenState();
}

class _FantasyLoginScreenState extends ConsumerState<FantasyLoginScreen> {
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  bool _loading = false;
  bool _showDirectForm = false;
  String? _error;

  @override
  void dispose() {
    _userController.dispose();
    _passController.dispose();
    super.dispose();
  }

  Future<void> _openBrowser() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FantasyLoginWebViewScreen(leagueId: widget.leagueId),
      ),
    );
    if (result == true && mounted) {
      ref.invalidate(leagueWeekendAssetsProvider);
      ref.invalidate(leagueCurrentBoardProvider);
      ref.invalidate(homeInsightsProvider);
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _submitDirect() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(fantasyAuthServiceProvider)
          .loginWithPassword(
            username: _userController.text.trim(),
            password: _passController.text,
          );
      if (mounted) {
        ref.invalidate(homeInsightsProvider);
        await _openBrowser();
      }
    } on FantasyAuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Cuenta F1 Fantasy')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHead(
                  kicker: 'Cuenta oficial',
                  title: 'Conectar F1 Fantasy',
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Con el acceso con navegador, inicia sesión en la web oficial. '
                  'La app guarda una copia local de los datos de tu equipo y tus '
                  'ligas para mostrarlos aquí. La contraseña se introduce en la '
                  'web oficial dentro del navegador integrado.',
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _openBrowser,
                    icon: const Icon(Icons.open_in_browser_rounded),
                    label: const Text('ABRIR WEB OFICIAL'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ManualTeamEntryScreen(),
                      ),
                    ),
                    child: const Text('Introducir equipo manualmente'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton(
            onPressed: () => setState(() => _showDirectForm = !_showDirectForm),
            child: Text(
              _showDirectForm
                  ? 'Ocultar acceso directo experimental'
                  : 'Mostrar acceso directo experimental',
            ),
          ),
          if (_showDirectForm) ...[
            RefCard(
              child: Column(
                children: [
                  const Text(
                    'Este acceso experimental envía tu usuario y contraseña '
                    'desde la app a Formula1.com para iniciar sesión. Puedes '
                    'usar el acceso con navegador si prefieres introducirlos '
                    'en la web oficial.',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _userController,
                    decoration: const InputDecoration(
                      labelText: 'Correo o usuario',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _passController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Contraseña'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _submitDirect,
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('PROBAR ACCESO DIRECTO'),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              StatusBanner(message: _error!, isError: true),
            ],
          ],
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _loading ? null : _confirmDisconnect,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('BORRAR DATOS DE F1 GUARDADOS'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDisconnect() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Borrar datos de F1 guardados'),
        content: const Text(
          'Se borrarán de este dispositivo la sesión de F1 guardada y la copia '
          'local de tu equipo y tus ligas. Esto no elimina tu cuenta oficial '
          'de Formula1.com ni tu equipo introducido manualmente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('CANCELAR'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('BORRAR DATOS'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    var browserCleared = true;
    try {
      await FantasyLoginWebViewScreen.clearBrowserSession();
    } catch (_) {
      browserCleared = false;
      // Still clear the app's locally saved F1 credentials and snapshot.
    }
    try {
      await ref.read(fantasyAuthServiceProvider).logout();
      if (!mounted) return;
      ref.invalidate(homeInsightsProvider);
      ref.invalidate(leagueCurrentBoardProvider);
      ref.invalidate(leagueWeekendAssetsProvider);
      ref.invalidate(myTeamProvider);
      ref.invalidate(liveFantasyProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            browserCleared
                ? 'Sesión y captura de F1 borradas. Tus equipos manuales y preferencias se conservan.'
                : 'Sesión y captura de F1 borradas. No se pudo limpiar el navegador integrado; borra los datos de la app desde Android para eliminarlo todo.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudieron borrar los datos de F1 guardados.'),
          ),
        );
      }
    }
  }
}
