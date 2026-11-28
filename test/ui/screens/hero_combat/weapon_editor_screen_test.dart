import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/catalog/rules_catalog.dart';
import 'package:dsa_heldenverwaltung/domain/attributes.dart';
import 'package:dsa_heldenverwaltung/domain/combat_config.dart';
import 'package:dsa_heldenverwaltung/domain/hero_sheet.dart';
import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/rules/derived/combat_rules.dart';
import 'package:dsa_heldenverwaltung/ui/screens/hero_combat/weapon_editor_screen.dart';

void main() {
  const combatTalents = <TalentDef>[
    TalentDef(
      id: 'tal_nah',
      name: 'Schwerter',
      group: 'Kampftalent',
      type: 'Nahkampf',
      weaponCategory: 'Kurzschwert',
      steigerung: 'D',
      attributes: <String>['Mut', 'Gewandtheit', 'Koerperkraft'],
    ),
    TalentDef(
      id: 'tal_fern',
      name: 'Boegen',
      group: 'Kampftalent',
      type: 'Fernkampf',
      weaponCategory: 'Kurzbogen',
      steigerung: 'D',
      attributes: <String>['Intuition', 'Fingerfertigkeit', 'Koerperkraft'],
    ),
  ];

  const catalogWeapons = <WeaponDef>[
    WeaponDef(
      id: 'wpn_kurzschwert',
      name: 'Kurzschwert',
      type: 'Nahkampf',
      combatSkill: 'Schwerter',
      tp: '1W6+2',
    ),
    WeaponDef(
      id: 'wpn_kurzbogen',
      name: 'Kurzbogen',
      type: 'Fernkampf',
      combatSkill: 'Boegen',
      tp: '1W6+4',
      reloadTime: 3,
      rangedDistanceBands: <RangedDistanceBand>[
        RangedDistanceBand(label: 'Nah', tpMod: 2),
        RangedDistanceBand(label: 'Mittel', tpMod: 0),
        RangedDistanceBand(label: 'Weit', tpMod: -1),
        RangedDistanceBand(label: 'Sehr weit', tpMod: -2),
        RangedDistanceBand(label: 'Extrem', tpMod: -4),
      ],
    ),
  ];

  HeroSheet buildHero() {
    return HeroSheet(
      id: 'demo',
      name: 'Rondra',
      level: 7,
      attributes: const Attributes(
        mu: 14,
        kl: 12,
        inn: 13,
        ch: 11,
        ff: 10,
        ge: 12,
        ko: 14,
        kk: 13,
      ),
    );
  }

  CombatPreviewStats previewFor(
    MainWeaponSlot slot, {
    List<WaffenmeisterConfig> waffenmeisterschaften =
        const <WaffenmeisterConfig>[],
  }) {
    return computeCombatPreviewStats(
      buildHero(),
      const HeroState(
        currentLep: 10,
        currentAsp: 0,
        currentKap: 0,
        currentAu: 10,
      ),
      overrideConfig: CombatConfig(
        weapons: <MainWeaponSlot>[slot],
        selectedWeaponIndex: 0,
        waffenmeisterschaften: waffenmeisterschaften,
      ),
      catalogTalents: combatTalents,
    );
  }

  Future<void> pumpEditor(
    WidgetTester tester, {
    MainWeaponSlot? initialWeapon,
    bool isNew = false,
    ValueChanged<MainWeaponSlot>? onSaved,
    VoidCallback? onCancel,
    CombatPreviewStats Function(MainWeaponSlot slot)? previewBuilder,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: WeaponEditorScreen(
              isNew: isNew,
              initialWeapon: initialWeapon,
              combatTalents: combatTalents,
              effectiveAttributes: buildHero().attributes,
              catalogWeapons: catalogWeapons,
              previewBuilder: previewBuilder ?? previewFor,
              showAppBar: false,
              onSaved: onSaved,
              onCancel: onCancel,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> selectDropdownByKey(
    WidgetTester tester, {
    required String keyName,
    required String valueText,
  }) async {
    final dropdown = find.byKey(ValueKey<String>(keyName));
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text(valueText).last);
    await tester.pumpAndSettle();
  }

  testWidgets('renders melee editor sections', (tester) async {
    await pumpEditor(
      tester,
      initialWeapon: const MainWeaponSlot(
        name: 'Kurzschwert',
        talentId: 'tal_nah',
        weaponType: 'Kurzschwert',
      ),
    );

    expect(find.text('Stammdaten'), findsOneWidget);
    expect(find.text('Basiswerte'), findsOneWidget);
    expect(find.text('Modifikatoren'), findsOneWidget);
    expect(find.text('Vorschau'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('combat-weapon-form-reload-time')),
      findsNothing,
    );
  });

  testWidgets('shows validation error for empty name', (tester) async {
    await pumpEditor(tester, isNew: true, onSaved: (_) {});

    await tester.tap(
      find.byKey(const ValueKey<String>('combat-weapon-form-save')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Name ist erforderlich.'), findsOneWidget);
  });

  testWidgets('shows ranged section only for ranged setup', (tester) async {
    await pumpEditor(tester, isNew: true, onSaved: (_) {});

    expect(find.text('Fernkampf'), findsNothing);

    await selectDropdownByKey(
      tester,
      keyName: 'combat-weapon-form-combat-type',
      valueText: 'Fernkampf',
    );
    await selectDropdownByKey(
      tester,
      keyName: 'combat-weapon-form-weapon-type',
      valueText: 'Kurzbogen',
    );
    await selectDropdownByKey(
      tester,
      keyName: 'combat-weapon-form-talent',
      valueText: 'Boegen',
    );

    expect(
      find.byKey(const ValueKey<String>('combat-weapon-form-reload-time')),
      findsOneWidget,
    );
  });

  testWidgets('save returns normalized weapon slot', (tester) async {
    MainWeaponSlot? saved;
    await pumpEditor(
      tester,
      isNew: true,
      onSaved: (slot) {
        saved = slot;
      },
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('combat-weapon-form-name')),
      'Testschwert',
    );
    await tester.pumpAndSettle();
    await selectDropdownByKey(
      tester,
      keyName: 'combat-weapon-form-weapon-type',
      valueText: 'Kurzschwert',
    );
    await selectDropdownByKey(
      tester,
      keyName: 'combat-weapon-form-talent',
      valueText: 'Schwerter',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('combat-weapon-form-dice-count')),
      '2',
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('combat-weapon-form-tp-flat')),
      '4',
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('combat-weapon-form-save')),
    );
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.name, 'Testschwert');
    expect(saved!.weaponType, 'Kurzschwert');
    expect(saved!.talentId, 'tal_nah');
    expect(saved!.tpDiceCount, 2);
    expect(saved!.tpFlat, 4);
  });

  testWidgets('editing a projectile keeps its instance ID', (tester) async {
    MainWeaponSlot? saved;
    await pumpEditor(
      tester,
      initialWeapon: const MainWeaponSlot(
        id: 'waffe-1',
        name: 'Kurzbogen',
        talentId: 'tal_fern',
        combatType: WeaponCombatType.ranged,
        weaponType: 'Kurzbogen',
        unbekannteFelder: <String, Object?>{'zukunftsfeld': 'waffe'},
        rangedProfile: RangedWeaponProfile(
          distanceBands: <RangedDistanceBand>[
            RangedDistanceBand(
              label: 'Nah',
              unbekannteFelder: <String, Object?>{'zukunftsfeld': 'band'},
            ),
          ],
          projectiles: <RangedProjectile>[
            RangedProjectile(
              id: 'geschoss-1',
              name: 'Jagdpfeil',
              count: 20,
              unbekannteFelder: <String, Object?>{'zukunftsfeld': 'pfeil'},
            ),
          ],
        ),
      ),
      onSaved: (slot) => saved = slot,
    );

    final band = find.byKey(
      const ValueKey<String>('combat-weapon-form-distance-label-0'),
    );
    await tester.ensureVisible(band);
    await tester.enterText(band, 'Sehr nah');

    final edit = find.byKey(
      const ValueKey<String>('combat-weapon-form-projectile-edit-0'),
    );
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('combat-projectile-form-count')),
      '15',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('combat-projectile-form-save')),
    );
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey<String>('combat-weapon-form-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.rangedProfile.projectiles.single.id, 'geschoss-1');
    expect(saved!.rangedProfile.projectiles.single.count, 15);
    // Felder einer neueren App-Version überstehen alle drei Editoren.
    expect(saved!.unbekannteFelder, <String, Object?>{'zukunftsfeld': 'waffe'});
    expect(
      saved!.rangedProfile.projectiles.single.unbekannteFelder,
      <String, Object?>{'zukunftsfeld': 'pfeil'},
    );
    final ersteStufe = saved!.rangedProfile.distanceBands.first;
    expect(ersteStufe.label, 'Sehr nah');
    expect(ersteStufe.unbekannteFelder, <String, Object?>{
      'zukunftsfeld': 'band',
    });
  });

  testWidgets('cancel with unsaved changes opens discard dialog', (
    tester,
  ) async {
    await pumpEditor(tester, isNew: true, onCancel: () {});

    await tester.enterText(
      find.byKey(const ValueKey<String>('combat-weapon-form-name')),
      'Entwurf',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Ungespeicherte'), findsOneWidget);
  });

  testWidgets('hides mastery section without matching Waffenmeister', (
    tester,
  ) async {
    await pumpEditor(
      tester,
      initialWeapon: const MainWeaponSlot(
        name: 'Kurzschwert',
        talentId: 'tal_nah',
        weaponType: 'Kurzschwert',
      ),
    );

    expect(
      find.byKey(const ValueKey<String>('combat-weapon-form-meisterschaft')),
      findsNothing,
    );
  });

  testWidgets('shows Waffenmeister bonuses that the preview includes', (
    tester,
  ) async {
    const meisterschaften = <WaffenmeisterConfig>[
      WaffenmeisterConfig(
        talentId: 'tal_nah',
        weaponType: 'Kurzschwert',
        bonuses: <WaffenmeisterBonus>[
          WaffenmeisterBonus(type: WaffenmeisterBonusType.atWmBonus, value: 2),
          WaffenmeisterBonus(type: WaffenmeisterBonusType.paWmBonus, value: 1),
          WaffenmeisterBonus(type: WaffenmeisterBonusType.iniBonus, value: 1),
          WaffenmeisterBonus(type: WaffenmeisterBonusType.tpKkReduction),
          WaffenmeisterBonus(
            type: WaffenmeisterBonusType.maneuverReduction,
            targetManeuver: 'Finte',
            value: 2,
          ),
        ],
      ),
    ];
    const weapon = MainWeaponSlot(
      name: 'Kurzschwert',
      talentId: 'tal_nah',
      weaponType: 'Kurzschwert',
      kkBase: 11,
      kkThreshold: 4,
    );
    await pumpEditor(
      tester,
      initialWeapon: weapon,
      previewBuilder: (slot) =>
          previewFor(slot, waffenmeisterschaften: meisterschaften),
    );

    final section = find.byKey(
      const ValueKey<String>('combat-weapon-form-meisterschaft'),
    );
    await tester.ensureVisible(section);
    expect(section, findsOneWidget);
    expect(find.text('Waffenmeister (Kurzschwert)'), findsOneWidget);

    String wert(String keyName) =>
        tester.widget<Text>(find.byKey(ValueKey<String>(keyName))).data!;
    expect(wert('combat-weapon-form-meister-at'), '+2');
    expect(wert('combat-weapon-form-meister-pa'), '+1');
    expect(wert('combat-weapon-form-meister-ini'), '+1');
    expect(wert('combat-weapon-form-meister-tpkk'), '−1/−1');
    expect(find.text('• Finte um 2 erleichtert'), findsOneWidget);

    // Die Vorschau rechnet dieselben Boni ein.
    final ohne = previewFor(weapon);
    final mit = previewFor(weapon, waffenmeisterschaften: meisterschaften);
    expect(mit.at - ohne.at, 2);
    expect(wert('combat-weapon-form-preview-at'), mit.at.toString());
  });
  testWidgets('Beschreibungen erscheinen nur bei Artefakt und Geweiht', (
    tester,
  ) async {
    await pumpEditor(
      tester,
      initialWeapon: const MainWeaponSlot(
        name: 'Kurzschwert',
        talentId: 'tal_nah',
        weaponType: 'Kurzschwert',
      ),
    );

    const artefaktFeld = ValueKey<String>(
      'combat-weapon-form-artifact-description',
    );
    const geweihtFeld = ValueKey<String>(
      'combat-weapon-form-geweiht-description',
    );
    expect(find.byKey(artefaktFeld), findsNothing);
    expect(find.byKey(geweihtFeld), findsNothing);

    final artefakt = find.byKey(
      const ValueKey<String>('combat-weapon-form-artifact'),
    );
    await tester.ensureVisible(artefakt);
    await tester.tap(artefakt);
    await tester.pumpAndSettle();
    expect(find.byKey(artefaktFeld), findsOneWidget);
    expect(find.byKey(geweihtFeld), findsNothing);

    final geweiht = find.byKey(
      const ValueKey<String>('combat-weapon-form-geweiht'),
    );
    await tester.ensureVisible(geweiht);
    await tester.tap(geweiht);
    await tester.pumpAndSettle();
    expect(find.byKey(geweihtFeld), findsOneWidget);
  });

  testWidgets('Handschalter zeigt Einhändig oder Beidhändig', (tester) async {
    await pumpEditor(
      tester,
      initialWeapon: const MainWeaponSlot(
        name: 'Kurzschwert',
        talentId: 'tal_nah',
        weaponType: 'Kurzschwert',
        isOneHanded: true,
      ),
    );

    expect(find.text('Einhändig'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('combat-weapon-form-one-handed')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Beidhändig'), findsOneWidget);
    expect(find.text('Einhändig'), findsNothing);
  });

  testWidgets('Modifikatoren stehen unter ihren Basiswerten', (tester) async {
    await pumpEditor(
      tester,
      initialWeapon: const MainWeaponSlot(
        name: 'Kurzschwert',
        talentId: 'tal_nah',
        weaponType: 'Kurzschwert',
      ),
    );

    double links(String keyName) =>
        tester.getTopLeft(find.byKey(ValueKey<String>(keyName))).dx;
    double oben(String keyName) =>
        tester.getTopLeft(find.byKey(ValueKey<String>(keyName))).dy;

    const paare = <String, String>{
      'combat-weapon-form-tp-flat': 'combat-weapon-form-tp-flat-mod',
      'combat-weapon-form-kk-base': 'combat-weapon-form-kk-base-mod',
      'combat-weapon-form-kk-threshold': 'combat-weapon-form-kk-threshold-mod',
      'combat-weapon-form-wm-at': 'combat-weapon-form-wm-at-mod',
      'combat-weapon-form-wm-pa': 'combat-weapon-form-wm-pa-mod',
      'combat-weapon-form-ini-mod': 'combat-weapon-form-ini-mod-mod',
      'combat-weapon-form-bf-katalog': 'combat-weapon-form-bf-mod',
    };
    for (final paar in paare.entries) {
      expect(links(paar.value), links(paar.key), reason: paar.key);
      expect(oben(paar.value), greaterThan(oben(paar.key)), reason: paar.key);
    }
    // BE gehört zu den Basiswerten und steht in derselben Zeile wie BF Katalog.
    expect(
      oben('combat-weapon-form-be-talent-mod'),
      oben('combat-weapon-form-bf-katalog'),
    );
  });

  testWidgets('Vorschau zeigt den aktuellen Bruchfaktor', (tester) async {
    await pumpEditor(
      tester,
      initialWeapon: const MainWeaponSlot(
        name: 'Kurzschwert',
        talentId: 'tal_nah',
        weaponType: 'Kurzschwert',
        breakFactor: 3,
        breakFactorMod: -1,
      ),
    );

    String bf() => tester
        .widget<Text>(
          find.byKey(const ValueKey<String>('combat-weapon-form-preview-bf')),
        )
        .data!;
    final feld = find.byKey(
      const ValueKey<String>('combat-weapon-form-preview-bf'),
    );
    await tester.ensureVisible(feld);
    expect(bf(), '2');

    // Der Bruchfaktor steigt durch Abnutzung: Die Vorschau folgt dem Entwurf.
    await tester.enterText(
      find.byKey(const ValueKey<String>('combat-weapon-form-bf')),
      '5',
    );
    await tester.pumpAndSettle();
    expect(bf(), '4');
  });

  testWidgets('Katalog-BF und Abnutzung werden getrennt geführt', (
    tester,
  ) async {
    MainWeaponSlot? saved;
    await pumpEditor(
      tester,
      initialWeapon: const MainWeaponSlot(
        name: 'Kurzschwert',
        talentId: 'tal_nah',
        weaponType: 'Kurzschwert',
        breakFactor: 3,
        breakFactorKatalog: 3,
      ),
      onSaved: (slot) => saved = slot,
    );

    String abnutzung() => tester
        .widget<Text>(
          find.byKey(const ValueKey<String>('combat-weapon-form-bf-abnutzung')),
        )
        .data!;
    expect(abnutzung(), '±0');

    // Der Grund-BF steigt, der Katalogwert bleibt.
    await tester.enterText(
      find.byKey(const ValueKey<String>('combat-weapon-form-bf')),
      '5',
    );
    await tester.pumpAndSettle();
    expect(abnutzung(), '+2');

    await tester.tap(
      find.byKey(const ValueKey<String>('combat-weapon-form-save')),
    );
    await tester.pumpAndSettle();
    expect(saved!.breakFactor, 5);
    expect(saved!.breakFactorKatalog, 3);
  });

  testWidgets('Leerer Katalog-BF bleibt unerfasst und lässt sich löschen', (
    tester,
  ) async {
    MainWeaponSlot? saved;
    await pumpEditor(
      tester,
      initialWeapon: const MainWeaponSlot(
        name: 'Kurzschwert',
        talentId: 'tal_nah',
        weaponType: 'Kurzschwert',
        breakFactor: 3,
      ),
      onSaved: (slot) => saved = slot,
    );

    String abnutzung() => tester
        .widget<Text>(
          find.byKey(const ValueKey<String>('combat-weapon-form-bf-abnutzung')),
        )
        .data!;
    final katalog = find.byKey(
      const ValueKey<String>('combat-weapon-form-bf-katalog'),
    );
    expect(abnutzung(), '-');

    await tester.enterText(katalog, '2');
    await tester.pumpAndSettle();
    expect(abnutzung(), '+1');

    await tester.enterText(katalog, '');
    await tester.pumpAndSettle();
    expect(abnutzung(), '-');

    await tester.tap(
      find.byKey(const ValueKey<String>('combat-weapon-form-save')),
    );
    await tester.pumpAndSettle();
    expect(saved!.breakFactorKatalog, isNull);
    expect(saved!.toJson().containsKey('breakFactorKatalog'), isFalse);
  });
}
