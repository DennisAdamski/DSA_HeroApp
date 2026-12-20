import 'package:flutter/material.dart';
import 'package:dsa_heldenverwaltung/catalog/rules_catalog.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht.dart';
import 'package:dsa_heldenverwaltung/domain/probe_engine.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht_auftrag.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_auftrag_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_aktionskatalog_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_grossmeister_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_held_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_zielwert_herleitung_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/modifier_fragment_text.dart';
import 'package:dsa_heldenverwaltung/state/hero_computed_snapshot.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht_kontext.dart';

import 'gefecht_kontextfelder.dart';
import 'gefecht_fernkampffelder.dart';
import 'gefecht_ansagefelder.dart';
import 'gefecht_dialogabschnitte.dart';
import 'gefecht_dkwahl.dart';
import 'gefecht_zahlfeld.dart';

import 'package:dsa_heldenverwaltung/rules/derived/gefecht_ansage_rules.dart';

import 'package:dsa_heldenverwaltung/rules/derived/gefecht_kampfmittel_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_zusatz_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_laden_rules.dart';

/// Trennt den Bedienzweck vom unveränderten zentralen AT-/Budgetauftrag.
enum GefechtsDialogzweck { aktion, distanzklasse }

/// Fragt fehlenden Kontext ab, ohne erkannte Sperren übergehen zu können.
class GefechtAktionsdialog extends StatefulWidget {
  /// Baut einen Dialog aus denselben Regeln wie die Aktionskarte.
  const GefechtAktionsdialog({
    super.key,
    required this.zustand,
    required this.werte,
    required this.katalog,
    required this.aktion,
    required this.titel,
    this.manoever,
    this.probe,
    this.manuell = false,
    this.kampfmittel,
    this.zusatzParade = false,
    this.zweck = GefechtsDialogzweck.aktion,
    this.regeltext,
  });
  final Gefechtszustand zustand;
  final HeroComputedSnapshot werte;
  final RulesCatalog katalog;
  final Gefechtsaktion aktion;
  final String titel;
  final ManeuverDef? manoever;
  final ResolvedProbeRequest? probe;
  final bool manuell;
  final GefechtsKampfmittelwahl? kampfmittel;
  final bool zusatzParade;
  final GefechtsDialogzweck zweck;

  /// Abweichender Kurztext etwa für Finte oder Wuchtschlag ohne eigenen Auftrag.
  final String? regeltext;
  @override
  State<GefechtAktionsdialog> createState() => _GefechtAktionsdialogState();
}

class _GefechtAktionsdialogState extends State<GefechtAktionsdialog> {
  final _zuschlag = TextEditingController(text: '0');
  final _ziel = TextEditingController();
  final _dauer = TextEditingController(text: '1');
  final _kosten = TextEditingController(text: '1');
  final _finte = TextEditingController(text: '0');
  final _wuchtschlag = TextEditingController(text: '0');
  final _fernkampfansage = TextEditingController(text: '0');
  final _zielErleichterung = TextEditingController(text: '0');
  final _meisterparade = TextEditingController(text: '0');
  final _schildgrenze = TextEditingController();
  final _pool = TextEditingController(text: '0');
  Gefechtsaktion? _manuelleKampfaktion;
  String? _dk;
  bool _grosserGegner = false, _grosserSchild = false;
  final _entscheidungen = <String>{};
  bool _zusatzParade = false;
  late Gefechtskontext _kontext;
  int _distanzSchritte = 0;
  GefechtsKampfmittelwahl? _mittel;
  @override
  void initState() {
    super.initState();
    _dk = widget.zustand.dk;
    // Vorgabe aus der Größenklasse des gewählten Gegners; änderbar.
    _grosserGegner = widget.zustand.kontext.sehrGross ?? false;
    _distanzSchritte = _distanzwechsel ? -1 : 0;
    _zusatzParade = widget.zusatzParade;
    _kontext = widget.zustand.kontext.copyWith(
      situationsZuschlag: widget.zustand.kontext.situationsZuschlag ?? 0,
    );
    _mittel =
        widget.kampfmittel ??
        gefechtsStandardKampfmittel(
          widget.werte,
          widget.manoever == null
              ? widget.aktion
              : gefechtsManoeveraktion(widget.manoever!),
        );
    if (widget.aktion == Gefechtsaktion.zusatzaktion &&
        widget.kampfmittel == null) {
      _mittel = gefechtsZusatzoptionen(widget.werte)
          .where((o) => o.parade == _zusatzParade)
          .firstOrNull
          ?.kampfmittel;
    }
    _waffenkontext();
  }

