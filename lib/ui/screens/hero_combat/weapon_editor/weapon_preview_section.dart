import 'package:flutter/material.dart';

import 'package:dsa_heldenverwaltung/rules/derived/combat_rules.dart';
import 'package:dsa_heldenverwaltung/ui/screens/hero_combat/weapon_editor/weapon_editor_section_card.dart';
import 'package:dsa_heldenverwaltung/ui/screens/hero_combat/weapon_editor/weapon_readonly_field.dart';

/// Zeigt die berechnete Kampfvorschau fuer den aktuellen Draft.
class WeaponPreviewSection extends StatelessWidget {
  /// Erstellt die read-only Vorschau-Sektion des Waffen-Editors.
  const WeaponPreviewSection({
    super.key,
    required this.preview,
    required this.breakFactor,
  });

  final CombatPreviewStats preview;

  /// Aktueller (wirksamer) Bruchfaktor der Waffe: Grund-BF samt Abnutzung im
  /// Spiel plus Verbesserung der Waffe. Steigt er, kann die Waffe brechen.
  final int breakFactor;

  @override
  Widget build(BuildContext context) {
    final tpKkDisplay = preview.usesTpKkThreshold
        ? preview.tpKk.toString()
        : '-';
    final geBaseDisplay = preview.usesTpKkThreshold
        ? preview.geBase.toString()
        : '-';
    final geThresholdDisplay = preview.usesTpKkThreshold
        ? preview.geThreshold.toString()
        : '-';
    final iniGeDisplay = preview.usesTpKkThreshold
        ? preview.iniGe.toString()
        : '-';
    return WeaponEditorSectionCard(
      title: 'Vorschau',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          WeaponReadOnlyField(
            label: 'AT',
            value: preview.at.toString(),
            keyName: 'combat-weapon-form-preview-at',
          ),
          WeaponReadOnlyField(
            label: 'PA',
            value: preview.isRangedWeapon
                ? '-'
                : preview.paMitIniParadeMod.toString(),
            keyName: 'combat-weapon-form-preview-pa',
          ),
          WeaponReadOnlyField(
            label: 'TP',
            value: preview.tpExpression,
            keyName: 'combat-weapon-form-preview-tp',
          ),
          WeaponReadOnlyField(
            label: 'INI',
            value: preview.kombinierteHeldenWaffenIni.toString(),
            keyName: 'combat-weapon-form-preview-ini',
          ),
          if (preview.isRangedWeapon)
            WeaponReadOnlyField(
              label: 'Ladezeit',
              value: preview.reloadTimeDisplay,
              keyName: 'combat-weapon-form-preview-reload-time',
            ),
          WeaponReadOnlyField(
            label: 'TP/KK',
            value: tpKkDisplay,
            keyName: 'combat-weapon-form-preview-tpkk',
          ),
          WeaponReadOnlyField(
            label: 'GE-Basis',
            value: geBaseDisplay,
            keyName: 'combat-weapon-form-preview-ge-base',
          ),
          WeaponReadOnlyField(
            label: 'GE-Schwelle',
            value: geThresholdDisplay,
            keyName: 'combat-weapon-form-preview-ge-threshold',
          ),
          WeaponReadOnlyField(
            label: 'INI/GE',
            value: iniGeDisplay,
            keyName: 'combat-weapon-form-preview-ini-ge',
          ),
          WeaponReadOnlyField(
            label: 'BF aktuell',
            value: breakFactor.toString(),
            keyName: 'combat-weapon-form-preview-bf',
          ),
          WeaponReadOnlyField(
            label: 'BE-Mod',
            value: preview.beMod.toString(),
            keyName: 'combat-weapon-form-preview-be-mod',
          ),
          WeaponReadOnlyField(
            label: 'eBE',
            value: preview.ebe.toString(),
            keyName: 'combat-weapon-form-preview-ebe',
          ),
        ],
      ),
    );
  }
}
