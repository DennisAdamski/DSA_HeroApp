import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dsa_heldenverwaltung/data/account_deletion_gateway.dart';
import 'package:dsa_heldenverwaltung/data/konto_profil_bereinigung.dart';
import 'package:dsa_heldenverwaltung/state/account_deletion_controller.dart';
import 'package:dsa_heldenverwaltung/state/auth_providers.dart';
import 'package:dsa_heldenverwaltung/state/settings_providers.dart';

const _defaultAccountDeletionEndpoint =
    'https://europe-west10-heldensync-ccf0b.cloudfunctions.net/'
    'accountDeletionApi';

/// Build-konfigurierbare URL der Kontolösch-Function.
final accountDeletionEndpointProvider = Provider<Uri>((ref) {
  const configured = String.fromEnvironment(
    'ACCOUNT_DELETION_API_URL',
    defaultValue: _defaultAccountDeletionEndpoint,
  );
  return Uri.parse(configured);
});

/// HTTP-Grenze zur serverseitigen, idempotenten Kontolöschung.
final accountDeletionGatewayProvider = Provider<AccountDeletionGateway>((ref) {
  return HttpAccountDeletionGateway(
    endpoint: ref.watch(accountDeletionEndpointProvider),
    idTokenProvider: () async {
      final user = firebase_auth.FirebaseAuth.instance.currentUser;
      return user?.getIdToken(true);
    },
    appCheckTokenProvider: () async {
      try {
        return await FirebaseAppCheck.instance.getToken();
      } on Object {
        // Windows hat aktuell keinen produktiven App-Check-Provider.
        return null;
      }
    },
  );
});

/// Gerätebezogene Bereinigung nach der Kontolöschung.
///
/// Entfernt die lokalen Geheimnisse und merkt das Konto vor: Das Profil räumt
/// der Start beim anschließenden Abmelden (`KontoProfilBereinigung`).
final accountLocalDataDeletionProvider =
    Provider<Future<void> Function(String uid)>((ref) {
      final settings = ref.watch(settingsRepositoryProvider);
      return (uid) async {
        BestaetigteAbmeldung.merke(uid);
        // Erst trennen, sonst schriebe `save` zurück in die Cloud.
        await settings.detachUser();
        final current = settings.load();
        await settings.save(
          current.copyWith(
            avatarApiConfig: current.avatarApiConfig.copyWith(apiKey: ''),
            catalogContentPassword: null,
          ),
        );
      };
    });

/// Orchestrator für die sensible Kontoaktion in der Einstellungsoberfläche.
final accountDeletionControllerProvider = Provider<AccountDeletionController?>((
  ref,
) {
  final authService = ref.watch(authServiceProvider);
  if (authService == null) {
    return null;
  }
  return AccountDeletionController(
    reauthenticate: authService.reauthenticateWithPassword,
    gateway: ref.watch(accountDeletionGatewayProvider),
    currentUid: () => authService.currentUser?.uid,
    deleteLocalData: ref.watch(accountLocalDataDeletionProvider),
    signOut: authService.signOut,
  );
});
