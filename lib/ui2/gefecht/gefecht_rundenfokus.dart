import 'package:flutter/material.dart';

import 'package:dsa_heldenverwaltung/domain/gefecht.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_angriff_rules.dart';
import 'package:dsa_heldenverwaltung/ui2/foundation/karto_spacing.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_tokens.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_typography.dart';
import 'package:dsa_heldenverwaltung/ui2/widgets/karto_flaeche.dart';

/// Beschriftet den tatsächlich ausstehenden Schritt einer laufenden Sitzung.
String? gefechtsOffenerSchritt(Gefechtszustand zustand) {
  if (zustand.handlung case final handlung?) return handlung.titel;
  final ergebnis = zustand.angriffsergebnisse.firstOrNull;
  if (ergebnis == null) return null;
  if (ergebnis.gewuerfelteTp != null) return 'Treffer klären';
  if (gefechtsSchadenFuerAngriff(ergebnis) != null) {
    return 'Gegnerische Abwehr klären';
  }
  return 'Manöverfolge klären';
}

/// Hebt Rundenstand, nächsten Schritt und verfügbare Aktionen hervor.
class GefechtRundenfokus extends StatelessWidget {
  /// Nimmt fertige Werte und dieselben Aktionen wie die Gefechtsabschnitte auf.
  const GefechtRundenfokus({
    super.key,
    required this.runde,
    required this.kontext,
    required this.vitalstand,
    required this.aktionen,
    this.schritt,
    this.schnellaktionen,
  });

  final int runde;
  final String kontext;
  final String vitalstand;
  final String aktionen;
  final Widget? schritt;
  final Widget? schnellaktionen;

  @override
  Widget build(BuildContext context) {
    final karto = context.karto;
    final texte = Theme.of(context).textTheme;
    final stand = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Abstand.normal,
          runSpacing: Abstand.eng,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(Icons.timelapse_outlined, color: karto.messing, size: 22),
            Semantics(
              header: true,
              child: Text('Runde $runde', style: texte.titel),
            ),
            Text(vitalstand, style: texte.labelMedium),
          ],
        ),
        const SizedBox(height: Abstand.normal),
        Text(kontext, style: texte.bodyMedium),
        Text(aktionen, style: texte.labelMedium),
      ],
    );
    return KartoFlaeche(
      key: const ValueKey('gefecht-rundenfokus'),
      toenung: karto.messing.withValues(alpha: 0.08),
      innen: const EdgeInsets.all(Abstand.weit),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bedienung = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?schritt,
              if (schritt != null && schnellaktionen != null)
                const Divider(height: Abstand.block),
              ?schnellaktionen,
            ],
          );
          if (constraints.maxWidth >= Breite.gross &&
              (schritt != null || schnellaktionen != null)) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: stand),
                const SizedBox(width: Abstand.bahn),
                Expanded(flex: 2, child: bedienung),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              stand,
              if (schritt != null || schnellaktionen != null)
                const SizedBox(height: Abstand.normal),
              bedienung,
            ],
          );
        },
      ),
    );
  }
}
