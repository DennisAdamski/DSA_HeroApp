import 'package:flutter/foundation.dart';

import 'package:dsa_heldenverwaltung/data/account_deletion_gateway.dart';

/// Abgeschlossene, vom Nutzer noch nicht bestätigte Kontolöschung.
///
/// Bewusst kein Provider: Das Abmelden ersetzt den `ProviderScope` der App.
final ValueNotifier<AccountDeletionResult?> abgeschlosseneKontoloeschung =
    ValueNotifier<AccountDeletionResult?>(null);

/// Ergebnis der Nacharbeiten, nachdem das Cloud-Konto bereits gelöscht wurde.
class AccountDeletionResult {
  /// Erstellt das Ergebnis der lokalen Bereinigung und Abmeldung.
  const AccountDeletionResult({
    required this.localDataDeleted,
    this.localCleanupError,
    this.signOutError,
  });

  /// Ob die ausdrücklich gewählte lokale Datenbereinigung erfolgreich war.
  final bool localDataDeleted;

  /// Lokaler Restfehler; die Cloud-Löschung bleibt trotzdem abgeschlossen.
  final Object? localCleanupError;

  /// Abmeldefehler nach bereits abgeschlossenem Löschen des Auth-Kontos.
  final Object? signOutError;
}

/// Orchestriert Reauthentifizierung, Cloud-Löschung und lokale Nacharbeiten.
class AccountDeletionController {
  /// Erstellt den Controller mit expliziten, testbaren Abhängigkeiten.
  const AccountDeletionController({
    required this.reauthenticate,
    required this.gateway,
    required this.currentUid,
    required this.signOut,
    this.deleteLocalData,
  });

  /// Bestätigt das aktuelle Konto unmittelbar vor der Löschung erneut.
  final Future<void> Function(String password) reauthenticate;

  /// Führt die idempotente serverseitige Daten- und Kontolöschung aus.
  final AccountDeletionGateway gateway;

  /// Liefert die UID für eine optionale gerätebezogene Bereinigung.
  final String? Function() currentUid;

  /// Entfernt optional ausschließlich Daten dieses Kontos vom Gerät.
  final Future<void> Function(String uid)? deleteLocalData;

  /// Beendet nach erfolgreicher Cloud-Löschung die lokale Auth-Sitzung.
  final Future<void> Function() signOut;

  /// Löscht das Konto nach Reauthentifizierung in sicherer Reihenfolge.
  Future<AccountDeletionResult> deleteAccount({
    required String password,
    required bool deleteLocalData,
  }) async {
    if (password.isEmpty) {
      throw const AccountDeletionException('PASSWORD_REQUIRED');
    }

    final uid = currentUid();
    await reauthenticate(password);
    await gateway.deleteAccount();

    Object? localCleanupError;
    var localDataDeleted = false;
    if (deleteLocalData && uid != null && this.deleteLocalData != null) {
      try {
        await this.deleteLocalData!(uid);
        localDataDeleted = true;
      } on Object catch (error) {
        localCleanupError = error;
      }
    }

    Object? signOutError;
    try {
      await signOut();
    } on Object catch (error) {
      signOutError = error;
    }

    return AccountDeletionResult(
      localDataDeleted: localDataDeleted,
      localCleanupError: localCleanupError,
      signOutError: signOutError,
    );
  }
}
