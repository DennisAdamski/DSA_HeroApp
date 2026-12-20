import 'package:flutter/material.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_freigabe_rules.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_tokens.dart';

/// Ein Eintrag der Schnellleiste mit derselben Prüfung wie der Aktionsknopf.
class GefechtSchnellaktion {
  /// [pruefung] `null` bedeutet: ohne Regelprüfung (etwa Rundenwechsel).
  const GefechtSchnellaktion({
    required this.titel,
    required this.symbol,
    required this.onPressed,
    this.pruefung,
    this.schluessel,
    this.onLangDruck,
  });
  final String titel;
  final IconData symbol;
  final VoidCallback? onPressed;

  /// Langer Druck zeigt den Rechenweg des zugehörigen Kampfwerts.
  final VoidCallback? onLangDruck;
  final Gefechtspruefung? pruefung;

  /// Stabiler Schlüssel für Tests und Fokus.
  final String? schluessel;
}

/// Schnellaktionen im Rundenfokus oder am unteren Rand der schmalen Ansicht.
///
/// Am Handy bleibt die Leiste beim Scrollen sichtbar. Breit nehmen die
/// Textknöpfe im Rundenstand nur so viel Platz ein, wie ihre Labels brauchen.
class GefechtSchnellleiste extends StatelessWidget {
  /// Zeigt [aktionen] als feste Leiste oder kompakte Gruppe im Rundenstand.
  const GefechtSchnellleiste({
    super.key,
    required this.aktionen,
    this.fixiert = true,
  });

  /// Einträge von links nach rechts.
  final List<GefechtSchnellaktion> aktionen;

  /// Eine angeheftete Leiste schützt die Aktionen vor dem Systemrand.
  final bool fixiert;

  // Zielwert nur bei bereiter Aktion; sonst derselbe Status wie am Knopf.
  static String? _unterzeile(Gefechtspruefung? p) => switch (p?.status) {
    Gefechtsfreigabe.bereit => p!.zielwert?.toString(),
    Gefechtsfreigabe.pruefen => gefechtsKnopfstatus(p!),
    _ => null,
  };

  // Beide Anordnungen verwenden dieselben Freigaben und Rechenwege.
  Widget _knopf(GefechtSchnellaktion aktion, Widget inhalt) => TextButton(
    key: aktion.schluessel == null
        ? null
        : ValueKey<String>(aktion.schluessel!),
    onPressed: aktion.pruefung?.status == Gefechtsfreigabe.gesperrt
        ? null
        : aktion.onPressed,
    onLongPress: aktion.onLangDruck,
    style: TextButton.styleFrom(
      padding: fixiert
          ? const EdgeInsets.symmetric(vertical: 6)
          : const EdgeInsets.symmetric(horizontal: 8),
    ),
    child: inhalt,
  );

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    if (!fixiert) {
      return Wrap(
        children: [
          for (final aktion in aktionen)
            if (aktion.pruefung case final pruefung?
                when pruefung.status == Gefechtsfreigabe.pruefen)
              Tooltip(
                message: gefechtsKnopfstatus(pruefung),
                child: _knopf(aktion, Text(aktion.titel)),
              )
            else
              _knopf(
                aktion,
                Text([aktion.titel, ?_unterzeile(aktion.pruefung)].join(' ')),
              ),
        ],
      );
    }
    return Material(
      elevation: 3,
      color: context.karto.feld,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              for (final a in aktionen)
                Expanded(
                  child: _knopf(
                    a,
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(a.symbol),
                        Text(
                          a.titel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: texte.labelSmall,
                        ),
                        if (_unterzeile(a.pruefung) case final zeile?)
                          Text(
                            zeile,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: texte.labelSmall,
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
