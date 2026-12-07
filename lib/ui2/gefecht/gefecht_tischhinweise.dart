import 'package:flutter/material.dart';

import 'package:dsa_heldenverwaltung/rules/derived/gefecht_tischhinweise_rules.dart';
import 'package:dsa_heldenverwaltung/ui2/foundation/karto_spacing.dart';
import 'package:dsa_heldenverwaltung/ui2/spielen/karto_abschnitt.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_tokens.dart';
import 'package:dsa_heldenverwaltung/ui2/theme/karto_typography.dart';
import 'package:dsa_heldenverwaltung/ui2/widgets/karto_ornamente.dart';

/// Epische Kampfbox: Vorteile des epischen Status, der Haupteigenschaften
/// und aktive Kampfstile, die am Spieltisch angewandt werden.
///
/// Rechnet nichts; die Einträge liefert `gefechtsTischhinweise`. Ohne
/// epischen Eintrag (nur Kampfstil) heißt die Box „Kampfstil“.
class GefechtEpischeKampfbox extends StatelessWidget {
  /// Zeigt Hinweise der Quellen `episch` und `kampfstil`.
  const GefechtEpischeKampfbox({super.key, required this.hinweise});

  /// Epische und Kampfstil-Hinweise; leer blendet die Box aus.
  final List<GefechtTischhinweis> hinweise;

  @override
  Widget build(BuildContext context) {
    if (hinweise.isEmpty) return const SizedBox.shrink();
    final episch = hinweise.any((h) => h.quelle == GefechtHinweisQuelle.episch);
    return _Einklappbar(
      kennung: 'gefecht-epischer-kampf',
      builder: (eingeklappt) => KartoAbschnitt(
        key: const ValueKey('gefecht-epische-kampfbox'),
        titel: episch ? 'Epischer Kampf' : 'Kampfstil',
        hinweis: eingeklappt
            ? hinweise.length == 1
                  ? '1 Hinweis am Spieltisch'
                  : '${hinweise.length} Hinweise am Spieltisch'
            : 'Am Spieltisch anwenden',
        titelMotiv: const KartoStern(groesse: 18),
        akzent: KartoAkzent.messing,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final h in hinweise) _HinweisZeile(hinweis: h)],
        ),
      ),
    );
  }
}

// Eigene Kachelsteuerung mit Einklappknopf; überdeckt die der Gefechtsspalte.
class _Einklappbar extends StatefulWidget {
  const _Einklappbar({required this.kennung, required this.builder});

  final String kennung;
  final Widget Function(bool eingeklappt) builder;

  @override
  State<_Einklappbar> createState() => _EinklappbarState();
}

class _EinklappbarState extends State<_Einklappbar> {
  // Gerätelokal und flüchtig wie die Vitalwerte: PageStorage hält den Stand
  // über Neuaufbauten der Ansicht.
  bool get _eingeklappt =>
      PageStorage.maybeOf(context)
              ?.readState(context, identifier: widget.kennung)
          as bool? ??
      false;

  void _setze(bool wert) => setState(
    () =>
        PageStorage.maybeOf(context)
            ?.writeState(context, wert, identifier: widget.kennung),
  );

  @override
  Widget build(BuildContext context) {
    final eingeklappt = _eingeklappt;
    return KartoKachelSteuerung(
      kennung: widget.kennung,
      dicht: false,
      eingeklappt: eingeklappt,
      onEinklappen: _setze,
      child: widget.builder(eingeklappt),
    );
  }
}

/// „Am Spieltisch beachten“: Sonderfertigkeiten, Artefakte, Zauber und
/// Elixiere, deren Wirkung die App nicht in Zahlen fasst.
class GefechtTischhinweiskarte extends StatelessWidget {
  /// Zeigt alle nicht epischen Hinweise gruppiert nach Quelle.
  const GefechtTischhinweiskarte({super.key, required this.hinweise});

