/// Kampfrelevante Wirkungen, die die App nicht in Zahlen fasst.
///
/// Sammelt für die Gefechtsansicht alle Hinweise, die am Spieltisch
/// angewandt werden müssen: epische Haupteigenschafts-Boni, nicht
/// gerechnete Kampf-Sonderfertigkeiten, Artefakte und Geweihtes, Zauber-
/// hinweise und Elixier-Nebenwirkungen. Rechnet nichts; die Texte stammen
/// aus Klartextfeldern des Katalogs und der Regelschicht.
library;

import 'package:dsa_heldenverwaltung/catalog/rules_catalog.dart';
import 'package:dsa_heldenverwaltung/domain/artefakt_daten.dart';
import 'package:dsa_heldenverwaltung/domain/attribute_codes.dart';
import 'package:dsa_heldenverwaltung/domain/hero_inventory_entry.dart';
import 'package:dsa_heldenverwaltung/domain/inventory_item_modifier.dart';
import 'package:dsa_heldenverwaltung/rules/derived/combat_special_ability_state.dart';
import 'package:dsa_heldenverwaltung/rules/derived/epic_main_attribute_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_held_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/hero_merkmal_wirkung_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/spell_effect_instance_rules.dart';
import 'package:dsa_heldenverwaltung/state/hero_computed_snapshot.dart';

/// Herkunft eines Tischhinweises; bestimmt die Gruppe in der Anzeige.
enum GefechtHinweisQuelle {
  /// Epischer Status und Haupteigenschaften.
  episch,

  /// Aktiver Kampfstil wie Klingentänzer; steht mit der Epik in einer Box.
  kampfstil,

  /// Vor- und Nachteile, die im Kampf am Tisch zu beachten sind.
  merkmal,

  /// Kampf-Sonderfertigkeit ohne Rechenpunkt.
  sonderfertigkeit,

  /// Artefakt oder geweihter Gegenstand.
  artefakt,

  /// Hinweis aus laufenden Zaubern.
  zauber,

  /// Nebenwirkung eines eingenommenen Elixiers.
  elixier,
}

/// Eine gespeicherte Zusatzangabe zu einem Hinweis (Bezeichnung, Wert).
typedef GefechtHinweisAngabe = ({String label, String wert});

/// Ein einzelner Hinweis: kurze Kennung plus Klartext.
class GefechtTischhinweis {
  /// Erzeugt einen unveränderlichen Hinweis.
  const GefechtTischhinweis({
    required this.quelle,
    required this.titel,
    required this.text,
    this.angaben = const <GefechtHinweisAngabe>[],
  });

  /// Gruppe des Hinweises.
  final GefechtHinweisQuelle quelle;

  /// Kurze Kennung, etwa `IN` oder der Gegenstandsname; darf leer sein.
  final String titel;

  /// Der eigentliche Hinweis.
  final String text;

  /// Weitere gespeicherte Angaben für die Detailansicht; leer = keine.
  final List<GefechtHinweisAngabe> angaben;

  @override
  bool operator ==(Object other) =>
      other is GefechtTischhinweis &&
      other.quelle == quelle &&
      other.titel == titel &&
      other.text == text &&
      other.angaben.length == angaben.length &&
      [for (var i = 0; i < angaben.length; i++) angaben[i] == other.angaben[i]]
          .every((gleich) => gleich);

  @override
  int get hashCode => Object.hash(quelle, titel, text, Object.hashAll(angaben));
}

// Nicht leere Angaben; Leerraum wird gekürzt.
List<GefechtHinweisAngabe> _angaben(Map<String, String> werte) =>
    List<GefechtHinweisAngabe>.unmodifiable([
      for (final e in werte.entries)
        if (e.value.trim().isNotEmpty) (label: e.key, wert: e.value.trim()),
    ]);

List<GefechtHinweisAngabe> _sfAngaben({
  required String kategorie,
  required String voraussetzungen,
  required String kosten,
  required String verbreitung,
  required String quelle,
  required String seite,
}) => _angaben({
  'Kategorie': kategorie,
  'Voraussetzungen': voraussetzungen,
  'Kosten': kosten,
  'Verbreitung': verbreitung,
  'Quelle': [
    quelle.trim(),
    if (seite.trim().isNotEmpty) 'S. ${seite.trim()}',
  ].where((t) => t.isNotEmpty).join(', '),
});

