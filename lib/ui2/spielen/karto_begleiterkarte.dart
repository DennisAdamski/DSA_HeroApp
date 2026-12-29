import 'package:flutter/material.dart';

import 'package:dsa_heldenverwaltung/domain/begleiter_zustand.dart';
import 'package:dsa_heldenverwaltung/domain/hero_companion.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_kampfprofil_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_schaden_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_zustand_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/modifier_fragment_text.dart';
import 'package:dsa_heldenverwaltung/rules/derived/reittier_ausbildung_anzeige_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/reittier_probe_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/ressourcen_aenderung_rules.dart';
import 'package:dsa_heldenverwaltung/ui2/foundation/karto_spacing.dart';
import 'package:dsa_heldenverwaltung/ui2/spielen/karto_abschnitt.dart';
import 'package:dsa_heldenverwaltung/ui2/spielen/karto_kachelgroesse.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_tokens.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_typography.dart';
import 'package:dsa_heldenverwaltung/ui2/widgets/karto_flaeche.dart';

/// Meldet einen Schritt oder ein Setzen für einen laufenden Wert.
typedef KartoBegleiterWert = void Function(
  HeroCompanion begleiter,
  BegleiterPool pool,
  RessourcenAenderung aenderung,
);

/// Meldet einen Schritt des Wundzählers eines Begleiters.
typedef KartoBegleiterWunden = void Function(
  HeroCompanion begleiter,
  int schritt,
);

/// Meldet die Probe, die ein Reittier an der Karte angeboten bekommt.
typedef KartoReittierProbe = void Function(
  HeroCompanion reittier,
  ReittierProbeArt art,
);

/// Abschnitt „Begleiter“ der Spielansicht: laufende LeP, AsP und AuP.
///
/// Darstellend: Die Karten zeigen die gespeicherten Werte aus dem einen
/// `HeroComputedSnapshot` der Ansicht (Begleiter und
/// `HeroState.begleiterZustaende`) und melden Bedienung als
/// `RessourcenAenderung`, nie als fertigen Wert. Ohne Begleiter entfällt der
/// Abschnitt. Der Abschnitt steht in der Seitenspalte hinter „Zustand“: es
/// sind Laufzeitwerte wie dort, und das Würfelprotokoll bleibt der letzte
/// Abschnitt beider Anordnungen.
class KartoBegleiterAbschnitt extends StatelessWidget {
  /// Erstellt den Abschnitt für [begleiter].
  const KartoBegleiterAbschnitt({
    super.key,
    required this.begleiter,
    required this.zustaende,
    required this.onWert,
    required this.onVertrautenAktionen,
    this.onReittierProbe,
    this.onWunden,
    this.onSchaden,
  });

  /// Begleiter des Helden in gespeicherter Reihenfolge.
  final List<HeroCompanion> begleiter;

  /// Laufende Werte je Begleiter-ID; fehlende Einträge sind „voll“.
  final Map<String, BegleiterZustand> zustaende;

  /// Meldet die Bedienung eines Werts.
  final KartoBegleiterWert onWert;

  /// Öffnet die Vertrautenaktionen eines gebundenen Vertrauten.
  final void Function(HeroCompanion vertrauter) onVertrautenAktionen;

  /// Würfelt eine Probe für ein Reittier (Reiten, im Kampf, LO); ohne
  /// Rückruf bieten die Karten keine Proben an.
  final KartoReittierProbe? onReittierProbe;

  /// Zählt die Wunden eines Begleiters hoch oder herunter; ohne Rückruf
  /// entfällt die Wundzeile.
  final KartoBegleiterWunden? onWunden;

  /// Öffnet „Schaden erhalten“ für einen Begleiter mit LeP; ohne Rückruf
  /// entfällt der Knopf.
  final void Function(HeroCompanion begleiter)? onSchaden;

  /// Schmalste Karte, ab der mehrere Begleiter in einer weiten Kachel
  /// nebeneinander stehen.
  static const double kartenbreiteMin = 320;

