import 'package:flutter/material.dart';
import 'package:dsa_heldenverwaltung/domain/wund_zustand.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_ablauf_rules.dart';
import 'package:dsa_heldenverwaltung/state/hero_computed_snapshot.dart';
import 'package:dsa_heldenverwaltung/ui2/foundation/karto_spacing.dart';
import 'package:dsa_heldenverwaltung/ui2/spielen/karto_abschnitt.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_tokens.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_typography.dart';
import 'package:dsa_heldenverwaltung/ui2/widgets/karto_flaeche.dart';

/// Zeigt kompakte Ressourcen und vorhandene Wunden vor den Zustandskontrollen.
class GefechtVitalwerte extends StatelessWidget {
  /// Die Heldenidentität erhält die Expansion unabhängig von Ressourcenständen.
  const GefechtVitalwerte({
    super.key,
    required this.heroId,
    required this.werte,
    required this.child,
    this.aktionen,
    this.haltung,
  });

  /// Schnellzugriffe in der Überschrift, auch bei eingeklappter Kachel.
  final Widget? aktionen;

  /// Haltungswahl in der Zeile unter dem Titel, auch eingeklappt bedienbar.
  final Widget? haltung;

  /// Stabile Identität für den lokalen Aufklappzustand der Karte.
  final String heroId;

  /// Liefert gespeicherte Ressourcen, tatsächliche Wunden und berechnete Maxima.
  final HeroComputedSnapshot werte;

  /// Bestehende Ressourcen-, Schadens-, Wunden- und Effektbedienung.
  final Widget child;

  /// Verbindet die knappe Übersicht mit den vorhandenen Fachkontrollen.
  @override
  Widget build(BuildContext context) {
    final state = werte.state;
    final maxima = werte.derivedStats;
    final wunden = state.wpiZustand.wundenProZone;
    final karto = context.karto;
    final texte = Theme.of(context).textTheme;
    return KartoFlaeche(
      // Leere Steuerung: eingebettete Bestandsabschnitte bleiben schlicht und
      // erben nicht die Heldenbogen-Fassung der Gefechtsspalte.
      child: KartoKachelSteuerung(
        kennung: '',
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          // Eine manuelle Entscheidung bleibt auch nach Heilung oder Schaden gültig.
          key: PageStorageKey<String>('gefecht-vitalwerte-$heroId'),
          title: Row(
            children: [
              Icon(
                Icons.favorite_outline,
                size: 21,
                color: karto.lebensenergie,
              ),
              const SizedBox(width: Abstand.normal),
              Expanded(
                child: Text(
                  'Vitalwerte',
                  style: texte.abschnitt.copyWith(
                    fontSize: 20,
                    letterSpacing: 0,
                  ),
                ),
              ),
              ?aktionen,
            ],
          ),
          subtitle: Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'LeP ${state.currentLep} / ${maxima.maxLep}',
                style: texte.wert.copyWith(color: karto.lebensenergie),
              ),
              if (werte.resourceActivation.magic.isEnabled)
                Text(
                  'AsP ${state.currentAsp} / ${maxima.maxAsp}',
                  style: texte.wert.copyWith(color: karto.astralenergie),
                ),
              for (final zone in WundZone.values)
                if ((wunden[zone] ?? 0) > 0)
                  Text(
                    '${wundZoneLabel[zone]}: ${wunden[zone]} '
                    '${wunden[zone] == 1 ? 'Wunde' : 'Wunden'}',
                  ),
              ?haltung,
            ],
          ),
          initiallyExpanded: gefechtDurchhaltenOeffnen(
            wundAbzuege: werte.wundEffekte.hatAbzuege,
            lep: state.currentLep,
            maxLep: maxima.maxLep,
          ),
          childrenPadding: const EdgeInsets.all(12),
          // Eigener Speicher: Scrollables im Inhalt erben sonst den Schlüssel der
          // Kachel und lesen deren bool als Scroll-Offset (TypeError).
          children: [PageStorage(bucket: PageStorageBucket(), child: child)],
        ),
      ),
    );
  }
}