String _artefaktArt(ArtefaktArt art) => switch (art) {
  ArtefaktArt.matrixgeber => 'Matrixgeber',
  ArtefaktArt.spruchspeicherEinmalig => 'Spruchspeicher (einmalig)',
  ArtefaktArt.spruchspeicherAufladbar => 'Spruchspeicher (aufladbar)',
  ArtefaktArt.spruchspeicherSemipermanent => 'Spruchspeicher (semipermanent)',
  ArtefaktArt.zaubertalisman => 'Zaubertalisman',
  ArtefaktArt.spruchspeicherPermanent => 'Spruchspeicher (permanent)',
};

String _zauberZeile(ArtefaktZauber z) => [
  z.name + (z.variante.trim().isEmpty ? '' : ' (${z.variante.trim()})'),
  if (z.repraesentation.trim().isNotEmpty) z.repraesentation.trim(),
  if (z.zfw != null) 'ZfW ${z.zfw}',
  if (z.kostenAsp != null) '${z.kostenAsp} AsP',
  if (z.reichweite.trim().isNotEmpty) 'Reichweite ${z.reichweite.trim()}',
  if (z.wirkungsdauer.trim().isNotEmpty) 'Dauer ${z.wirkungsdauer.trim()}',
  if (z.zielHinweis.trim().isNotEmpty) 'Ziel ${z.zielHinweis.trim()}',
  if (z.notiz.trim().isNotEmpty) z.notiz.trim(),
].join(' · ');

// Alles, was am Inventareintrag zu Herkunft, Modifikatoren und Artefakt steht.
List<GefechtHinweisAngabe> _eintragAngaben(HeroInventoryEntry? e) {
  if (e == null) return const <GefechtHinweisAngabe>[];
  final a = e.artefaktDaten;
  final mods = [
    for (final m in e.modifiers)
      '${m.targetId} ${m.wert >= 0 ? '+' : ''}${m.wert}'
          '${m.beschreibung.trim().isEmpty ? '' : ' (${m.beschreibung.trim()})'}',
  ];
  return _angaben({
    'Herkunft': e.herkunft,
    'Beschreibung': e.beschreibung,
    'Modifikatoren': mods.join('\n'),
    if (a != null) ...{
      'Art': _artefaktArt(a.art) + (a.defekt ? ' – defekt' : ''),
      'Ersteller': a.ersteller,
      'Auslöser': a.ausloeser,
      'Gespeicherte Zauber': a.alleZauber.map(_zauberZeile).join('\n'),
    },
  });
}

// Nicht-epische Kampf-SF, die die Kampfrechnung bereits einbezieht
// (Sonderfelder, INI, Ausweichen, Parierwaffen, Waffenmeister …).
const Set<String> _gerechneteKampfSf = <String>{
  'ksf_aufmerksamkeit',
  'ksf_ausweichen_i',
  'ksf_ausweichen_ii',
  'ksf_ausweichen_iii',
  'ksf_beidhaendiger_kampf_i',
  'ksf_beidhaendiger_kampf_ii',
  'ksf_kampfgespuer',
  'ksf_kampfreflexe',
  'ksf_klingentaenzer',
  'ksf_linkhand',
  'ksf_parierwaffen_i',
  'ksf_parierwaffen_ii',
  'ksf_ruestungsgewoehnung_i',
  'ksf_ruestungsgewoehnung_ii',
  'ksf_ruestungsgewoehnung_iii',
  'ksf_schildkampf_i',
  'ksf_schildkampf_ii',
  'ksf_schnellziehen',
  'ksf_tod_von_links',
  'ksf_waffenmeister',
  'ksf_waffenspezialisierung',
};

// Allgemeine, magische und karmale SF mit Kampfwirkung ohne Rechenpunkt.
// Angezeigt wird die Klartext-`beschreibung` des Katalogs.
const Set<String> _kampfrelevanteSf = <String>{
  'easf_falleninstinkt',
  'easf_ueberragende_agilitaet',
  'easf_sumus_kind',
  'magsf_aurapanzer',
  'emsf_aurapanzer_ii',
  'magsf_eiserner_wille_i',
  'magsf_eiserner_wille_ii',
  'magsf_gedankenschutz',
  'magsf_konzentrationsstaerke',
  'magsf_zauber_bereithalten',
  'magsf_bannschwert',
  'emsf_freizauberei',
  'emsf_wirkungsmaximierung',
  'emsf_astrale_entladung',
  'emsf_band_in_die_lichtwelt',
  'emsf_stachelpanzer',
  'emsf_abspaltung',
  'eksf_furchtbringer',
  'eksf_heilige_hand',
  'eksf_goettliche_beruehrung',
  'eli_ausgleichssegen',
  'eli_goettlicher_schild',
  'epfad_rondra',
};

