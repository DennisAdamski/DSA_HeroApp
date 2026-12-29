import 'package:dsa_heldenverwaltung/domain/begleiter_zustand.dart';
import 'package:dsa_heldenverwaltung/domain/hero_companion.dart';
import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_gefecht_probe_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_kampfprofil_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_schaden_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/schaden_ruecknahme_rules.dart';
import 'package:flutter_test/flutter_test.dart';

// Schaden und Wunden der Tiere nach ZBA S. 11.
void main() {
  const pferd = HeroCompanion(
    id: 'p',
    name: 'Rosse',
    typ: BegleiterTyp.reittier,
    ko: 19,
    maxLep: 60,
    angriffe: [HeroCompanionAttack(id: 't', name: 'Tritt', at: 11, pa: 7)],
  );
  const ohneKo = HeroCompanion(id: 'k', name: 'Kater', maxLep: 15);

  int vorschlag(HeroCompanion c, int tp, {int rs = 0, bool leicht = false}) =>
      schlageBegleiterWundenVor(
        c,
        tp: tp,
        sp: BegleiterSchaden(tp: tp, rs: rs, wunden: 0).sp,
        leichterVerwundend: leicht,
      );

  test('Wunde erst bei mehr SP als KO, leichter bei mehr als KO/2', () {
    expect(vorschlag(pferd, 19), 0);
    expect(vorschlag(pferd, 20), 1);
    expect(vorschlag(pferd, 20, rs: 1), 0);
    expect(vorschlag(pferd, 10, leicht: true), 0);
    expect(vorschlag(pferd, 11, leicht: true), 1);
  });

  test('ohne KO zählen ein Drittel der LeP bzw. ein Fünftel als TP', () {
    expect(vorschlag(ohneKo, 5), 0);
    expect(vorschlag(ohneKo, 6), 1);
    expect(vorschlag(ohneKo, 3, leicht: true), 0);
    expect(vorschlag(ohneKo, 4, leicht: true), 1);
    expect(vorschlag(ohneKo, 4, rs: 4, leicht: true), 0);
  });

  test('Buchung zählt vom gespeicherten Wert und lässt den Helden stehen', () {
    final vorher =
        const HeroState(
          currentLep: 30,
          currentAsp: 0,
          currentKap: 0,
          currentAu: 30,
        ).copyWith(
          begleiterZustaende: const {
            'p': BegleiterZustand(currentLep: 50, currentAup: 7, wunden: 1),
          },
        );
    final nachher = wendeBegleiterSchadenAn(
      vorher,
      pferd,
      const BegleiterSchaden(tp: 22, rs: 2, wunden: 1),
    );
    expect(
      nachher.begleiterZustaende['p'],
      const BegleiterZustand(currentLep: 30, currentAup: 7, wunden: 2),
    );
    expect(nachher.currentLep, 30);
    expect(nachher.buchungen, isEmpty);
    expect(
      identical(
        wendeBegleiterSchadenAn(
          vorher,
          pferd,
          const BegleiterSchaden(tp: 1, rs: 2, wunden: 0),
        ),
        vorher,
      ),
      isTrue,
    );
  });

  group('Rücknahme', () {
    const start = HeroState(
      currentLep: 30,
      currentAsp: 0,
      currentKap: 0,
      currentAu: 30,
    );
    final getroffen = bucheBegleiterSchaden(
      start,
      pferd,
      const BegleiterSchaden(tp: 22, rs: 2, wunden: 1),
      id: 't',
      zeitpunkt: DateTime.utc(2026, 12, 29),
    );

    HeroState zurueck(HeroState s) {
      final pruefung = planeSchadensRuecknahme(s, 't', begleiter: [pferd]);
      return wendeSchadensRuecknahmeAn(
        s,
        (pruefung as RuecknahmeMoeglich).plan,
        gegenbuchungId: 'g',
        zeitpunkt: DateTime.utc(2026, 12, 29),
      );
    }

    test('stellt LeP und Wunden her, der Held bleibt unberührt', () {
      final nachher = zurueck(getroffen);
      expect(nachher.begleiterZustaende, isEmpty);
      expect(nachher.currentLep, 30);
      expect(
        schadensBuchungsStatus(nachher, 't'),
        SchadensBuchungsStatus.zurueckgenommen,
      );
    });

    test('nach Heilung nur bis zum Maximum und ohne fremde Wunden', () {
      final geheilt = getroffen.withBegleiterZustand(
        'p',
        const BegleiterZustand(currentLep: 55),
      );
      expect(zurueck(geheilt).begleiterZustaende, isEmpty);
    });

    test('ohne den Begleiter gesperrt', () {
      final pruefung = planeSchadensRuecknahme(
        getroffen,
        't',
        begleiter: const [],
      );
      expect(
        (pruefung as RuecknahmeUnmoeglich).hindernis,
        RuecknahmeHindernis.begleiterFehlt,
      );
    });
  });

  test('Abzüge aus Wunden und den LeP-Stufen', () {
    (int, int) abzug({int? lep, int? wunden}) {
      final a = begleiterAbzuege(
        pferd,
        BegleiterZustand(currentLep: lep, wunden: wunden),
      );
      return (a.atPa, a.ini);
    }

    expect(abzug(), (0, 0));
    expect(abzug(lep: 30), (0, 0));
    expect(abzug(lep: 29), (1, 0));
    expect(abzug(lep: 20), (1, 0));
    expect(abzug(lep: 19), (2, 0));
    expect(abzug(lep: 19, wunden: 2), (6, 4));
    expect(begleiterAbzuege(pferd, null).text, isNull);
    expect(
      begleiterAbzuege(pferd, const BegleiterZustand(currentLep: 19)).text,
      contains('fliehen'),
    );
    expect(
      begleiterAbzuege(pferd, const BegleiterZustand(currentLep: 0)).text,
      contains('stirbt'),
    );
  });

  test('AT und PA tragen den Abzug als vorbelegten Modifikator', () {
    final p = begleiterKampfprofil(pferd);
    final abzuege = begleiterAbzuege(pferd, const BegleiterZustand(wunden: 1));
    final at = begleiterAngriffProbe(p, p.angriffe.single, abzuege: abzuege)!;
    final pa = begleiterParadeProbe(p, p.angriffe.single, abzuege: abzuege)!;
    expect(at.targets.single.value, 11);
    expect(at.initialSituationalModifier, -2);
    expect(pa.initialSituationalModifier, -2);
    expect(at.ruleHint, contains('1 Wunde'));
  });
}
