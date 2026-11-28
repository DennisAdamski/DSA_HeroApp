import 'package:flutter/material.dart';

import 'package:dsa_heldenverwaltung/rules/derived/combat_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/grossmeister_rules.dart';
import 'package:dsa_heldenverwaltung/ui/screens/hero_combat/weapon_editor/weapon_editor_section_card.dart';
import 'package:dsa_heldenverwaltung/ui/screens/hero_combat/weapon_editor/weapon_readonly_field.dart';

/// Zeigt im Waffen-Editor die Boni aus Waffenmeister und Waffen-Großmeister,
/// die für den aktuellen Entwurf greifen.
///
/// Rechnet nichts: Zahlen und Wirkungen stammen aus der Kampfvorschau, in
/// deren Endwerte (AT, PA, INI, TP) sie bereits eingerechnet sind. Ohne
/// passende Meisterschaft bleibt die Sektion leer.
class WeaponMeisterschaftSection extends StatelessWidget {
  /// Erstellt die read-only Meisterschafts-Sektion des Waffen-Editors.
  const WeaponMeisterschaftSection({super.key, required this.preview});

  final CombatPreviewStats preview;

  @override
  Widget build(BuildContext context) {
    final m = preview.meisterschaft;
    if (!m.sichtbar) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final gross = m.grossmeisterName.isNotEmpty;
    final pool = m.poolPunkte;
    final tpKkBasis = preview.waffenmeisterTpKkBaseReduction;
    final tpKkSchwelle = preview.waffenmeisterTpKkThresholdReduction;

    final felder = <Widget>[
      if (preview.waffenmeisterAtBonus != 0)
        WeaponReadOnlyField(
          label: 'AT-WM',
          value: _vorzeichen(preview.waffenmeisterAtBonus),
          keyName: 'combat-weapon-form-meister-at',
        ),
      if (!preview.isRangedWeapon && preview.waffenmeisterPaBonus != 0)
        WeaponReadOnlyField(
          label: 'PA-WM',
          value: _vorzeichen(preview.waffenmeisterPaBonus),
          keyName: 'combat-weapon-form-meister-pa',
        ),
      if (preview.waffenmeisterIniBonus != 0)
        WeaponReadOnlyField(
          label: 'INI',
          value: _vorzeichen(preview.waffenmeisterIniBonus),
          keyName: 'combat-weapon-form-meister-ini',
        ),
      if (preview.usesTpKkThreshold && (tpKkBasis != 0 || tpKkSchwelle != 0))
        WeaponReadOnlyField(
          label: 'TP/KK',
          value: '${_vorzeichen(tpKkBasis)}/${_vorzeichen(tpKkSchwelle)}',
          keyName: 'combat-weapon-form-meister-tpkk',
        ),
      if (preview.isRangedWeapon && preview.waffenmeisterReloadTimeHalved)
        const WeaponReadOnlyField(
          label: 'Ladezeit',
          value: 'halbiert',
          keyName: 'combat-weapon-form-meister-ladezeit',
        ),
    ];

    Widget liste(String titel, List<String> eintraege, String keyName) =>
        Padding(
          key: ValueKey<String>(keyName),
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titel, style: theme.textTheme.titleSmall),
              for (final eintrag in eintraege)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('• $eintrag'),
                ),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: WeaponEditorSectionCard(
        key: const ValueKey<String>('combat-weapon-form-meisterschaft'),
        title: gross ? 'Großmeister' : 'Waffenmeister',
        subtitle: [
          if (gross) m.grossmeisterName,
          if (m.waffenmeisterName.isNotEmpty) m.waffenmeisterName,
        ].join(' · '),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (felder.isNotEmpty)
              Wrap(spacing: 10, runSpacing: 10, children: felder),
            if (pool != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Säbel-Pool: $pool Punkte je KR, frei verteilbar auf '
                  '${saebelPoolManoever.join(', ')}',
                  key: const ValueKey<String>(
                    'combat-weapon-form-meister-pool',
                  ),
                ),
              ),
            if (gross && m.grossmeisterWirkungen.isNotEmpty)
              liste(
                'Großmeister',
                m.grossmeisterWirkungen,
                'combat-weapon-form-meister-gross-wirkungen',
              ),
            if (m.waffenmeisterWirkungen.isNotEmpty)
              liste(
                gross ? 'Waffenmeister' : 'Wirkungen',
                m.waffenmeisterWirkungen,
                'combat-weapon-form-meister-wm-wirkungen',
              ),
            if (m.hinweise.isNotEmpty)
              liste(
                'Am Spieltisch',
                m.hinweise,
                'combat-weapon-form-meister-hinweise',
              ),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Die Boni wirken auf die Basiswerte und kommen zu den '
                'Modifikatoren der Waffe hinzu. Die Vorschau unten enthält '
                'sie bereits; die Felder oben zeigen die Werte der Waffe '
                'ohne Meisterschaft.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _vorzeichen(int wert) {
  if (wert > 0) return '+$wert';
  if (wert < 0) return '−${wert.abs()}';
  return '±0';
}