// Vor- und Nachteile mit Kampfwirkung, die die App nicht rechnet. Kurze
// Erinnerungen in eigenen Worten; der Katalog führt für Merkmale keinen Text.
const Map<String, String> _kampfMerkmale = <String, String>{
  'adv_kampfrausch':
      'Kann sich bewusst in einen Kampfrausch steigern; im Rausch gelten '
      'die Rauschregeln für Angriff, Schaden und Abwehr.',
  'adv_gefahreninstinkt':
      'Kann Hinterhalte und drohende Gefahren per Probe vorab spüren.',
  'adv_daemmerungssicht': 'Abzüge durch Dunkelheit fallen geringer aus.',
  'adv_nachtsicht': 'Abzüge durch Dunkelheit entfallen weitgehend.',
  'adv_natuerliche_waffen':
      'Natürliche Waffen (Klauen, Biss …) im waffenlosen Kampf einsetzbar.',
  'adv_natuerlicher_ruestungsschutz':
      'Natürlicher Rüstungsschutz – prüfen, ob er im RS erfasst ist.',
  'dis_blutrausch':
      'Kann bei Verletzung oder Blut in Blutrausch fallen; dann nur '
      'Angriffe (Wuchtschlag), keine Abwehr.',
  'dis_blutdurst': 'Will besiegte Gegner töten; Ablassen nur mit Probe.',
  'dis_jaehzorn':
      'Bei Provokation auf Jähzorn würfeln; unterliegt der Held, greift '
      'er unbedacht an.',
  'dis_nachtblind': 'Abzüge durch Dunkelheit fallen stärker aus.',
  'dis_einaeugig':
      'Eingeschränktes räumliches Sehen: Fernkampf und Entfernungen '
      'schätzen erschwert.',
  'dis_zielschwierigkeiten': 'Fernkampfproben sind zusätzlich erschwert.',
  'dis_totenangst': _angst,
  'dis_dunkelangst': _angst,
  'dis_raumangst': _angst,
  'dis_platzangst': _angst,
  'dis_hoehenangst': _angst,
  'dis_meeresangst': _angst,
  'dis_arkanophobie': _angst,
  'dis_angst_vor': _angst,
};

const String _angst =
    'In passender Lage auf den Wert würfeln; unterliegt der Held, flieht '
    'oder erstarrt er.';

/// Hinweis bei aktiver Klingentänzer-SF (BE höchstens 2).
const String kKlingentaenzerHinweis =
    'Klingentänzer-Fähigkeiten aktiv (BE höchstens 2). Spontane Umwandlung '
    'benötigt Kampfgespür.';

String _normiert(String name) => name.trim().toLowerCase();

