import 'package:flutter/material.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_rules.dart';

/// Verbindliche Umwandlungsansage (AT + PA, 2 AT, 2 PA) im Kopf des Angriffs.
class GefechtAnsage extends StatelessWidget {
  /// Bekommt nur bereits berechnete Werte und geprüfte Änderungswege.
  const GefechtAnsage({
    super.key,
    required this.zustand,
    required this.werte,
    required this.onAendern,
    required this.gesperrt,
    required this.onAktion,
  });
  final Gefechtszustand zustand;
  final Gefechtswerte werte;
  final ValueChanged<Gefechtszustand> onAendern;
  final bool gesperrt;
  final Future<void> Function(Future<void> Function()) onAktion;

  static String _titel(Gefechtsumwandlung u) => switch (u) {
    Gefechtsumwandlung.normal => 'AT + PA',
    Gefechtsumwandlung.zweiteAttacke => '2 AT',
    Gefechtsumwandlung.zweiteParade => '2 PA',
  };

  @override
  Widget build(BuildContext context) {
    final s = zustand;
    // FittedBox: auf dem schmalsten Telefon schrumpft die Ansage statt zu überlaufen.
    return Tooltip(
      message: 'Ansage',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SegmentedButton<Gefechtsumwandlung>(
          key: const ValueKey('gefecht-ansage'),
          showSelectedIcon: false,
          style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 10),
            ),
          ),
          segments: [
            for (final u in Gefechtsumwandlung.values)
              ButtonSegment(
                value: u,
                label: Text(_titel(u)),
                // Die getroffene Ansage bleibt markiert, auch wenn kein Wechsel mehr möglich ist.
                enabled:
                    u == s.umwandlung ||
                    gefechtUmwandlungMoeglich(s, u, werte: werte),
              ),
          ],
          selected: {s.umwandlung},
          onSelectionChanged: gesperrt
              ? null
              : (auswahl) => onAktion(() => _umwandeln(context, auswahl.first)),
        ),
      ),
    );
  }

  // Kampfgespür benötigt keinen pauschalen Zeitpunktdialog; andere Wege benennen ihn.
  Future<void> _umwandeln(BuildContext context, Gefechtsumwandlung u) async {
    final s = zustand;
    final unbenutzt =
        s.angriffeVerbraucht == 0 &&
        s.paradenVerbraucht == 0 &&
        s.freieVerbraucht == 0 &&
        s.zusatzVerbraucht == 0;
    final stil =
        werte.defensiverKampfstil &&
        u == Gefechtsumwandlung.zweiteParade &&
        unbenutzt;
    if (werte.kampfgespuer && !stil) {
      onAendern(wandleGefechtUm(s, u, werte: werte, rundenbeginn: false));
      return;
    }
    final rundenbeginn = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Umwandlung ansagen'),
        content: Text(
          stil
              ? 'Defensiver Kampfstil gilt nur bei Ansage zu Rundenbeginn. Eine spätere Umwandlung erhält keine Stil-Erleichterung.'
              : werte.aufmerksamkeit
              ? 'Aufmerksamkeit erlaubt die Ansage bis zur eigenen ersten INI-Phase. Der konkrete Zeitpunkt wird am Spieltisch geführt.'
              : 'Ohne Aufmerksamkeit oder Kampfgespür ist die Ansage nur zu Rundenbeginn zulässig.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Abbrechen'),
          ),
          if (unbenutzt)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                stil
                    ? 'Rundenbeginn · Defensiver Kampfstil'
                    : 'Zu Rundenbeginn',
              ),
            ),
          if (werte.kampfgespuer || werte.aufmerksamkeit)
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                werte.kampfgespuer
                    ? 'Spontan umwandeln'
                    : 'Vor eigener erster INI-Phase',
              ),
            ),
        ],
      ),
    );
    if (rundenbeginn != null) {
      onAendern(
        wandleGefechtUm(s, u, werte: werte, rundenbeginn: rundenbeginn),
      );
    }
  }
}
