import 'package:flutter/material.dart';
import 'package:dsa_heldenverwaltung/domain/gefecht.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_orientieren_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_kontext_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_vorgaben_rules.dart';
import 'package:dsa_heldenverwaltung/ui2/foundation/karto_spacing.dart';
import 'package:dsa_heldenverwaltung/ui2/widgets/karto_flaeche.dart';

/// Kompakte Begegnungsleiste: Gegnerzahl, Distanzklasse, Kontakt und Korrektur.
///
/// Nächste Runde steht in der Kampfwerteleiste, die Ansage im Angriff und die
/// Haltung bei den Vitalwerten. Die Elemente umbrechen nur bei Platzmangel.
class GefechtRundenleiste extends StatelessWidget {
  /// Bekommt nur bereits berechnete Werte und geprüfte Änderungswege.
  const GefechtRundenleiste({
    super.key,
    required this.zustand,
    required this.werte,
    required this.onAendern,
    required this.gesperrt,
    required this.onAktion,
    this.eingebettet = false,
  });
  final Gefechtszustand zustand;
  final Gefechtswerte werte;
  final ValueChanged<Gefechtszustand> onAendern;
  final bool gesperrt;
  final Future<void> Function(Future<void> Function()) onAktion;

  /// Im Rundenfokus teilen sich die Eingaben dessen Fläche und Innenabstand.
  final bool eingebettet;

  @override
  Widget build(BuildContext context) {
    final s = zustand;
    final eingaben = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 95,
              // Bindungen der Gegnerliste ersetzen die manuelle Zahl.
              child: DropdownButtonFormField<int>(
                isExpanded: true,
                isDense: true,
                key: ValueKey('${s.gegner}:${s.gebundeneGegner}'),
                initialValue: (s.gebundeneGegner ?? s.gegner).clamp(1, 6),
                decoration: InputDecoration(
                  labelText: s.gebundeneGegner == null
                      ? 'Gegner'
                      : 'Gegner (Liste)',
                ),
                items: [
                  for (final n in [1, 2, 3, 4, 5, 6])
                    DropdownMenuItem(
                      value: n,
                      child: Text(n == 6 ? '6+' : '$n'),
                    ),
                ],
                onChanged: gesperrt || s.gebundeneGegner != null
                    ? null
                    : (n) => onAendern(s.copyWith(gegner: n)),
              ),
            ),
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                isDense: true,
                key: ValueKey(s.dk),
                initialValue: s.dk,
                decoration: const InputDecoration(labelText: 'Distanzklasse'),
                hint: const Text('?'),
                items: [
                  for (final dk in ['H', 'N', 'S', 'P'])
                    DropdownMenuItem(
                      value: dk,
                      child: Text(gefechtsDistanzname(dk)),
                    ),
                ],
                onChanged: gesperrt
                    ? null
                    : (dk) => onAendern(s.copyWith(dk: dk)),
              ),
            ),
            TextButton(
              onPressed: gesperrt
                  ? null
                  : () => onAktion(() => _kontakt(context)),
              child: Text(
                zustand.kontext.kontakt.isEmpty
                    ? 'Gegnerkontakt'
                    : zustand.kontext.kontakt,
              ),
            ),
            TextButton(
              onPressed: gesperrt
                  ? null
                  : () => onAktion(() => _korrigieren(context)),
              child: const Text('Manuelle Korrektur'),
            ),
          ],
        ),
        if (s.fixierterIniBonus != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'INI-Bonus dieser Runde fixiert: +${s.fixierterIniBonus}',
            ),
          ),
      ],
    );
    if (eingebettet) return eingaben;
    return KartoFlaeche(
      innen: const EdgeInsets.symmetric(
        horizontal: Abstand.weit,
        vertical: Abstand.normal,
      ),
      child: eingaben,
    );
  }

  // Die Korrektur ist bewusst getrennt von der verbindlichen Ansage.
  Future<void> _kontakt(BuildContext context) async {
    final text = TextEditingController(text: zustand.kontext.kontakt);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aktiver Gegnerkontakt'),
        content: TextField(
          controller: text,
          decoration: const InputDecoration(labelText: 'Name / Beschreibung'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, text.text),
            child: const Text('Kontakt wechseln'),
          ),
        ],
      ),
    );
    if (name != null && name.trim() != zustand.kontext.kontakt) {
      onAendern(
        wechsleGefechtskontakt(
          zustand,
          name,
          startDk: gefechtsStartDk(werte.waffenDk, fernkampf: werte.fernkampf),
        ),
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    text.dispose();
  }

  // Die Korrektur ist bewusst getrennt von der verbindlichen Ansage.
  Future<void> _korrigieren(BuildContext context) async {
    final verlust = TextEditingController(
      text: '${zustand.ungeklaerterIniVerlust}',
    );
    final wurf = TextEditingController(text: '${zustand.iniWurf}');
    var u = zustand.umwandlung;
    var art = IniVerlustart.ungeklaert;
    final neu = await showDialog<Gefechtszustand>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Manuelle Korrektur'),
          // Schmale Telefone: lange Auswahltexte kürzen, Inhalt scrollt.
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Korrigiert eine Fehleingabe; ersetzt keine zulässige neue Ansage.',
                ),
                Text(
                  'Kampfverluste: ${zustand.iniVerlust}; geschützt: ${zustand.geschuetzterIniVerlust}',
                ),
                DropdownButton<IniVerlustart>(
                  value: art,
                  isExpanded: true,
                  items: [
                    for (final a in IniVerlustart.values)
                      DropdownMenuItem(
                        value: a,
                        child: Text(switch (a) {
                          IniVerlustart.kampf => 'Kampfverlust (rückgewinnbar)',
                          IniVerlustart.geschuetzt => 'Geschützter Verlust',
                          IniVerlustart.ungeklaert => 'Ungeklärter Verlust',
                        }),
                      ),
                  ],
                  onChanged: (v) => setState(() {
                    art = v!;
                  }),
                ),
                TextField(
                  controller: wurf,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'INI-Wurf einschließlich Orientierungsbonus',
                  ),
                ),
                TextField(
                  controller: verlust,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'INI-Verlust'),
                ),
                DropdownButton<Gefechtsumwandlung>(
                  value: u,
                  isExpanded: true,
                  items: [
                    for (final v in Gefechtsumwandlung.values)
                      DropdownMenuItem(
                        value: v,
                        child: Text(switch (v) {
                          Gefechtsumwandlung.normal => 'AT + PA',
                          Gefechtsumwandlung.zweiteAttacke => '2 AT',
                          Gefechtsumwandlung.zweiteParade => '2 PA',
                        }),
                      ),
                  ],
                  onChanged: (v) => setState(() {
                    u = v!;
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () {
                final n = int.tryParse(verlust.text);
                final iw = int.tryParse(wurf.text);
                if (n != null && n >= 0 && iw != null && iw >= 0) {
                  Navigator.pop(
                    context,
                    korrigiereIniVerlust(
                      zustand,
                      n,
                      art,
                    ).copyWith(umwandlung: u, iniWurf: iw),
                  );
                }
              },
              child: const Text('Korrektur übernehmen'),
            ),
          ],
        ),
      ),
    );
    // Erst nach dem Ende der Dialoganimation werden die Controller freigegeben.
    if (neu != null) onAendern(neu);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    verlust.dispose();
    wurf.dispose();
  }
}
