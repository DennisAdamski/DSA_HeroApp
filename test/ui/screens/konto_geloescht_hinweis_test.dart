import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/state/account_deletion_controller.dart';
import 'package:dsa_heldenverwaltung/ui/screens/settings/konto_geloescht_hinweis.dart';

void main() {
  tearDown(() => abgeschlosseneKontoloeschung.value = null);

  Widget app(String scope) => MaterialApp(
    key: ValueKey<String>(scope),
    home: const KontoGeloeschtHinweis(child: Scaffold(body: Text('Start'))),
  );

  testWidgets('Hinweis übersteht den Neuaufbau und erscheint nur einmal', (
    tester,
  ) async {
    await tester.pumpWidget(app('konto'));
    expect(find.text('Konto gelöscht'), findsNothing);

    abgeschlosseneKontoloeschung.value = const AccountDeletionResult(
      localDataDeleted: false,
    );
    await tester.pumpAndSettle();
    expect(find.text('Konto gelöscht'), findsOneWidget);

    // Das Abmelden ersetzt Scope und Navigator, bevor jemand bestätigt.
    await tester.pumpWidget(app('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Konto gelöscht'), findsOneWidget);

    await tester.tap(find.text('Verstanden'));
    await tester.pumpAndSettle();
    expect(find.text('Konto gelöscht'), findsNothing);

    await tester.pumpWidget(app('naechster'));
    await tester.pumpAndSettle();
    expect(find.text('Konto gelöscht'), findsNothing);
  });

  test('nennt Restfehler der Nacharbeiten', () {
    final text = kontoGeloeschtText(
      const AccountDeletionResult(
        localDataDeleted: false,
        localCleanupError: 'voll',
        signOutError: 'offline',
      ),
    );
    expect(text, contains('konnten nicht vollständig entfernt'));
    expect(text, contains('starte die App neu'));
  });
}