  /// Hinweise außer der Epik-Gruppe; leer blendet die Karte aus.
  final List<GefechtTischhinweis> hinweise;

  static const Map<GefechtHinweisQuelle, String> _gruppen = {
    GefechtHinweisQuelle.sonderfertigkeit: 'Sonderfertigkeiten',
    GefechtHinweisQuelle.merkmal: 'Vor- und Nachteile',
    GefechtHinweisQuelle.artefakt: 'Artefakte & Geweihtes',
    GefechtHinweisQuelle.zauber: 'Zauber',
    GefechtHinweisQuelle.elixier: 'Elixiere',
  };

  @override
  Widget build(BuildContext context) {
    if (hinweise.isEmpty) return const SizedBox.shrink();
    final karto = context.karto;
    final texte = Theme.of(context).textTheme;
    return _Einklappbar(
      kennung: 'gefecht-tischhinweise',
      builder: (eingeklappt) => KartoAbschnitt(
        key: const ValueKey('gefecht-tischhinweise'),
        titel: 'Am Spieltisch beachten',
        hinweis: eingeklappt
            ? hinweise.length == 1
                  ? '1 Wirkung ohne Rechnung'
                  : '${hinweise.length} Wirkungen ohne Rechnung'
            : 'Wirkt im Kampf, wird aber nicht gerechnet',
        symbol: Icons.menu_book_outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final gruppe in _gruppen.entries)
              if (hinweise.any((h) => h.quelle == gruppe.key)) ...[
                Padding(
                  padding: const EdgeInsets.only(
                    top: Abstand.knapp,
                    bottom: Abstand.eng,
                  ),
                  child: Text(
                    gruppe.value,
                    style: texte.legende.copyWith(color: karto.schriftLeise),
                  ),
                ),
                for (final h in hinweise.where((h) => h.quelle == gruppe.key))
                  _HinweisZeile(hinweis: h),
              ],
          ],
        ),
      ),
    );
  }
}

// Messingpunkt, Kennung als Etikett und der Hinweis als Fließtext; Tippen
// öffnet die gespeicherten Angaben.
class _HinweisZeile extends StatelessWidget {
  const _HinweisZeile({required this.hinweis});

  final GefechtTischhinweis hinweis;

  @override
  Widget build(BuildContext context) {
    final karto = context.karto;
    final texte = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Abstand.normal),
      child: InkWell(
        key: ValueKey(
          'gefecht-hinweis-${hinweis.quelle.name}-${hinweis.titel}',
        ),
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => _HinweisDialog(hinweis: hinweis),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                top: Abstand.knapp,
                right: Abstand.normal,
              ),
              child: Icon(Icons.circle, size: 5, color: karto.messing),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    if (hinweis.titel.isNotEmpty)
                      TextSpan(
                        text: '${hinweis.titel}  ',
                        style: texte.etikett.copyWith(
                          color: karto.schriftLeise,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    TextSpan(
                      text: hinweis.text,
                      style: texte.fliess.copyWith(color: karto.schrift),
                    ),
                  ],
                ),
              ),
            ),
            Icon(Icons.chevron_right, size: 16, color: karto.schriftLeise),
          ],
        ),
      ),
    );
  }
}

// Detailansicht eines Hinweises: Text und alle gespeicherten Angaben.
class _HinweisDialog extends StatelessWidget {
  const _HinweisDialog({required this.hinweis});

  final GefechtTischhinweis hinweis;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(hinweis.titel.isEmpty ? 'Hinweis' : hinweis.titel),
      content: SingleChildScrollView(
        child: SelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(hinweis.text),
              for (final a in hinweis.angaben) ...[
                const SizedBox(height: Abstand.normal),
                Text(a.label, style: texte.titleSmall),
                const SizedBox(height: Abstand.knapp),
                Text(a.wert),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Schließen'),
        ),
      ],
    );
  }
}
