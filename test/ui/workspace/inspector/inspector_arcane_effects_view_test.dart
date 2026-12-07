import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/domain/active_spell_effects_state.dart';
import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/rules/derived/active_spell_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/combat_rules.dart';
import 'package:dsa_heldenverwaltung/ui/screens/workspace/inspector/widgets/inspector_arcane_effects_block.dart';
import 'package:dsa_heldenverwaltung/ui2/widgets/karto_flaeche.dart';

import '../../../ui2/shell/karto_test_support.dart';

/// Die weite Kachel der Spielansicht zeigt laufende Effekte als Karten,
/// alle anderen Orte behalten die Chips.
void main() {
  final held = testHero();
  final zustand = HeroState(
    currentLep: 30,
    currentAsp: 20,
    currentKap: 15,
    currentAu: 30,
    activeSpellEffects: const ActiveSpellEffectsState(
      activeEffectIds: [activeSpellEffectAttributo],
    ),
  );
  final kampf = computeCombatPreviewStats(held, zustand);
  const chipKey = ValueKey<String>(
    'arcane-effect-chip-$activeSpellEffectAttributo',
  );

  Future<void> zeige(WidgetTester tester, {required bool alsKarten}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 700,
            child: InspectorArcaneEffectsView(
              sheet: held,
              state: zustand,
              combat: kampf,
              alsKarten: alsKarten,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('ohne alsKarten bleibt jeder Effekt ein Chip', (tester) async {
    await zeige(tester, alsKarten: false);

    expect(find.byKey(chipKey), findsOneWidget);
    expect(tester.widget(find.byKey(chipKey)), isA<Chip>());
    expect(find.byKey(const ValueKey('arcane-effect-karten')), findsNothing);
  });

  testWidgets('mit alsKarten steht jeder Effekt als Karte im Raster', (
    tester,
  ) async {
    await zeige(tester, alsKarten: true);

    expect(find.byType(Chip), findsNothing);
    expect(find.byKey(const ValueKey('arcane-effect-karten')), findsOneWidget);
    expect(tester.widget(find.byKey(chipKey)), isA<KartoFlaeche>());
    expect(find.textContaining('Attributo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