  @override
  Widget build(BuildContext context) {
    if (begleiter.isEmpty) return const SizedBox.shrink();
    final weit = KartoKachelSteuerung.istWeit(context);
    Widget karte(int i) => _Karte(
      begleiter: begleiter[i],
      zustand: zustaende[begleiter[i].id] ?? const BegleiterZustand(),
      onWert: onWert,
      onVertrautenAktionen: onVertrautenAktionen,
      onReittierProbe: onReittierProbe,
      onWunden: onWunden,
      onSchaden: onSchaden,
      mitKampf: weit,
    );
    return KartoAbschnitt(
      titel: 'Begleiter',
      symbol: Icons.pets_outlined,
      child: weit
          // Weit: mehrere Begleiter nebeneinander, dazu je Karte die
          // Kampfwerte. Die Spalten sind ausgewogen (zwei Begleiter bei
          // Platz für drei ergeben zwei Spalten, nicht 2+0).
          ? LayoutBuilder(
              builder: (context, constraints) {
                const luecke = Abstand.normal;
                final platz =
                    ((constraints.maxWidth + luecke) /
                            (kartenbreiteMin + luecke))
                        .floor()
                        .clamp(1, begleiter.length);
                final spalten = kartoAusgewogeneSpalten(
                  platz,
                  begleiter.length,
                );
                final breite =
                    (constraints.maxWidth - luecke * (spalten - 1)) / spalten;
                return Wrap(
                  spacing: luecke,
                  runSpacing: luecke,
                  children: [
                    for (var i = 0; i < begleiter.length; i++)
                      SizedBox(width: breite, child: karte(i)),
                  ],
                );
              },
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < begleiter.length; i++) ...[
                  if (i > 0) const SizedBox(height: Abstand.normal),
                  karte(i),
                ],
              ],
            ),
    );
  }
}

class _Karte extends StatelessWidget {
  const _Karte({
    required this.begleiter,
    required this.zustand,
    required this.onWert,
    required this.onVertrautenAktionen,
    required this.onReittierProbe,
    required this.onWunden,
    required this.onSchaden,
    required this.mitKampf,
  });

  final HeroCompanion begleiter;
  final BegleiterZustand zustand;
  final KartoBegleiterWert onWert;
  final void Function(HeroCompanion vertrauter) onVertrautenAktionen;
  final KartoReittierProbe? onReittierProbe;
  final KartoBegleiterWunden? onWunden;
  final void Function(HeroCompanion begleiter)? onSchaden;

  /// Ob die Kampfwerte der Karte mit angezeigt werden (weite Kachel).
  final bool mitKampf;

  // Kartenbreite, ab der Werte und Kampfwerte nebeneinander stehen.
  static const double _zweispaltigAb = 540;

