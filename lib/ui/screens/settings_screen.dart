import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

import 'package:dsa_heldenverwaltung/catalog/house_rule_pack.dart';
import 'package:dsa_heldenverwaltung/data/auth_service.dart';
import 'package:dsa_heldenverwaltung/data/karte/karten_kachel_manifest.dart';
import 'package:dsa_heldenverwaltung/data/account_deletion_gateway.dart';
import 'package:dsa_heldenverwaltung/data/storage_directory_tools.dart';
import 'package:dsa_heldenverwaltung/domain/app_build_info.dart';
import 'package:dsa_heldenverwaltung/domain/avatar_config.dart';
import 'package:dsa_heldenverwaltung/domain/sync_errors.dart';
import 'package:dsa_heldenverwaltung/domain/sync_models.dart';
import 'package:dsa_heldenverwaltung/rules/derived/sync_anzeige_rules.dart';
import 'package:dsa_heldenverwaltung/state/async_value_compat.dart';
import 'package:dsa_heldenverwaltung/state/avatar_providers.dart';
import 'package:dsa_heldenverwaltung/state/account_deletion_controller.dart';
import 'package:dsa_heldenverwaltung/state/account_deletion_providers.dart';
import 'package:dsa_heldenverwaltung/state/auth_providers.dart';
import 'package:dsa_heldenverwaltung/state/catalog_providers.dart';
import 'package:dsa_heldenverwaltung/state/firebase_providers.dart';
import 'package:dsa_heldenverwaltung/state/settings_providers.dart';
import 'package:dsa_heldenverwaltung/state/sync_providers.dart';
import 'package:dsa_heldenverwaltung/ui/config/adaptive_dialog.dart';
import 'package:dsa_heldenverwaltung/ui/config/app_layout.dart';
import 'package:dsa_heldenverwaltung/ui/screens/auth/abmelden_dialog.dart';
import 'package:dsa_heldenverwaltung/ui/screens/auth/open_sign_in.dart';
import 'package:dsa_heldenverwaltung/ui/screens/catalog_management_screen.dart';
import 'package:dsa_heldenverwaltung/ui/screens/catalog_unlock_dialog.dart';
import 'package:dsa_heldenverwaltung/ui/screens/house_rule_pack_management_screen.dart';
import 'package:dsa_heldenverwaltung/ui/screens/legal/legal_pages.dart';
import 'package:dsa_heldenverwaltung/ui/widgets/sync_konflikt_karte.dart';
import 'package:dsa_heldenverwaltung/ui/widgets/karto_variante.dart';
import 'package:dsa_heldenverwaltung/ui_shared/feedback/feedback_page.dart';
import 'package:dsa_heldenverwaltung/ui_shared/freesound_anmeldung.dart';
import 'package:dsa_heldenverwaltung/domain/feedback/feedback_submission.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_typography.dart';
import 'package:dsa_heldenverwaltung/ui2/widgets/karto_papier.dart';

part 'settings/settings_navigation.dart';
part 'settings/settings_pages.dart';
part 'settings/account_deletion_dialog.dart';

/// Einstellungs-Screen für globale, heldenunabhängige Optionen.
class SettingsScreen extends ConsumerStatefulWidget {
  /// Erstellt die adaptive Einstellungsnavigation.
  const SettingsScreen({super.key, this.beforeSurfaceChange});

  /// Prüft offene Workspace-Entwürfe vor dem tatsächlichen Oberflächenwechsel.
  /// Ohne einbettenden Workspace ist keine zusätzliche Prüfung nötig.
  final Future<bool> Function()? beforeSurfaceChange;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  _SettingsDestination _selectedDestination = _SettingsDestination.appearance;

  @override
  Widget build(BuildContext context) {
    final layout = appLayoutOf(context);
    final showSplitView = layout.hasPersistentDetailPane;
    final currentUser = ref.watch(authUserProvider).valueOrNull;
    final showLogout = currentUser != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Einstellungen'),
        actions: [
          if (showLogout)
            IconButton(
              tooltip: 'Abmelden (${currentUser.email ?? 'Konto'})',
              icon: const Icon(Icons.logout),
              onPressed: _confirmAndSignOut,
            ),
        ],
      ),
      body: _mitPapier(
        context,
        showSplitView
            ? _SettingsSplitView(
                beforeSurfaceChange: widget.beforeSurfaceChange,
                selectedDestination: _selectedDestination,
                onSelectDestination: _selectDestination,
                onToggleDebugMode: _toggleDebugMode,
              )
            : _SettingsMenuOverview(
                onSelectDestination: _openDestination,
                onToggleDebugMode: _toggleDebugMode,
              ),
      ),
    );
  }

  Future<void> _confirmAndSignOut() async {
    final authService = ref.read(authServiceProvider);
    if (authService == null) return;
    await bestaetigeUndMeldeAb(
      context: context,
      authService: authService,
      syncController: ref.read(syncControllerProvider),
    );
  }

  void _selectDestination(_SettingsDestination destination) {
    if (destination.isDirectToggle) {
      return;
    }
    setState(() => _selectedDestination = destination);
  }

  void _openDestination(_SettingsDestination destination) {
    if (destination.isDirectToggle) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        // Nimmt das Theme des Aufrufers mit; eine Route saehe sonst nur das
        // Wurzeltheme und verloere etwa die Kartograph-Bruecke.
        builder: (_) => InheritedTheme.captureAll(
          context,
          _SettingsDetailScreen(
            destination: destination,
            beforeSurfaceChange: widget.beforeSurfaceChange,
          ),
        ),
      ),
    );
  }

  Future<void> _toggleDebugMode() async {
    await ref.read(settingsActionsProvider).toggleDebugModus();
  }
}

// Unter Kartograph liegen die Einstellungen auf demselben Papier wie die
// Arbeitsbereiche; klassisch bleibt der Grund, wie er war.
Widget _mitPapier(BuildContext context, Widget kind) {
  if (kartoVariante(context) == null) return kind;
  return KartoPapier(child: kind);
}
