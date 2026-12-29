import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/domain/begleiter_zustand.dart';
import 'package:dsa_heldenverwaltung/domain/hero_companion.dart';
import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/domain/probe_engine.dart';
import 'package:dsa_heldenverwaltung/state/catalog_providers.dart';
import 'package:dsa_heldenverwaltung/state/hero_providers.dart';
import 'package:dsa_heldenverwaltung/ui/bridges/karto_bestands_adapter_impl.dart';
import 'package:dsa_heldenverwaltung/ui/screens/shared/zustand_aendern.dart';
import 'package:dsa_heldenverwaltung/ui/screens/workspace/schaden/schaden_ruecknahme.dart';

import '../../test_support/fake_repository.dart';
import '../../ui2/shell/karto_test_support.dart';

class _KaputtesRepository extends FakeRepository {
  _KaputtesRepository({required super.heroes, required super.states});

  @override
  Future<void> saveHeroState(String heroId, HeroState state) async =>
      throw StateError('Platte voll');
}

/// Der Schadensdialog des Begleiters bucht LeP, Wunde und Protokoll in einem
/// Schritt; ein Speicherfehler lässt ihn offen (Vertraute V3b).
void main() {
  const rosse = HeroCompanion(
    id: 'rosse',
    name: 'Rosse',
    typ: BegleiterTyp.reittier,
    ko: 19,
    maxLep: 60,
  );
  final held = testHero('hexe', 'Hexe').copyWith(companions: [rosse]);
  const zustand = HeroState(
    currentLep: 30,
    currentAsp: 0,
    currentKap: 0,
    currentAu: 30,
  );

  Finder schluessel(String s) => find.byKey(ValueKey('begleiter-schaden-$s'));

  Future<void> oeffne(
    WidgetTester tester,
    FakeRepository repo, {
    double skalierung = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [heroRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(skalierung)),
            child: child!,
          ),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                ref.watch(heroByIdProvider('hexe'));
                return TextButton(
                  onPressed: () =>
                      const KartoBestandsAdapterImpl().begleiterSchaden(
                        context: context,
                        ref: ref,
                        heroId: 'hexe',
                        begleiterId: 'rosse',
                      ),
                  child: const Text('los'),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('los'));
    await tester.pumpAndSettle();
  }

  testWidgets('bucht LeP, Wunde und Protokoll am Begleiter', (tester) async {
    final repo = FakeRepository(heroes: [held], states: {'hexe': zustand});
    await oeffne(tester, repo);
    await tester.enterText(schluessel('tp'), '25');
    await tester.enterText(schluessel('rs'), '2');
    await tester.pumpAndSettle();
    expect(find.text('Neue Wunden: 1'), findsOneWidget);
    expect(find.text('23 SP · LeP 60 → 37'), findsOneWidget);
    await tester.tap(schluessel('uebernehmen'));
    await tester.pumpAndSettle();

    expect(schluessel('dialog'), findsNothing);
    final neu = (await repo.loadHeroState('hexe'))!;
    expect(
      neu.begleiterZustaende['rosse'],
      const BegleiterZustand(currentLep: 37, wunden: 1),
    );
    expect(neu.currentLep, 30);
    expect(neu.buchungen.single.id, neu.diceLog.single.buchungId);
    expect(neu.diceLog.single.title, 'Schaden erhalten: Rosse');
    expect(neu.diceLog.single.total, 23);

    unawaited(
      showSchadenRuecknahmeDialog(
        context: tester.element(find.text('los')),
        heroId: 'hexe',
        buchungId: neu.buchungen.single.id,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('LeP: 37 → 60'), findsOneWidget);
    expect(find.text('Wunden: 1 → 0'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('schaden-ruecknahme-bestaetigen')),
    );
    await tester.pumpAndSettle();
    final zurueck = (await repo.loadHeroState('hexe'))!;
    expect(zurueck.begleiterZustaende, isEmpty, reason: 'wieder voll');
    expect(zurueck.currentLep, 30);
    expect(zurueck.diceLog, hasLength(2));
  });

  testWidgets('die AT des Begleiters lässt den Abzug änderbar', (tester) async {
    final repo = FakeRepository(heroes: [held], states: {'hexe': zustand});
    late WidgetRef leser;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          heroRepositoryProvider.overrideWithValue(repo),
          rulesCatalogProvider.overrideWith((ref) async => testCatalog),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              leser = ref;
              return const Scaffold(body: Text('los'));
            },
          ),
        ),
      ),
    );
    unawaited(
      const KartoBestandsAdapterImpl().begleiterProbe(
        context: tester.element(find.text('los')),
        ref: leser,
        heroId: 'hexe',
        request: const ResolvedProbeRequest(
          type: ProbeType.combatAttack,
          title: 'AT Rosse: Tritt',
          subtitle: '',
          ruleHint: '',
          diceSpec: DiceSpec(count: 1, sides: 20),
          targets: [ProbeTargetValue(label: 'AT', value: 11)],
          initialSituationalModifier: -2,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Im Gefecht festgelegt.'), findsNothing);
    expect(find.text('-2'), findsOneWidget);
  });

  testWidgets('die vorgeschlagene Wunde lässt sich abwählen', (tester) async {
    final repo = FakeRepository(heroes: [held], states: {'hexe': zustand});
    await oeffne(tester, repo);
    await tester.enterText(schluessel('tp'), '25');
    await tester.pumpAndSettle();
    await tester.tap(schluessel('wunden-minus'));
    await tester.pumpAndSettle();
    await tester.tap(schluessel('uebernehmen'));
    await tester.pumpAndSettle();
    expect(
      (await repo.loadHeroState('hexe'))!.begleiterZustaende['rosse']!.wunden,
      isNull,
    );
  });

  testWidgets('ein Speicherfehler lässt den Dialog mit Meldung offen', (
    tester,
  ) async {
    final repo = _KaputtesRepository(heroes: [held], states: {'hexe': zustand});
    await oeffne(tester, repo);
    await tester.enterText(schluessel('tp'), '5');
    await tester.pumpAndSettle();
    await tester.tap(schluessel('uebernehmen'));
    await tester.pumpAndSettle();
    expect(schluessel('dialog'), findsOneWidget);
    expect(find.byKey(kZustandFehlerSchluessel), findsOneWidget);
  });

  testWidgets('schmal mit Textfaktor 2 ohne Überlauf', (tester) async {
    final repo = FakeRepository(heroes: [held], states: {'hexe': zustand});
    await oeffne(tester, repo, skalierung: 2);
    expect(tester.takeException(), isNull);
  });
}