  static String _typ(BegleiterTyp typ) => switch (typ) {
    BegleiterTyp.vertrauter => 'Vertrauter',
    BegleiterTyp.reittier => 'Reittier',
    BegleiterTyp.sonstigerBegleiter => 'Begleiter',
  };

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final karto = context.karto;
    final name = begleiter.name.trim().isEmpty
        ? _typ(begleiter.typ)
        : begleiter.name.trim();
    final pools = <BegleiterPool>[
      for (final pool in BegleiterPool.values)
        if (begleiterPoolMaximum(begleiter, pool) > 0) pool,
    ];
    final vertrauterGebunden =
        begleiter.typ == BegleiterTyp.vertrauter &&
        begleiter.vertrautenBindung != null;
    final zeilen = <Widget>[
      for (final pool in pools)
        _PoolZeile(
          schluessel: 'karto-begleiter-${begleiter.id}-${pool.name}',
          pool: pool,
          aktuell: _aktuell(pool),
          maximum: begleiterPoolMaximum(begleiter, pool),
          onSchritt: (schritt) => onWert(
            begleiter,
            pool,
            begleiterPoolSchritt(
              pool,
              begleiterPoolMaximum(begleiter, pool),
              schritt,
            ),
          ),
        ),
      if (pools.isEmpty)
        Text(
          'Keine Maximalwerte eingetragen.',
          style: texte.bodySmall?.copyWith(color: karto.schriftLeise),
        ),
      if (onWunden != null)
        _WundenZeile(
          schluessel: 'karto-begleiter-${begleiter.id}-wunden',
          wunden: begleiterWunden(zustand),
          onSchritt: (schritt) => onWunden!(begleiter, schritt),
        ),
      if (begleiterAbzuege(begleiter, zustand).text case final text?)
        Text(
          text,
          key: ValueKey<String>('karto-begleiter-${begleiter.id}-abzuege'),
          style: texte.bodySmall?.copyWith(color: karto.siegel),
        ),
      if (onSchaden != null && pools.contains(BegleiterPool.lep))
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: ValueKey<String>('karto-begleiter-${begleiter.id}-schaden'),
            onPressed: () => onSchaden!(begleiter),
            child: const Text('Schaden erhalten'),
          ),
        ),
      if (onReittierProbe != null && reittierHatProben(begleiter))
        Padding(
          padding: const EdgeInsets.only(top: Abstand.knapp),
          child: Wrap(
            spacing: Abstand.eng,
            children: [
              for (final (art, text, tipp) in const [
                (
                  ReittierProbeArt.reiten,
                  'Reiten-Probe',
                  'Reiten mit dem Stufenmodifikator des Reittiers',
                ),
                (
                  ReittierProbeArt.reitenImKampf,
                  'Reiten im Kampf',
                  'Reiten mit der Kampfzeile des Stufenmodifikators',
                ),
                (
                  ReittierProbeArt.loyalitaet,
                  'LO-Probe',
                  'Loyalität des Reittiers (Würfelhilfe, der Meister entscheidet)',
                ),
              ])
                Tooltip(
                  message: tipp,
                  child: TextButton(
                    key: ValueKey<String>(
                      'karto-begleiter-${begleiter.id}-probe-${art.name}',
                    ),
                    onPressed: () => onReittierProbe!(begleiter, art),
                    child: Text(text),
                  ),
                ),
            ],
          ),
        ),
      if (vertrauterGebunden)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: ValueKey<String>('karto-begleiter-${begleiter.id}-aktionen'),
            onPressed: () => onVertrautenAktionen(begleiter),
            child: const Text('Vertrautenaktionen'),
          ),
        ),
    ];
    return KartoFlaeche(
      key: ValueKey<String>('karto-begleiter-${begleiter.id}'),
      stufe: KartoFlaechenstufe.blatt,
      innen: const EdgeInsets.all(Abstand.normal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: texte.titleSmall?.copyWith(color: karto.schrift),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                _typ(begleiter.typ),
                style: texte.etikett.copyWith(color: karto.schriftLeise),
              ),
            ],
          ),
          if (!mitKampf)
            ...zeilen
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final kampf = _Kampf(begleiter: begleiter);
                if (constraints.maxWidth >= _zweispaltigAb) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: zeilen,
                        ),
                      ),
                      const SizedBox(width: Abstand.block),
                      Expanded(flex: 2, child: kampf),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...zeilen,
                    const SizedBox(height: Abstand.normal),
                    kampf,
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  int _aktuell(BegleiterPool pool) =>
      begleiterAktuellerPoolAus(begleiter, zustand, pool);
}

// Kampfwerte aus dem Kampfprofil (bereits mit Steigerungen und Rüstung
// verrechnet): INI, RS, BE, MR, Geschwindigkeiten, je Angriff AT, PA, TP, DK
// und beim Reittier der Ausbildungsstand. Nur Anordnung, keine Rechnung.
class _Kampf extends StatelessWidget {
  const _Kampf({required this.begleiter});

  final HeroCompanion begleiter;