  // Ladung wird ausschließlich von dieser physischen Waffe übernommen.
  void _waffenkontext() {
    final w = gefechtsKampfmittelFuer(widget.werte, _mittel)?.waffe;
    final geladen = gefechtsLadezustand(widget.zustand, w);
    _kontext = _kontext.copyWith(
      geladen: geladen,
      ohneLadezustand: geladen == null,
    );
  }

  @override
  void dispose() {
    for (final c in [
      _zuschlag,
      _ziel,
      _dauer,
      _kosten,
      _finte,
      _wuchtschlag,
      _fernkampfansage,
      _zielErleichterung,
      _meisterparade,
      _schildgrenze,
      _pool,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // Ein eigener Bedienzweck hält die AT-/Budgetregel unverändert gemeinsam.
  bool get _distanzwechsel => widget.zweck == GefechtsDialogzweck.distanzklasse;

  // Auch alte Aufrufer erhalten den fachlich richtigen Abwehrkontext.
  Gefechtsaktion get _aktion => gefechtsAktionMitKampfmittel(
    widget.manoever == null
        ? widget.aktion
        : gefechtsManoeveraktion(widget.manoever!),
    _mittel,
  );

  // Das Formular liefert Daten; Freigaben und Zielwertrechnung bleiben im Modul.
  GefechtAuftrag _auftrag() => GefechtAuftrag(
    aktion: _aktion,
    titel: _mittel == null || widget.manuell
        ? widget.titel
        : '${widget.titel} · ${gefechtsKampfmittelFuer(widget.werte, _mittel)?.name}',
    zuschlag: int.tryParse(_zuschlag.text) ?? 0,
    finte: int.tryParse(_finte.text) ?? 0,
    wuchtschlag: int.tryParse(_wuchtschlag.text) ?? 0,
    fernkampfansage: int.tryParse(_fernkampfansage.text) ?? 0,
    zielErleichterung: int.tryParse(_zielErleichterung.text) ?? 0,
    meisterparadeAnsage: int.tryParse(_meisterparade.text) ?? 0,
    schildAnsagegrenze: int.tryParse(_schildgrenze.text),
    manuelleKampfaktion: _manuelleKampfaktion,
    grossmeisterPool: int.tryParse(_pool.text) ?? 0,
    zielwert: int.tryParse(_ziel.text),
    dk: _dk,
    dauer: _aktion == Gefechtsaktion.zusatzaktion
        ? 1
        : int.tryParse(_dauer.text) ?? 0,
    kosten: int.tryParse(_kosten.text) ?? -1,
    manoever: widget.manoever,
    probe: widget.probe,
    manuell: widget.manuell,
    grosserGegner: _grosserGegner,
    grosserSchild: _grosserSchild,
    zusatzParade: _zusatzParade,
    kontext: _kontext,
    bestaetigteEntscheidungen: _entscheidungen.toList(),
    eingabefehler: [
      for (final e in [
        (_finte, 'Finte'),
        (_wuchtschlag, 'Wuchtschlag'),
        (_fernkampfansage, 'Fernkampfansage'),
        (_zielErleichterung, 'Optionale Zielerleichterung'),
        (_meisterparade, 'Meisterparade-Ansage'),
        (_pool, 'Säbel-Pool'),
      ])
        if (int.tryParse(e.$1.text) == null)
          '${e.$2} muss eine ganze Zahl sein.',
      if (int.tryParse(_zuschlag.text) == null)
        'Weitere Erschwernis muss eine ganze Zahl sein.',
      if (_schildgrenze.text.isNotEmpty &&
          int.tryParse(_schildgrenze.text) == null)
        'Zulässige Schild-Ansagegrenze muss eine ganze Zahl sein.',
      if (_ziel.text.isNotEmpty && int.tryParse(_ziel.text) == null)
        'Grundzielwert muss eine ganze Zahl sein.',
      if (int.tryParse(_dauer.text) == null)
        'Gesamtdauer muss eine ganze Zahl sein.',
      if (int.tryParse(_kosten.text) == null)
        'Kosten müssen eine ganze Zahl sein.',
    ],
    distanzSchritte: _distanzSchritte,
    kampfmittel: _mittel,
  );
  @override
  Widget build(BuildContext context) {
    final auftrag = _auftrag();
    final mittel = gefechtsKampfmittelFuer(widget.werte, _mittel);
    final werte = gefechtswerteFuer(
      widget.werte,
      katalog: widget.katalog,
      kampfmittel: _mittel,
    );
    final kontextAktion = _aktion == Gefechtsaktion.zusatzaktion
        ? _zusatzParade
              ? _mittel?.art == GefechtsKampfmittelArt.schild
                    ? Gefechtsaktion.schildparade
                    : Gefechtsaktion.parade
              : Gefechtsaktion.angriff
        : _aktion;
    final abwehr =
        kontextAktion == Gefechtsaktion.parade ||
        kontextAktion == Gefechtsaktion.schildparade;
    final waehlen = abwehr || kontextAktion == Gefechtsaktion.angriff;
    final profile = gefechtsKampfmittelprofile(widget.werte)
        .where(
          (p) =>
              p.wahl.art == _mittel?.art ||
              (abwehr ? p.pa != null : p.at != null),
        )
        .toList();
    final p = pruefeGefechtAuftrag(
      widget.zustand,
      widget.werte,
      widget.katalog,
      auftrag,
    );
    final wirkung = gefechtsAnsagewirkung(
      widget.werte,
      widget.katalog,
      auftrag,
    );
    final zielwahl =
        auftrag.fernkampfansage > 0 || auftrag.zielErleichterung > 0;
    final zielbeginn = werte.fernkampf && zielwahl
        ? pruefeGefechtsZielbeginn(
            widget.zustand,
            widget.werte,
            widget.katalog,
            auftrag,
          )
        : null;
    final zielen = !p.ausfuehrbar && zielbeginn?.ausfuehrbar == true;
    final freigabe = zielen ? zielbeginn! : p;
    final zielwert = herleiteGefechtsZielwert(p);
    final erschwernis = herleiteGefechtsErschwernis(p);
    final sonder =
        widget.manuell || widget.manoever != null || widget.probe != null;
    return AlertDialog(
      title: Text(widget.titel),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (waehlen && profile.isNotEmpty)
                DropdownButtonFormField<GefechtsKampfmittelArt>(
                  key: const ValueKey('gefecht-kampfmittel'),
                  isExpanded: true,
                  initialValue: _mittel?.art,
                  decoration: const InputDecoration(
                    labelText: 'Verwendetes Kampfmittel',
                  ),
                  items: [
                    for (final profil in profile)
                      DropdownMenuItem(
                        value: profil.wahl.art,
                        enabled:
                            profil.sperren.isEmpty &&
                            (abwehr ? profil.pa != null : profil.at != null),
                        child: Text(
                          '${profil.name} · ${abwehr ? 'PA ${profil.pa}' : 'AT ${profil.at}'}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (art) => setState(() {
                    _mittel = profile.firstWhere((p) => p.wahl.art == art).wahl;
                    _waffenkontext();
                    _entscheidungen.clear();
                  }),
                ),
              if (_aktion == Gefechtsaktion.orientieren)
                const Text(
                  'Orientieren wird manuell geführt: WdS 56 verlangt zwei Aktionen und '
                  'eine IN-Probe; Aufmerksamkeit verkürzt auf eine Aktion ohne IN-Probe. '
                  'Die Hausregel kann die Dauer ändern. Zielwert nur bei erforderlicher Probe '
                  'eintragen. INI-Maximum und Kriegskunstbonus danach über „Manuelle Korrektur“ übernehmen.',
                ),
              if (_aktion == Gefechtsaktion.zusatzaktion)
                DropdownButtonFormField<bool>(
                  initialValue: _zusatzParade,
                  decoration: const InputDecoration(
                    labelText: 'Art der Zusatzaktion',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: false,
                      child: Text('Zusatzattacke'),
                    ),
                    DropdownMenuItem(value: true, child: Text('Zusatzparade')),
                  ],
                  onChanged: (v) => setState(() {
                    _zusatzParade = v!;
                    _mittel = gefechtsZusatzoptionen(widget.werte)
                        .where((o) => o.parade == v)
                        .firstOrNull
                        ?.kampfmittel;
                    _entscheidungen.clear();
                  }),
                ),
              if (widget.manoever != null)
                Text(
                  'Fester Manöverzuschlag: +${gefechtsManoeverZuschlag(widget.manoever!)}',
                ),
              Text(
                '${freigabeText(p.status)}${p.zielwert == null ? '' : ' · Zielwert ${p.zielwert}'}',
              ),
              for (final grund in p.hinweise)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('• $grund'),
                ),
              if (!(kontextAktion == Gefechtsaktion.angriff && werte.fernkampf))
                GefechtDkWahl(
                  key: const ValueKey('gefecht-distanzklasse'),
                  wert: _dk,
                  onChanged: (v) => setState(() {
                    _dk = v;
                    _entscheidungen.clear();
                  }),
                ),
              if (widget.manoever?.id == 'man_meisterparade') ...[
                _zahl(
                  _meisterparade,
                  'Meisterparade-Ansage',
                  key: 'gefecht-meisterparade-ansage',
                ),
                const Text(
                  'Eigene PA erschwert; bei Erfolg einmaliger Bonus auf die '
                  'nächste Angriffs- oder Abwehraktion. Keine zusätzlichen TP.',
                ),
                if (_mittel?.art == GefechtsKampfmittelArt.schild) ...[
                  _zahl(
                    _schildgrenze,
                    'Zulässige Schild-Ansagegrenze',
                    key: 'gefecht-schild-ansagegrenze',
                  ),
                  const Text(
                    'Schilde haben keinen eigenen TaW. Für eine positive Ansage '
                    'die am Tisch geklärte Grenze eintragen; zusätzlich gilt '
                    'die aktuelle Schild-PA.',
                  ),
                ],
              ],
              if (gefechtsPoolMoeglich(
                widget.werte,
                widget.manoever,
                kampfmittel: _mittel,
              )) ...[
                _zahl(
                  _pool,
                  'Säbel-Pool (frei: ${gefechtsGrossmeisterPoolFrei(widget.zustand, widget.werte, kampfmittel: _mittel)})',
                  key: 'gefecht-saebel-pool',
                ),
                const Text(
                  'Großmeister: Pool-Punkte erleichtern dieses Manöver und '
                  'sind für den Rest der KR verbraucht.',
                ),
              ],
              if (kontextAktion == Gefechtsaktion.angriff && !_distanzwechsel)
                GefechtAnsagefelder(
                  key: const ValueKey('gefecht-ansagefelder'),
                  finte: _finte,
                  wuchtschlag: _wuchtschlag,
                  fernkampfansage: _fernkampfansage,
                  fernkampf: werte.fernkampf,
                  abwehrmalus: wirkung.abwehrmalus,
                  tpBonus: wirkung.tpBonus,
                  onChanged: () => setState(_entscheidungen.clear),
                ),
              if (_distanzwechsel) ...[
                _zahl(_finte, 'Finte', key: 'gefecht-finte'),
                Text('Abwehr +${wirkung.abwehrmalus} · Kein Schaden.'),
                DropdownButtonFormField<int>(
                  key: const ValueKey('gefecht-distanzschritte'),
                  isExpanded: true,
                  initialValue: _distanzSchritte,
                  decoration: const InputDecoration(
                    labelText: 'Distanzklasse ändern',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: -1,
                      child: Text('Eine DK annähern (kein Schaden)'),
                    ),
                    DropdownMenuItem(
                      value: -2,
                      child: Text('Zwei DK annähern (+8)'),
                    ),
                    DropdownMenuItem(
                      value: 1,
                      child: Text('Eine DK entfernen (+4)'),
                    ),
                    DropdownMenuItem(
                      value: 2,
                      child: Text('Zwei DK entfernen (+8)'),
                    ),
                  ],
                  onChanged: (v) => setState(() {
                    _distanzSchritte = v!;
                    _entscheidungen.clear();
                  }),
                ),
              ],
              if (_aktion == Gefechtsaktion.angriff &&
                  werte.fernkampf &&
                  !_distanzwechsel) ...[
                _zahl(
                  _zielErleichterung,
                  'Optionales Zielen: Erleichterung (0–4)',
                  key: 'gefecht-optionales-zielen',
                ),
                const Text(
                  'Zusätzliche Zielzeit senkt andere Zuschläge, '
                  'nicht die Fernkampfansage oder den Gezielten Schuss.',
                ),
              ],
              if (_aktion == Gefechtsaktion.angriff &&
                  werte.fernkampf &&
                  !_distanzwechsel)
                GefechtFernkampffelder(
                  key: ValueKey('fk-${_mittel?.art}-${_mittel?.id}'),
                  kontext: _kontext,
                  ladezustandBekannt:
                      widget.zustand.ladestaende.containsKey(_mittel?.id) &&
                      gefechtsLadezustand(widget.zustand, mittel?.waffe) !=
                          null,
                  onChanged: (k) => setState(() {
                    _kontext = k;
                    _entscheidungen.clear();
                  }),
                ),
              GefechtKontextfelder(
                key: const ValueKey('gefecht-kontextfelder'),
                kontext: _kontext,
                aktion: kontextAktion,
                gegnerVorgabe:
                    widget.zustand.gebundeneGegner ?? widget.zustand.gegner,
                onChanged: (k) => setState(() {
                  _kontext = k;
                  _entscheidungen.clear();
                }),
              ),
              if (werte.halbschwert)
                CheckboxListTile(
                  value: _kontext.halbschwert,
                  title: const Text('Aktuell in Halbschwertführung'),
                  subtitle: const Text(
                    'Führung und geeignete Waffe bestätigen',
                  ),
                  onChanged: (v) => setState(() {
                    _kontext = _kontext.copyWith(halbschwert: v);
                    _entscheidungen.clear();
                  }),
                ),
              _zahl(_zuschlag, 'Weitere Erschwernis', minimum: null),
              if (sonder) ...[
                if (widget.manuell && widget.probe == null)
                  DropdownButtonFormField<Gefechtsaktion>(
                    key: const ValueKey('gefecht-manuelle-kampfaktion'),
                    initialValue:
                        _manuelleKampfaktion ?? Gefechtsaktion.handlung,
                    decoration: const InputDecoration(
                      labelText: 'Manuelle Aktion einordnen',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: Gefechtsaktion.handlung,
                        child: Text('Sonstige Handlung'),
                      ),
                      DropdownMenuItem(
                        value: Gefechtsaktion.angriff,
                        child: Text('Angriffsaktion'),
                      ),
                      DropdownMenuItem(
                        value: Gefechtsaktion.parade,
                        child: Text('Abwehraktion'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _manuelleKampfaktion = v),
                  ),
                if (widget.probe == null && widget.manuell)
                  _zahl(_ziel, 'Manuell bestätigter Grundzielwert (optional)'),
                _zahl(_dauer, 'Gesamtdauer in Aktionen'),
                if (widget.manuell || widget.manoever != null)
                  _zahl(_kosten, 'Reguläre Aktionen jetzt (0–2)'),
                const Text(
                  'Mehrteilige Handlungen binden weitere reguläre Aktionen. '
                  'Kosten, Wirkungen und Ressourcen werden nach Regelbeschreibung manuell geführt.',
                ),
              ],
              if (widget.manoever?.name.toLowerCase().contains(
                    'hammerschlag',
                  ) ??
                  false) ...[
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sehr großer Gegner'),
                  value: _grosserGegner,
                  onChanged: (v) => setState(() {
                    _grosserGegner = v!;
                  }),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Großer oder sehr großer Schild'),
                  value: _grosserSchild,
                  onChanged: (v) => setState(() {
                    _grosserSchild = v!;
                  }),
                ),
              ],
              GefechtEntscheidungen(
                offen: freigabe.entscheidungen,
                bestaetigt: _entscheidungen,
                onChanged: (e, v) => setState(() {
                  if (v) {
                    _entscheidungen.add(e);
                  } else {
                    _entscheidungen.remove(e);
                  }
                }),
              ),
              GefechtBerechnung(
                herleitungen: [?zielwert, ?erschwernis],
                zeilen: [
                  if (mittel != null && waehlen) ...mittel.anteile,
                  if (erschwernis == null)
                    for (final m in p.modifikatoren)
                      '${m.name}: ${mitVorzeichen(m.wert, nullText: '+0')}',
                  if (widget.manoever == null)
                    widget.regeltext ??
                        gefechtsKampfaktionRegel(
                          widget.aktion,
                          distanzwechsel: _distanzwechsel,
                          zusatzParade: _zusatzParade,
                        ),
                  if (widget.manoever != null) ...[
                    widget.manoever!.erklarung,
                    'Katalog: ${widget.manoever!.erschwernis}',
                    widget.manoever!.quelle,
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (!freigabe.ausfuehrbar)
          Padding(
            key: const ValueKey('gefecht-ausfuehrung-gruende'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              [
                ...freigabe.sperrgruende,
                ...freigabe.fehlendeAngaben,
                ...freigabe.entscheidungen,
              ].join('\n'),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          key: const ValueKey('gefecht-auftrag-starten'),
          autofocus: true,
          onPressed: freigabe.ausfuehrbar
              ? () => Navigator.pop(context, auftrag)
              : null,
          child: Text(
            zielen
                ? auftrag.zielErleichterung > 0
                      ? 'Zielen beginnen'
                      : 'Zusatz-Zielen beginnen'
                : p.zielwert != null
                ? 'Würfeln · ${p.zielwert}'
                : widget.probe != null
                ? 'Würfeln'
                : 'Aktion ausführen',
          ),
        ),
      ],
    );
  }

  // Änderungen machen die Bestätigung ungültig und zeigen die neue Freigabe.
  Widget _zahl(
    TextEditingController c,
    String label, {
    String? key,
    int? minimum = 0,
  }) => GefechtZahlfeld(
    key: ObjectKey(c),
    controller: c,
    label: label,
    feldKey: key == null ? null : ValueKey(key),
    minimum: minimum,
    onChanged: () => setState(_entscheidungen.clear),
  );
}

/// Deutsche Statusbezeichnung ohne eine sichere Regelfreigabe vorzutäuschen.
String freigabeText(Gefechtsfreigabe status) => switch (status) {
  Gefechtsfreigabe.bereit => 'Bereit',
  Gefechtsfreigabe.pruefen => 'Prüfen',
  Gefechtsfreigabe.gesperrt => 'Gesperrt',
};
