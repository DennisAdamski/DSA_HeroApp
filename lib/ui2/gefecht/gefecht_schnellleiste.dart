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
/// Die häufigsten Handlungen bleiben unabhängig von der Scrollposition mit
/// einem Tipp erreichbar. Gesperrte Einträge sind deaktiviert; ihre Gründe
/// nennt der gleichnamige Knopf im jeweiligen Abschnitt.
class GefechtSchnellleiste extends StatelessWidget {
  /// Zeigt die [aktionen] gleich breit nebeneinander.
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

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final leiste = Material(
      elevation: fixiert ? 3 : 0,
      color: fixiert ? context.karto.feld : Colors.transparent,
      child: SafeArea(
        top: false,
        bottom: fixiert,
        left: fixiert,
        right: fixiert,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              for (final (index, a) in aktionen.indexed)
                Expanded(
                  child: TextButton(
                    key: a.schluessel == null
                        ? null
                        : ValueKey<String>(a.schluessel!),
                    onPressed: a.pruefung?.status == Gefechtsfreigabe.gesperrt
                        ? null
                        : a.onPressed,
                    onLongPress: a.onLangDruck,
                    style: TextButton.styleFrom(
                      backgroundColor:
                          !fixiert &&
                              index == 0 &&
                              a.pruefung?.status == Gefechtsfreigabe.bereit
                          ? context.karto.meer.withValues(alpha: 0.12)
                          : null,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                    child: Column(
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
    if (fixiert) return leiste;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: leiste,
      ),
    );
  }
}
