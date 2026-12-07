import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_aktionskatalog_rules.dart';
import 'package:dsa_heldenverwaltung/ui2/gefecht/gefecht_aktionsknopf.dart';

void main() {
  testWidgets('Regeltext steht direkt unter dem Aktionsnamen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GefechtAktionsknopf(
            titel: 'Finte',
            regeltext: 'Erschwert die gegnerische Parade.',
            pruefung: null,
            onPressed: () {},
          ),
        ),
      ),
    );
    final name = tester.getBottomLeft(find.text('Finte')).dy;
    final regel = tester
        .getTopLeft(find.text('Erschwert die gegnerische Parade.'))
        .dy;
    expect(regel, greaterThanOrEqualTo(name));
  });

  test('Jede Kampfaktion hat einen Regeltext', () {
    for (final a in Gefechtsaktion.values) {
      expect(gefechtsKampfaktionRegel(a), isNotEmpty);
    }
    expect(
      gefechtsKampfaktionRegel(Gefechtsaktion.angriff, distanzwechsel: true),
      contains('Distanzklasse'),
    );
  });
}
