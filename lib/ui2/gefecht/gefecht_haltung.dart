import 'package:flutter/material.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht.dart';

/// Haltung (stehend, kniend, liegend) als kompakte Auswahl im Vitalwerte-Kopf.
class GefechtHaltungswahl extends StatelessWidget {
  /// Schreibt nur über [onAendern]; gesperrt blendet die Auswahl nicht aus.
  const GefechtHaltungswahl({
    super.key,
    required this.zustand,
    required this.onAendern,
    required this.gesperrt,
  });
  final Gefechtszustand zustand;
  final ValueChanged<Gefechtszustand> onAendern;
  final bool gesperrt;

  static String _titel(Gefechtshaltung h) => switch (h) {
    Gefechtshaltung.stehend => 'Stehend',
    Gefechtshaltung.kniend => 'Kniend',
    Gefechtshaltung.liegend => 'Liegend',
  };

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return PopupMenuButton<Gefechtshaltung>(
      key: ValueKey('gefecht-haltung-${zustand.haltung.name}'),
      tooltip: 'Haltung wechseln',
      enabled: !gesperrt,
      initialValue: zustand.haltung,
      onSelected: (h) => onAendern(zustand.copyWith(haltung: h)),
      itemBuilder: (context) => [
        for (final h in Gefechtshaltung.values)
          PopupMenuItem(value: h, child: Text(_titel(h))),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              'Haltung: ${_titel(zustand.haltung)}',
              style: texte.labelLarge,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.arrow_drop_down, size: 20),
        ],
      ),
    );
  }
}