  @override
  Widget build(BuildContext context) {
    final karto = context.karto;
    final texte = Theme.of(context).textTheme;
    final profil = begleiterKampfprofil(begleiter);
    final schluessel = 'karto-begleiter-${begleiter.id}';
    final kopf = [
      if (profil.ini != null) 'INI ${profil.ini}',
      'RS ${profil.rs}',
      'BE ${profil.be}',
      if (profil.mr != null) 'MR ${profil.mr}',
      ...profil.geschwindigkeiten,
    ].join(' \u00b7 ');
    return Column(
      key: ValueKey<String>('$schluessel-kampf'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: Abstand.knapp),
          child: Text(
            'Kampf',
            style: texte.etikett.copyWith(color: karto.schriftLeise),
          ),
        ),
        Text(
          kopf,
          key: ValueKey<String>('$schluessel-kampfwerte'),
          style: texte.fliess.copyWith(color: karto.schrift),
        ),
        for (final (i, a) in profil.angriffe.indexed)
          Padding(
            padding: const EdgeInsets.only(top: Abstand.eng),
            child: Text(
              [
                a.name,
                if (a.at != null) 'AT ${a.at}',
                if (a.pa != null) 'PA ${a.pa}' else 'keine PA',
                if (a.tp.trim().isNotEmpty) 'TP ${a.tp}',
                if (a.dk.trim().isNotEmpty) 'DK ${a.dk}',
              ].join(' \u00b7 '),
              key: ValueKey<String>('$schluessel-angriff-$i'),
              style: texte.fliess.copyWith(color: karto.schrift),
            ),
          ),
        if (profil.reittier case final reittier?)
          Padding(
            padding: const EdgeInsets.only(top: Abstand.eng),
            child: Text(
              reittierProfilText(reittier),
              key: ValueKey<String>('$schluessel-reittier'),
              style: texte.fliess.copyWith(color: karto.schriftLeise),
            ),
          ),
      ],
    );
  }
}

class _PoolZeile extends StatelessWidget {
  const _PoolZeile({
    required this.schluessel,
    required this.pool,
    required this.aktuell,
    required this.maximum,
    required this.onSchritt,
  });

  final String schluessel;
  final BegleiterPool pool;
  final int aktuell;
  final int maximum;
  final void Function(int schritt) onSchritt;

  @override
  Widget build(BuildContext context) {
    final karto = context.karto;
    final texte = Theme.of(context).textTheme;
    Widget knopf(int schritt) => InkWell(
      key: ValueKey<String>(
        '$schluessel-${schritt > 0 ? 'plus' : 'minus'}-${schritt.abs()}',
      ),
      onTap: () => onSchritt(schritt),
      borderRadius: BorderRadius.circular(kKartoRadiusKlein),
      child: SizedBox(
        width: 40,
        height: 40,
        child: Center(
          child: Text(
            mitVorzeichen(schritt),
            style: texte.etikett.copyWith(color: karto.schrift),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: Abstand.knapp),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              pool.kuerzel,
              style: texte.etikett.copyWith(color: karto.schriftLeise),
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: texte.wert.copyWith(color: karto.schrift),
                children: <InlineSpan>[
                  TextSpan(text: '$aktuell'),
                  TextSpan(
                    text: ' / $maximum',
                    style: texte.wert.copyWith(color: karto.schriftStumm),
                  ),
                ],
              ),
              key: ValueKey<String>('$schluessel-wert'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          knopf(-5),
          knopf(-1),
          knopf(1),
          knopf(5),
        ],
      ),
    );
  }
}

/// Wundzähler eines Begleiters: − und +.
class _WundenZeile extends StatelessWidget {
  const _WundenZeile({
    required this.schluessel,
    required this.wunden,
    required this.onSchritt,
  });

  final String schluessel;
  final int wunden;
  final void Function(int schritt) onSchritt;

  @override
  Widget build(BuildContext context) {
    final karto = context.karto;
    final texte = Theme.of(context).textTheme;
    Widget knopf(int schritt, bool aktiv) => Tooltip(
      message: schritt > 0 ? 'Eine Wunde mehr' : 'Eine Wunde weniger',
      child: InkWell(
        key: ValueKey<String>('$schluessel-${schritt > 0 ? 'plus' : 'minus'}'),
        onTap: aktiv ? () => onSchritt(schritt) : null,
        borderRadius: BorderRadius.circular(kKartoRadiusKlein),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Text(
              mitVorzeichen(schritt),
              style: texte.etikett.copyWith(
                color: aktiv ? karto.schrift : karto.schriftStumm,
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: Abstand.knapp),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Wunden',
              style: texte.etikett.copyWith(color: karto.schriftLeise),
            ),
          ),
          Text(
            '$wunden',
            key: ValueKey<String>('$schluessel-wert'),
            style: texte.wert.copyWith(
              color: wunden > 0 ? karto.siegel : karto.schriftStumm,
            ),
          ),
          knopf(-1, wunden > 0),
          knopf(1, wunden < kBegleiterWundenMax),
        ],
      ),
    );
  }
}
