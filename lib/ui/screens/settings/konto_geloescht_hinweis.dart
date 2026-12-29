import 'package:flutter/material.dart';

import 'package:dsa_heldenverwaltung/state/account_deletion_controller.dart';

/// Bestätigt eine abgeschlossene Kontolöschung über der Startseite.
///
/// Das Abmelden nach der Löschung baut `AppStartupGate` samt Navigator neu auf
/// und reißt den Löschdialog mit. Der Hinweis liest das Ergebnis deshalb aus
/// [abgeschlosseneKontoloeschung] und vergisst es erst, wenn der Nutzer ihn
/// schließt.
class KontoGeloeschtHinweis extends StatefulWidget {
  /// Erstellt den Hinweis um die Startseite [child].
  const KontoGeloeschtHinweis({super.key, required this.child});

  /// Startseite der App.
  final Widget child;

  @override
  State<KontoGeloeschtHinweis> createState() => _KontoGeloeschtHinweisState();
}

class _KontoGeloeschtHinweisState extends State<KontoGeloeschtHinweis> {
  @override
  void initState() {
    super.initState();
    abgeschlosseneKontoloeschung.addListener(_plane);
    _plane();
  }

  @override
  void dispose() {
    abgeschlosseneKontoloeschung.removeListener(_plane);
    super.dispose();
  }

  void _plane() {
    if (abgeschlosseneKontoloeschung.value == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _zeige());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _zeige() async {
    final ergebnis = abgeschlosseneKontoloeschung.value;
    if (!mounted || ergebnis == null) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konto gelöscht'),
        content: Text(kontoGeloeschtText(ergebnis)),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Verstanden'),
          ),
        ],
      ),
    );
    abgeschlosseneKontoloeschung.value = null;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Text der Bestätigung für das [ergebnis] der Nacharbeiten.
String kontoGeloeschtText(AccountDeletionResult ergebnis) => <String>[
  'Dein Konto und die zugehörigen Cloud-Daten wurden gelöscht.',
  if (ergebnis.localCleanupError != null)
    'Die lokalen Daten auf diesem Gerät konnten nicht vollständig entfernt '
        'werden.',
  if (ergebnis.signOutError != null) 'Bitte starte die App neu.',
].join('\n\n');
