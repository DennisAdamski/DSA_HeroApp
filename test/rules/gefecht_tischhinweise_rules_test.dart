import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/catalog/rules_catalog.dart';
import 'package:dsa_heldenverwaltung/domain/active_spell_effects_state.dart';
import 'package:dsa_heldenverwaltung/domain/attributes.dart';
import 'package:dsa_heldenverwaltung/domain/combat_config.dart';
import 'package:dsa_heldenverwaltung/domain/hero_merkmal.dart';
import 'package:dsa_heldenverwaltung/domain/magic_special_ability.dart';
import 'package:dsa_heldenverwaltung/domain/hero_sheet.dart';
import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/domain/spell_effect_instance.dart';
import 'package:dsa_heldenverwaltung/rules/derived/epic_main_attribute_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_tischhinweise_rules.dart';
import 'package:dsa_heldenverwaltung/state/hero_computed_snapshot.dart';

const _katalog = RulesCatalog(
  version: 'test',
  source: 'test',
  talents: [],
  spells: [],
  weapons: [],
  combatSpecialAbilities: [
    CombatSpecialAbilityDef(
      id: 'ksf_blindkampf',
      name: 'Blindkampf',
      beschreibung: 'Begrenzt Sichtabzüge.',
    ),
    CombatSpecialAbilityDef(
      id: 'ksf_kampfreflexe',
      name: 'Kampfreflexe',
      beschreibung: 'INI +4.',
    ),
    CombatSpecialAbilityDef(
      id: 'esf_stampfen',
      name: 'Stampfen',
      beschreibung: 'Tritt auf liegende Gegner.',
      nurEpisch: true,
      kampfTyp: 'nahkampf',
    ),
    CombatSpecialAbilityDef(
      id: 'ksf_klingentaenzer',
      name: 'Klingentänzer',
      beschreibung: 'Klingentanz.',
    ),
  ],
  magicSpecialAbilities: [
    SpecialAbilityDef(
      id: 'magsf_aurapanzer',
      name: 'Aurapanzer',
      beschreibung: 'RS gegen magischen Schaden.',
    ),
    SpecialAbilityDef(
      id: 'magsf_kraftkontrolle',
      name: 'Kraftkontrolle',
      beschreibung: 'Spart AsP.',
    ),
  ],
  disadvantages: [
    HeroTraitDef(
      id: 'dis_totenangst',
      name: 'Totenangst',
      traitType: 'disadvantage',
      valueKind: 'points',
    ),
  ],
);

const _attribute = Attributes(
  mu: 14,
  kl: 12,
  inn: 13,
  ch: 11,
  ff: 10,
  ge: 12,
  ko: 14,
  kk: 13,
);

// Haupteigenschaften sind als 1 markiert, alle übrigen 0.
Attributes _haupt({int inn = 0, int kk = 0}) =>
    Attributes(mu: 0, kl: 0, inn: inn, ch: 0, ff: 0, ge: 0, ko: 0, kk: kk);

List<GefechtTischhinweis> _hinweise({
  bool episch = false,
  bool regel = true,
  Attributes haupt = const Attributes.zero(),
  CombatConfig config = const CombatConfig(),
  HeroState zustand = const HeroState.empty(),
  HeroSheet Function(HeroSheet)? anpassen,
}) {
  final held = HeroSheet(
    id: 'h',
    name: 'Held',
    level: 21,
    attributes: _attribute,
    isEpisch: episch,
    epicMainAttributes: haupt,
    combatConfig: config,
  );
  final angepasst = anpassen?.call(held) ?? held;
  return gefechtsTischhinweise(
    snapshot: buildHeroComputedSnapshot(
      hero: angepasst,
      state: zustand,
      catalog: _katalog,
      epicAdvantagesActive: regel,
    ),
    epicAdvantagesActive: regel,
    catalog: _katalog,
  );
}

List<String> _texte(List<GefechtTischhinweis> h, GefechtHinweisQuelle quelle) =>
    [
      for (final e in h)
        if (e.quelle == quelle) e.text,
    ];

