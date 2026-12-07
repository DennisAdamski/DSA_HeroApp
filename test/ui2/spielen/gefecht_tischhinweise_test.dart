import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/rules/derived/gefecht_tischhinweise_rules.dart';
import 'package:dsa_heldenverwaltung/ui2/gefecht/gefecht_tischhinweise.dart';

void main() {
  Future<void> zeige(WidgetTester tester, Widget kind) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: kind)),
    ),
  );

  testWidgets('Epische Kampfbox zeigt Kürzel und Text, leer nichts', (
    tester,
  ) async {
    await zeige(
      tester,
      const GefechtEpischeKampfbox(
        hinweise: [
          GefechtTischhinweis(
            quelle: GefechtHinweisQuelle.episch,
            titel: 'IN',
            text: 'Finten gegen den Helden um 2 erschwert',
          ),
        ],
      ),
    );
    expect(find.text('Epischer Kampf'), findsOneWidget);
    expect(
      find.textContaining('Finten gegen den Helden', findRichText: true),
      findsOneWidget,
    );

    await zeige(tester, const GefechtEpischeKampfbox(hinweise: []));
    expect(
      find.byKey(const ValueKey('gefecht-epische-kampfbox')),
      findsNothing,
    );
  });

  testWidgets('Tischhinweise gruppieren nach Quelle', (tester) async {
    await zeige(
      tester,
      const GefechtTischhinweiskarte(
        hinweise: [
          GefechtTischhinweis(
            quelle: GefechtHinweisQuelle.artefakt,
            titel: 'Flammenschwert',
            text: 'Brennt bei Treffer.',
          ),
          GefechtTischhinweis(
            quelle: GefechtHinweisQuelle.elixier,
            titel: 'Mutelixier',
            text: 'Kleptomanie 7',
          ),
        ],
      ),
    );
    expect(find.text('Am Spieltisch beachten'), findsOneWidget);
    expect(find.text('Artefakte & Geweihtes'), findsOneWidget);
    expect(find.text('Elixiere'), findsOneWidget);
    expect(find.text('Zauber'), findsNothing);
    expect(
      find.textContaining('Brennt bei Treffer.', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('Tischhinweise klappen ein und zeigen dann die Anzahl', (
    tester,
  ) async {
    await zeige(
      tester,
      const GefechtTischhinweiskarte(
        hinweise: [
          GefechtTischhinweis(
            quelle: GefechtHinweisQuelle.merkmal,
            titel: 'Totenangst 7',
            text: 'Angst',
          ),
        ],
      ),
    );
    await tester.tap(
      find.byKey(
        const ValueKey('karto-kachel-gefecht-tischhinweise-einklappen'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 Wirkung ohne Rechnung'), findsOneWidget);
    expect(find.text('Vor- und Nachteile'), findsNothing);
  });

  testWidgets('nur Kampfstil: Box heißt „Kampfstil“', (tester) async {
    await zeige(
      tester,
      const GefechtEpischeKampfbox(
        hinweise: [
          GefechtTischhinweis(
            quelle: GefechtHinweisQuelle.kampfstil,
            titel: 'Klingentänzer',
            text: 'aktiv',
          ),
        ],
      ),
    );
    expect(find.text('Kampfstil'), findsOneWidget);
    expect(find.text('Epischer Kampf'), findsNothing);
  });

  testWidgets('Tippen auf einen Hinweis öffnet die gespeicherten Angaben', (
    tester,
  ) async {
    await zeige(
      tester,
      const GefechtTischhinweiskarte(
        hinweise: [
          GefechtTischhinweis(
            quelle: GefechtHinweisQuelle.artefakt,
            titel: 'Flammenschwert',
            text: 'Brennt bei Treffer.',
            angaben: [(label: 'Auslöser', wert: 'Zünd-Wort')],
          ),
        ],
      ),
    );
    await tester.tap(
      find.byKey(const ValueKey('gefecht-hinweis-artefakt-Flammenschwert')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Auslöser'), findsOneWidget);
    expect(find.text('Zünd-Wort'), findsOneWidget);
    await tester.tap(find.text('Schließen'));
    await tester.pumpAndSettle();
    expect(find.text('Zünd-Wort'), findsNothing);
  });
}
