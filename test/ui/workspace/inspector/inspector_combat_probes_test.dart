import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/rules/derived/combat_rules.dart';
import 'package:dsa_heldenverwaltung/ui/bridges/karto_compat_theme.dart';
import 'package:dsa_heldenverwaltung/ui/screens/workspace/inspector/widgets/inspector_combat_probes.dart';
import 'package:dsa_heldenverwaltung/ui/theme/codex_theme.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_theme.dart';

import '../../../ui2/shell/karto_test_support.dart';

/// In schmaler Kartograph-Kachel steht die Beschriftung der Kampfchips über
/// den Chips; die klassische Optik bleibt eine Zeile.
void main() {
  final klassisch = buildAppTheme(
    brightness: Brightness.light,
    centerAppBarTitle: false,
  );
  final kartograph = buildKartoCompatTheme(
    buildKartoTheme(brightness: Brightness.light, centerAppBarTitle: false),
  );
  final kampf = computeCombatPreviewStats(
    testHero(),
    HeroState(currentLep: 30, currentAsp: 0, currentKap: 0, currentAu: 30),
  );

  Future<({Rect label, Rect chip})> zeige(
    WidgetTester tester,
    ThemeData theme,
    double breite,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: breite,
                child: InspectorCombatProbes(heroId: 'rondra', combat: kampf),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    return (
      label: tester.getRect(find.text('Haupthand')),
      chip: tester.getRect(find.byKey(const ValueKey('inspector-probe-at'))),
    );
  }

  testWidgets('Kartograph schmal: Beschriftung über den Chips', (tester) async {
    final lage = await zeige(tester, kartograph, 240);
    expect(lage.label.bottom, lessThanOrEqualTo(lage.chip.top));
  });

  testWidgets('Kartograph breit: Beschriftung links neben den Chips', (
    tester,
  ) async {
    final lage = await zeige(tester, kartograph, 400);
    expect(lage.label.right, lessThanOrEqualTo(lage.chip.left));
    expect(lage.label.bottom, greaterThan(lage.chip.top));
  });

  testWidgets('klassisch schmal: bleibt eine Zeile', (tester) async {
    final lage = await zeige(tester, klassisch, 240);
    expect(lage.label.right, lessThanOrEqualTo(lage.chip.left));
    expect(lage.label.bottom, greaterThan(lage.chip.top));
  });
}
