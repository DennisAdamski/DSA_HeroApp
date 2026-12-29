/// Schaden, Wunden und deren Folgen für Tiere (Vertraute V3b, Reittiere P2).
///
/// Grundlage sind die Kampfregeln für Tiere der Zoo-Botanica Aventurica S. 11.
/// Wege des Schwerts S. 113 verweist stattdessen auf die üblichen Wundregeln
/// (Schwelle KO/2); die vorgeschlagene Wundzahl bleibt deshalb änderbar.
library;

import 'package:dsa_heldenverwaltung/domain/begleiter_zustand.dart';
import 'package:dsa_heldenverwaltung/domain/hero_companion.dart';
import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_wirkwert_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_zustand_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/excel_rounding.dart';
import 'package:dsa_heldenverwaltung/rules/derived/modifier_fragment_text.dart';
import 'package:dsa_heldenverwaltung/rules/derived/schaden_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/wund_anzeige_rules.dart';

/// Ein bestätigter Treffer gegen einen Begleiter.
class BegleiterSchaden {
  /// Hält Trefferpunkte, Rüstungsschutz und die gewählte Wundzahl.
  const BegleiterSchaden({
    required this.tp,
    required this.rs,
    required this.wunden,
  });

  /// Trefferpunkte des Angriffs.
  final int tp;

  /// Rüstungsschutz, der gegen diesen Treffer gilt.
  final int rs;

  /// Neue Wunden durch diesen Treffer.
  final int wunden;

  /// Schadenspunkte nach Abzug des Rüstungsschutzes.
  int get sp => berechneSchadenspunkte(tp: tp, rs: rs);
}

/// Vorgeschlagene Wunden (0 oder 1) eines Treffers mit [tp] und [sp].
///
/// Eine Wunde entsteht bei mehr SP als KO, mit [leichterVerwundend]
/// (Gezielter Stich, Geschosse mit *) schon bei mehr als KO/2. Ohne
/// eingetragene KO zählt mehr als 1/3 der LeP bzw. mehr TP als 1/5 der LeP.
int schlageBegleiterWundenVor(
  HeroCompanion c, {
  required int tp,
  required int sp,
  required bool leichterVerwundend,
}) {
  if (sp <= 0) return 0;
  final ko = begleiterWirksamerWert(c, 'ko') ?? 0;
  if (ko > 0) {
    return sp > (leichterVerwundend ? halbiertAufgerundet(ko) : ko) ? 1 : 0;
  }
  final lep = begleiterPoolMaximum(c, BegleiterPool.lep);
  if (lep <= 0) return 0;
  return (leichterVerwundend ? tp * 5 > lep : sp * 3 > lep) ? 1 : 0;
}

/// Bucht [schaden] auf LeP und Wunden des Begleiters [c] in [state].
///
/// Gerechnet wird vom gespeicherten Wert; andere Felder bleiben unberührt.
HeroState wendeBegleiterSchadenAn(
  HeroState state,
  HeroCompanion c,
  BegleiterSchaden schaden,
) {
  final mitLep = mitBegleiterPool(
    state,
    c,
    BegleiterPool.lep,
    begleiterPoolSchritt(
      BegleiterPool.lep,
      begleiterPoolMaximum(c, BegleiterPool.lep),
      -schaden.sp,
    ),
  );
  return mitBegleiterWundenSchritt(mitLep, c.id, schaden.wunden);
}

/// Folgen von Wunden und niedrigen LeP eines Begleiters.
class BegleiterAbzuege {
  /// Hält die Abzüge als Beträge (0 = keiner) und ihre Begründung.
  const BegleiterAbzuege({this.atPa = 0, this.ini = 0, this.text});

  /// Abzug auf AT und PA.
  final int atPa;

  /// Abzug auf die Initiative.
  final int ini;

  /// Anzeigetext mit Gründen und Hinweis; `null` ohne Folgen.
  final String? text;
}

/// Leitet die Abzüge des Begleiters [c] aus seinem Zustand ab.
///
/// Je Wunde AT, PA und INI −2; unter der Hälfte der LeP AT/PA −1, unter einem
/// Drittel stattdessen −2 und Fluchtneigung; bei 0 LeP ist das Tier tot.
BegleiterAbzuege begleiterAbzuege(HeroCompanion c, BegleiterZustand? zustand) {
  final wunden = begleiterWunden(zustand);
  final maximum = begleiterPoolMaximum(c, BegleiterPool.lep);
  final lep = begleiterAktuellerPoolAus(c, zustand, BegleiterPool.lep);
  if (maximum > 0 && lep <= 0) {
    return const BegleiterAbzuege(
      text: 'Keine LeP mehr: Das Tier bricht zusammen und stirbt (ZBA S. 11).',
    );
  }
  final drittel = maximum > 0 && lep * 3 < maximum;
  final haelfte = maximum > 0 && lep * 2 < maximum;
  final atPa =
      wunden * 2 +
      (drittel
          ? 2
          : haelfte
          ? 1
          : 0);
  if (atPa == 0) return const BegleiterAbzuege();
  final ini = wunden * 2;
  final gruende = [
    if (wunden > 0) wundenText(wunden),
    if (drittel)
      'LeP unter einem Drittel'
    else if (haelfte)
      'LeP unter der Hälfte',
  ].join(', ');
  return BegleiterAbzuege(
    atPa: atPa,
    ini: ini,
    text: [
      'AT/PA ${mitVorzeichen(-atPa)}',
      if (ini > 0) ' · INI ${mitVorzeichen(-ini)}',
      ' ($gruende)',
      if (drittel) '. Das Tier will fliehen.',
    ].join(),
  );
}