/// Sammelt die Tischhinweise des Helden in Anzeige-Reihenfolge.
///
/// [epicAdvantagesActive] ist der Hausregel-Schalter der epischen Vorteile
/// (`heroEpicAdvantagesActiveProvider`). Waffen- und Großmeister-Wirkungen
/// fehlen bewusst: sie zeigt die Meisterschaftskarte des Gefechts.
List<GefechtTischhinweis> gefechtsTischhinweise({
  required HeroComputedSnapshot snapshot,
  required bool epicAdvantagesActive,
  required RulesCatalog? catalog,
}) {
  final hero = snapshot.hero;
  final config = hero.combatConfig;
  final hinweise = <GefechtTischhinweis>[];

  // Epischer Status: allgemeiner Vorteil, dann Haupteigenschaften.
  if (hero.isEpisch && epicAdvantagesActive) {
    hinweise.add(
      const GefechtTischhinweis(
        quelle: GefechtHinweisQuelle.episch,
        titel: 'Episch',
        text: kEpischGlueckstrefferHinweis,
      ),
    );
    for (final bonus in epicKampfBoni(
      ruleActive: epicAdvantagesActive,
      isEpisch: hero.isEpisch,
      mainAttributes: hero.epicMainAttributes,
    )) {
      hinweise.add(
        GefechtTischhinweis(
          quelle: GefechtHinweisQuelle.episch,
          titel: attributeCodeKey(bonus.code),
          text: bonus.text,
        ),
      );
    }
  }

  if (gefechtswerteFuer(snapshot, katalog: catalog).klingentaenzerAktiv) {
    hinweise.add(
      const GefechtTischhinweis(
        quelle: GefechtHinweisQuelle.kampfstil,
        titel: 'Klingentänzer',
        text: kKlingentaenzerHinweis,
      ),
    );
  }

  // Kampf-SF: epische (nie gerechnet, außer Großmeister) in die Epik-Gruppe,
  // übrige nur ohne Rechenpunkt.
  for (final sf in catalog?.combatSpecialAbilities ?? const []) {
    if (sf.beschreibung.trim().isEmpty ||
        sf.kampfTyp == 'grossmeister' ||
        !isCombatSpecialAbilityActive(config, sf.id)) {
      continue;
    }
    final episch = sf.nurEpisch;
    if (!episch &&
        (_gerechneteKampfSf.contains(sf.id) ||
            sf.kampfwertBoni.isNotEmpty ||
            sf.aktiviertManoeverIds.isNotEmpty)) {
      continue;
    }
    hinweise.add(
      GefechtTischhinweis(
        quelle: episch
            ? GefechtHinweisQuelle.episch
            : GefechtHinweisQuelle.sonderfertigkeit,
        titel: sf.name,
        text: sf.beschreibung.trim(),
        angaben: _sfAngaben(
          kategorie: sf.kategorie,
          voraussetzungen: sf.voraussetzungen,
          kosten: sf.kosten,
          verbreitung: sf.verbreitung,
          quelle: sf.quelle,
          seite: sf.seite,
        ),
      ),
    );
  }

  // Übrige SF: Abgleich über den gespeicherten Namen wie bei den
  // Erwerbsvoraussetzungen.
  final heldenSf = <String>{
    for (final sf in hero.talentSpecialAbilities) _normiert(sf.name),
    for (final sf in hero.magicSpecialAbilities) _normiert(sf.name),
  };
  for (final sf in [
    ...?catalog?.generalSpecialAbilities,
    ...?catalog?.magicSpecialAbilities,
    ...?catalog?.karmalSpecialAbilities,
  ]) {
    if (!_kampfrelevanteSf.contains(sf.id) ||
        sf.beschreibung.trim().isEmpty ||
        !sf.alleNamen.any((n) => heldenSf.contains(_normiert(n)))) {
      continue;
    }
    hinweise.add(
      GefechtTischhinweis(
        quelle: sf.nurEpisch
            ? GefechtHinweisQuelle.episch
            : GefechtHinweisQuelle.sonderfertigkeit,
        titel: sf.name,
        text: sf.beschreibung.trim(),
        angaben: _sfAngaben(
          kategorie: sf.kategorie,
          voraussetzungen: sf.voraussetzungen,
          kosten: sf.kosten,
          verbreitung: sf.verbreitung,
          quelle: sf.quelle,
          seite: sf.seite,
        ),
      ),
    );
  }

  // Vor- und Nachteile aus dem Merkmalsabgleich (Katalog-ID).
  final abgleich = werteMerkmaleAus(hero, catalog: catalog).abgleich;
  for (final merkmal in [...abgleich.vorteile, ...abgleich.nachteile]) {
    final text = _kampfMerkmale[merkmal.katalogId];
    if (text == null) continue;
    hinweise.add(
      GefechtTischhinweis(
        quelle: GefechtHinweisQuelle.merkmal,
        titel: merkmal.text.trim(),
        text: text,
      ),
    );
  }

  // Artefakte und Geweihtes in geführten Waffen, Nebenhand und Rüstung.
  void gegenstand({
    required String name,
    required bool artefakt,
    required String artefaktText,
    required bool geweiht,
    required String geweihtText,
    String instanzId = '',
    HeroInventoryEntry? eintrag,
  }) {
    eintrag ??= instanzId.isEmpty
        ? null
        : hero.inventoryEntries
              .where((e) => e.instanzId == instanzId)
              .firstOrNull;
    final angaben = _eintragAngaben(eintrag);
    final titel = name.trim().isEmpty ? 'Gegenstand' : name.trim();
    if (artefakt) {
      hinweise.add(
        GefechtTischhinweis(
          quelle: GefechtHinweisQuelle.artefakt,
          titel: titel,
          text: artefaktText.trim().isEmpty
              ? 'Artefakt (ohne Beschreibung)'
              : artefaktText.trim(),
          angaben: angaben,
        ),
      );
    }
    if (geweiht) {
      hinweise.add(
        GefechtTischhinweis(
          quelle: GefechtHinweisQuelle.artefakt,
          titel: titel,
          text: geweihtText.trim().isEmpty
              ? 'Geweiht (ohne Beschreibung)'
              : 'Geweiht: ${geweihtText.trim()}',
          angaben: angaben,
        ),
      );
    }
  }

  final waffen = config.weaponSlots;
  final haupt = config.selectedWeaponOrNull;
  final zuweisung = config.offhandAssignment;
  final nebenWaffe =
      zuweisung.usesWeapon &&
          zuweisung.weaponIndex >= 0 &&
          zuweisung.weaponIndex < waffen.length
      ? waffen[zuweisung.weaponIndex]
      : null;
  for (final waffe in [?haupt, ?nebenWaffe]) {
    gegenstand(
      name: waffe.name,
      artefakt: waffe.isArtifact,
      artefaktText: waffe.artifactDescription,
      geweiht: waffe.isGeweiht,
      geweihtText: waffe.geweihtDescription,
      instanzId: waffe.inventarInstanzId,
    );
  }
  final nebenhand = config.offhandEquipment;
  if (zuweisung.usesEquipment &&
      zuweisung.equipmentIndex >= 0 &&
      zuweisung.equipmentIndex < nebenhand.length) {
    final e = nebenhand[zuweisung.equipmentIndex];
    gegenstand(
      name: e.name,
      artefakt: e.isArtifact,
      artefaktText: e.artifactDescription,
      geweiht: e.isGeweiht,
      geweihtText: e.geweihtDescription,
      instanzId: e.inventarInstanzId,
    );
  }
  for (final teil in config.armor.pieces.where((t) => t.isActive)) {
    gegenstand(
      name: teil.name,
      artefakt: teil.isArtifact,
      artefaktText: teil.artifactDescription,
      geweiht: teil.isGeweiht,
      geweihtText: teil.geweihtDescription,
      instanzId: teil.inventarInstanzId,
    );
  }
  // Getragene magische Gegenstände ohne Kampf-Slot (Ringe, Amulette …).
  for (final eintrag in hero.inventoryEntries) {
    if (!eintrag.istAusgeruestet ||
        isCombatLinkedInventorySource(eintrag.source)) {
      continue;
    }
    gegenstand(
      name: eintrag.gegenstand,
      artefakt: eintrag.isMagisch,
      artefaktText: eintrag.magischDescription,
      geweiht: eintrag.isGeweiht,
      geweihtText: eintrag.geweihtDescription,
      eintrag: eintrag,
    );
  }

  // Zauber: Hinweise, die die Effektrechnung nicht in Zahlen fasst.
  final axx = snapshot.combatPreviewStats.axxAttackDefenseHint.trim();
  for (final text in [
    if (axx.isNotEmpty) axx,
    ...snapshot.derivedStats.zauberEffekte.hinweise,
  ]) {
    hinweise.add(
      GefechtTischhinweis(
        quelle: GefechtHinweisQuelle.zauber,
        titel: '',
        text: text,
      ),
    );
  }

  // Elixier-Zustände tragen keinen Wert; ihre Vorgangs-ID endet auf `#z<n>`
  // (`alchimika_elixier_rules.dart`), der Zustand steht in `quelle`.
  for (final instanz in aktiveEffektInstanzen(snapshot.state)) {
    final quelle = instanz.quelle ?? '';
    if (instanz.unterdrueckt ||
        !instanz.effectId.startsWith(kAlchimikumEffektPraefix) ||
        !(instanz.vorgangsId?.contains('#z') ?? false) ||
        quelle.isEmpty) {
      continue;
    }
    final teile = quelle.split(' · ');
    hinweise.add(
      GefechtTischhinweis(
        quelle: GefechtHinweisQuelle.elixier,
        titel: effektName(instanz.effectId, catalog),
        text: teile.length > 1 ? teile.sublist(1).join(' · ') : quelle,
        angaben: _angaben({'Quelle': quelle}),
      ),
    );
  }

  return List<GefechtTischhinweis>.unmodifiable(hinweise);
}