void main() {
  test('epischer Held mit IN und KK erhält nur nicht gerechnete Kampfboni', () {
    final h = _hinweise(episch: true, haupt: _haupt(inn: 1, kk: 1));
    final episch = _texte(h, GefechtHinweisQuelle.episch);
    expect(episch.first, kEpischGlueckstrefferHinweis);
    expect(episch, contains('Finten gegen den Helden um 2 erschwert'));
    expect(episch, contains('Niederwerfen-KK-Probe wiederholen'));
    // Gerechnet bzw. nicht kampfrelevant: fehlt in der Kampfbox.
    expect(episch, isNot(contains('Tragkraft KK × 1,5')));
    expect(episch, isNot(contains('eBE bei KK-Talenten halbiert')));
    expect(episch, contains('Zurückdrängen möglich'));
  });

  test('ohne epischen Status oder ohne Regel bleibt die Kampfbox leer', () {
    expect(
      _texte(_hinweise(haupt: _haupt(inn: 1)), GefechtHinweisQuelle.episch),
      isEmpty,
    );
    expect(
      _texte(
        _hinweise(episch: true, regel: false, haupt: _haupt(inn: 1)),
        GefechtHinweisQuelle.episch,
      ),
      isEmpty,
    );
  });

  test('nur nicht gerechnete Kampf-SF erscheinen, epische in der Kampfbox', () {
    final h = _hinweise(
      config: const CombatConfig(
        specialRules: CombatSpecialRules(
          kampfreflexe: true,
          activeCombatSpecialAbilityIds: ['ksf_blindkampf', 'esf_stampfen'],
        ),
      ),
    );
    expect(_texte(h, GefechtHinweisQuelle.sonderfertigkeit), [
      'Begrenzt Sichtabzüge.',
    ]);
    expect(
      _texte(h, GefechtHinweisQuelle.episch),
      contains('Tritt auf liegende Gegner.'),
    );
  });

  test('Artefaktwaffe und geweihte Waffe erscheinen mit Beschreibung', () {
    final h = _hinweise(
      config: const CombatConfig(
        mainWeapon: MainWeaponSlot(
          name: 'Flammenschwert',
          isArtifact: true,
          artifactDescription: 'Brennt bei Treffer: +1W6 Feuer-TP.',
          isGeweiht: true,
          geweihtDescription: 'Praios',
        ),
      ),
    );
    expect(h.where((e) => e.titel == 'Flammenschwert'), hasLength(2));
    expect(
      _texte(h, GefechtHinweisQuelle.artefakt),
      containsAll(['Brennt bei Treffer: +1W6 Feuer-TP.', 'Geweiht: Praios']),
    );
  });

  test('Elixier-Nebenwirkung erscheint, Eigenschaftswirkung nicht', () {
    final h = _hinweise(
      zustand: const HeroState.empty().copyWith(
        activeSpellEffects: const ActiveSpellEffectsState(
          instanzen: [
            SpellEffectInstance(
              id: 'i1',
              effectId: 'alch_mutelixier',
              vorgangsId: 'v1#z0',
              quelle: 'Qualität F · Kleptomanie 7',
            ),
            SpellEffectInstance(
              id: 'i2',
              effectId: 'alch_mutelixier',
              vorgangsId: 'v1#0',
              quelle: 'Qualität F',
            ),
          ],
        ),
      ),
    );
    expect(_texte(h, GefechtHinweisQuelle.elixier), ['Kleptomanie 7']);
  });

  test('kampfrelevante magische SF und Ängste erscheinen, andere nicht', () {
    final h = _hinweise(
      anpassen: (held) => held.copyWith(
        magicSpecialAbilities: const [
          MagicSpecialAbility(name: 'Aurapanzer'),
          MagicSpecialAbility(name: 'Kraftkontrolle'),
        ],
        nachteilEintraege: const [
          HeroMerkmal(
            katalogId: 'dis_totenangst',
            text: 'Totenangst 7',
            wert: 7,
          ),
        ],
      ),
    );
    expect(_texte(h, GefechtHinweisQuelle.sonderfertigkeit), [
      'RS gegen magischen Schaden.',
    ]);
    expect(
      h
          .where((e) => e.quelle == GefechtHinweisQuelle.merkmal)
          .map((e) => e.titel),
      ['Totenangst 7'],
    );
  });

  test('aktiver Klingentänzer steht als Kampfstil-Hinweis', () {
    final h = _hinweise(
      config: const CombatConfig(
        specialRules: CombatSpecialRules(klingentaenzer: true),
      ),
    );
    expect(_texte(h, GefechtHinweisQuelle.kampfstil), [kKlingentaenzerHinweis]);
  });
}
