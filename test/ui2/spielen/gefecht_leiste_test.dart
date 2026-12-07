import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dsa_heldenverwaltung/domain/combat_config.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht_gegner.dart';
import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/state/catalog_providers.dart';
import 'package:dsa_heldenverwaltung/state/gefecht_begegnung_provider.dart';
import 'package:dsa_heldenverwaltung/state/gefecht_provider.dart';
import 'package:dsa_heldenverwaltung/state/hero_computed_snapshot.dart';
import 'package:dsa_heldenverwaltung/state/hero_providers.dart';
import 'package:dsa_heldenverwaltung/ui2/gefecht/gefecht_ansicht.dart';

import '../shell/karto_test_support.dart';
import 'gefecht_test_support.dart';

// Rundenwechsel in der Kampfwerteleiste, Haltung bei den Vitalwerten,
// Ansage und Zielwahl im Angriff.

Future<ProviderContainer> _ansicht(WidgetTester tester, Size groesse) async {
  tester.view.physicalSize = groesse;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final snapshot = buildHeroComputedSnapshot(
    hero: testHero().copyWith(
      combatConfig: const CombatConfig(
        weapons: [MainWeaponSlot(id: 'a', name: 'Schwert', distanceClass: 'N')],
      ),
    ),
    state: const HeroState(
      currentLep: 30,
      currentAsp: 0,
      currentKap: 0,
      currentAu: 30,
    ),
    catalog: testCatalog,
    epicAdvantagesActive: false,
  );
  final c = ProviderContainer(
    overrides: [
      heroComputedProvider('rondra').overrideWith((ref) => AsyncData(snapshot)),
      rulesCatalogProvider.overrideWith((ref) async => testCatalog),
    ],
  );
  addTearDown(c.dispose);
  c.read(gefechtProvider('rondra').notifier).beginnen(6, dk: 'N');
  c
      .read(gefechtBegegnungProvider.notifier)
      .speichern(
        const Gefechtsgegner(id: 'g', name: 'Ork', lep: 20, rs: 3, ini: 9),
      );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        home: GefechtAnsicht(heroId: 'rondra', bestand: GefechtsTestBestand()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  for (final groesse in [const Size(1200, 1000), const Size(320, 568)]) {
    testWidgets('Leiste, Haltung, Ansage und Ziel bei ${groesse.width}', (
      tester,
    ) async {
      final c = await _ansicht(tester, groesse);
      Gefechtszustand s() => c.read(gefechtProvider('rondra'))!;

      // Nächste Runde sitzt fest in der Kampfwerteleiste.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('gefecht-kampfwerte')),
          matching: find.byKey(const ValueKey('gefecht-naechste-runde')),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('gefecht-naechste-runde')));
      await tester.pumpAndSettle();
      expect(s().runde, 2);

      // Haltung im Kopf der Vitalwerte.
      await tester.ensureVisible(find.textContaining('Haltung: Stehend'));
      await tester.tap(find.textContaining('Haltung: Stehend'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kniend').last);
      await tester.pumpAndSettle();
      expect(s().haltung, Gefechtshaltung.kniend);

      // Ansage im Kopf des Angriffs.
      await tester.ensureVisible(find.byKey(const ValueKey('gefecht-ansage')));
      expect(find.text('2 AT'), findsOneWidget);

      // Zielwahl im Angriff.
      final ziel = find.byKey(const ValueKey('gefecht-ziel-null-1'));
      await tester.ensureVisible(ziel);
      await tester.tap(ziel);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ork').last);
      await tester.pumpAndSettle();
      expect(s().kontext.gegnerId, 'g');
      expect(tester.takeException(), isNull);
    });
  }
}
