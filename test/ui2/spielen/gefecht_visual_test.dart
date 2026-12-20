import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/domain/combat_config.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht_gegner.dart';
import 'package:dsa_heldenverwaltung/domain/hero_talent_entry.dart';
import 'package:dsa_heldenverwaltung/catalog/rules_catalog.dart';
import 'package:dsa_heldenverwaltung/state/catalog_providers.dart';
import 'package:dsa_heldenverwaltung/state/gefecht_begegnung_provider.dart';
import 'package:dsa_heldenverwaltung/state/gefecht_initiative_provider.dart';
import 'package:dsa_heldenverwaltung/state/gefecht_provider.dart';
import 'package:dsa_heldenverwaltung/state/hero_computed_snapshot.dart';
import 'package:dsa_heldenverwaltung/state/hero_providers.dart';
import 'package:dsa_heldenverwaltung/ui2/gefecht/gefecht_ansicht.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_theme.dart';

import '../shell/karto_test_support.dart';
import '../theme/karto_test_fonts.dart';
import 'gefecht_test_support.dart';

void main() {
  setUpAll(() async {
    await ladeKartoSchriften();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  for (final breite in [390.0, 820.0, 1200.0, 1440.0]) {
    for (final helligkeit in Brightness.values) {
      testWidgets('Gefecht mit INI 40+ und Popups: $breite $helligkeit', (
        tester,
      ) async {
        tester.view.physicalSize = Size(breite, breite == 390 ? 844 : 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final katalog = RulesCatalog(
          version: 'test',
          source: 'test',
          talents: [],
          spells: [],
          weapons: [],
          maneuvers: [
            for (final name in ['Finte', 'Wuchtschlag', 'Hammerschlag'])
              ManeuverDef.fromJson({
                'id': 'man_${name.toLowerCase()}',
                'name': name,
                'muss_separat_erlernt_werden': name == 'Hammerschlag',
              }),
          ],
        );
        final snapshot = buildHeroComputedSnapshot(
          hero: testHero().copyWith(
            talents: {
              'tal_schwerter': const HeroTalentEntry(
                talentValue: 12,
                atValue: 7,
                paValue: 5,
              ),
            },
            combatConfig: const CombatConfig(
              weapons: [
                MainWeaponSlot(
                  id: 'w1',
                  name: 'Langschwert',
                  talentId: 'tal_schwerter',
                  distanceClass: 'NS',
                  tpFlat: 4,
                  kkBase: 12,
                  kkThreshold: 4,
                ),
                MainWeaponSlot(id: 'w2', name: 'Dolch', distanceClass: 'H'),
              ],
              armor: ArmorConfig(
                pieces: [
                  ArmorPiece(
                    id: 'a1',
                    name: 'Kettenhemd',
                    isActive: true,
                    be: 2,
                    rs: 4,
                  ),
                ],
              ),
              manualMods: CombatManualMods(iniMod: 35),
            ),
          ),
          state: const HeroState(
            currentLep: 20,
            currentAsp: 0,
            currentKap: 0,
            currentAu: 30,
          ),
          epicAdvantagesActive: false,
          catalog: katalog,
        );
        final container = ProviderContainer(
          overrides: [
            heroComputedProvider('rondra')
                .overrideWith((ref) => AsyncData(snapshot)),
            rulesCatalogProvider.overrideWith((ref) async => katalog),
          ],
        );
        addTearDown(container.dispose);
        container.read(gefechtProvider('rondra').notifier).beginnen(6);
        final boundary = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: buildKartoTheme(
                  brightness: helligkeit,
                  centerAppBarTitle: false,
                ),
                home: GefechtAnsicht(
                  heroId: 'rondra',
                  bestand: GefechtsTestBestand()..w20Wert = 5,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await captureGefechtsTestbild(
          tester,
          boundary,
          '${breite.toInt()}-${helligkeit.name}',
        );
        final distanzwahl = find.byKey(const ValueKey('gefecht-fokus-distanz'));
        expect(distanzwahl.hitTestable(), findsOneWidget);
        await tester.tap(distanzwahl);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('gefecht-dk-N')));
        await tester.pumpAndSettle();
        expect(container.read(gefechtProvider('rondra'))!.dk, 'N');
        expect(distanzwahl, findsNothing);
        container
            .read(gefechtBegegnungProvider.notifier)
            .speichern(
              const Gefechtsgegner(
                id: 'wache',
                name: 'Stadtgardist',
                ini: 14,
                rs: 3,
                lep: 22,
              ),
            );
        await tester.pumpAndSettle();
        final ziel = find.byKey(const ValueKey('gefecht-ziel-null-1'));
        await tester.ensureVisible(ziel);
        await tester.tap(ziel);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Stadtgardist').last);
        await tester.pumpAndSettle();
        final fokus = find.byKey(const ValueKey('gefecht-rundenfokus'));
        await tester.ensureVisible(fokus);
        await tester.pumpAndSettle();
        final attacke = find.byKey(const ValueKey('gefecht-leiste-attacke'));
        expect(attacke.hitTestable(), findsOneWidget);
        if (breite >= 1200) {
          final parade = find.byKey(const ValueKey('gefecht-leiste-parade'));
          final ausweichen = find.byKey(
            const ValueKey('gefecht-leiste-ausweichen'),
          );
          final attackeRect = tester.getRect(attacke);
          final paradeRect = tester.getRect(parade);
          final ausweichenRect = tester.getRect(ausweichen);
          expect(paradeRect.center.dy, closeTo(attackeRect.center.dy, 1));
          expect(ausweichenRect.center.dy, closeTo(attackeRect.center.dy, 1));
          expect(paradeRect.left, closeTo(attackeRect.right, 1));
          expect(ausweichenRect.left, closeTo(paradeRect.right, 1));
          if (breite == 1440) {
            final kampfwerte = find.byKey(const ValueKey('gefecht-kampfwerte'));
            final runde = find.descendant(
              of: kampfwerte,
              matching: find.text('Runde 1'),
            );
            final be = find.byKey(const ValueKey('gefecht-kampfwert-be'));
            expect(
              tester.getRect(runde).left,
              greaterThan(tester.getRect(be).right),
            );
            final gegnerzahl = find.descendant(
              of: find.byKey(const ValueKey('gefecht-begegnung')),
              matching: find.byType(DropdownButtonFormField<int>),
            );
            final gegnerRect = tester.getRect(gegnerzahl);
            expect(gegnerRect.left, greaterThan(ausweichenRect.right));
            expect(gegnerRect.center.dy, closeTo(ausweichenRect.center.dy, 2));
          }
        }
        await captureGefechtsTestbild(
          tester,
          boundary,
          '${breite.toInt()}-${helligkeit.name}-bereit',
        );
        await tester.tap(attacke);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('gefecht-auftrag-starten')));
        await tester.pumpAndSettle();
        final abgewehrt = find.text('Abgewehrt · kein Schaden');
        expect(abgewehrt.hitTestable(), findsOneWidget);
        await captureGefechtsTestbild(
          tester,
          boundary,
          '${breite.toInt()}-${helligkeit.name}-abwehr',
        );
        await tester.tap(abgewehrt);
        await tester.pumpAndSettle();
        expect(
          container.read(gefechtProvider('rondra'))!.angriffsergebnisse,
          isEmpty,
        );
        expect(
          container.read(gefechtProvider('rondra'))!.angriffeVerbraucht,
          1,
        );
        final initiative = container.read(gefechtInitiativeProvider.notifier);
        initiative.hinzufuegen('rondra', zeitpunktVorbei: true);
        await tester.pumpAndSettle();
        if (breite < 1100) {
          await tester.tap(find.text('Initiative anzeigen'));
          await tester.pumpAndSettle();
        }
        expect(
          find.text('Gemeinsame Initiative · Runde 1').hitTestable(),
          findsOneWidget,
        );
        await captureGefechtsTestbild(
          tester,
          boundary,
          '${breite.toInt()}-${helligkeit.name}-initiative',
        );
        initiative.entfernen('rondra');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Wechseln'));
        await tester.tap(find.text('Wechseln'));
        await tester.pumpAndSettle();
        expect(find.text('Ausrüstung wechseln'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await captureGefechtsTestbild(
          tester,
          boundary,
          '${breite.toInt()}-${helligkeit.name}-ausruestung',
        );
        await tester.tap(find.text('Schließen'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Angreifen'));
        await tester.tap(find.text('Angreifen'));
        await tester.pumpAndSettle();
        expect(find.text('Aktuelle Distanzklasse'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await captureGefechtsTestbild(
          tester,
          boundary,
          '${breite.toInt()}-${helligkeit.name}-aktion',
        );
      });
    }
  }
}

/// Opt-in Rasteraufnahmen für Gefechtsszenen ohne produktiven Exportpfad.
Future<void> captureGefechtsTestbild(
  WidgetTester tester,
  GlobalKey key,
  String name,
) async {
  const pfad = String.fromEnvironment('GEFECHT_SCREENSHOT_DIR');
  if (pfad.isEmpty) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(pfad).create(recursive: true);
      await File('$pfad/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}
