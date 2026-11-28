import 'package:flutter/material.dart';

import 'package:dsa_heldenverwaltung/domain/combat_config.dart';
import 'package:dsa_heldenverwaltung/ui/screens/hero_combat/weapon_editor/weapon_editor_section_card.dart';
import 'package:dsa_heldenverwaltung/ui/screens/hero_combat/weapon_editor/weapon_readonly_field.dart';

/// Bearbeitet die Basiswerte einer Waffe und darunter deren Modifikatoren.
///
/// Die obere Zeile trägt die Werte der unveränderten Waffe, wie sie aus dem
/// Katalog kommen (Würfel, TP-Wert, KK-Basis, KK-Schwelle, WM AT, WM PA,
/// WM Ini, BF Katalog, BE). Die Zeile darunter nimmt Verbesserungen der Waffe selbst
/// auf (z. B. meisterlich geschmiedet); jedes Mod-Feld steht unter dem
/// Basiswert, auf den es wirkt. Boni aus Waffenmeister und Großmeister kommen
/// zusätzlich und stehen in der Meisterschafts-Sektion.
///
/// TP-Mod, KK-Basis-Mod und KK-Schwelle-Mod wirken nur auf den Schaden;
/// INI/GE rechnet weiter mit KK-Basis und KK-Schwelle der Basiswerte.
class WeaponBasiswerteSection extends StatelessWidget {
  /// Erstellt die Basiswerte-Sektion des Waffen-Editors.
  const WeaponBasiswerteSection({
    super.key,
    required this.combatType,
    required this.tpDiceCountController,
    required this.tpFlatController,
    required this.tpFlatModController,
    required this.kkBaseController,
    required this.kkThresholdController,
    required this.kkBaseModController,
    required this.kkThresholdModController,
    required this.wmAtController,
    required this.wmAtModController,
    required this.wmPaController,
    required this.wmPaModController,
    required this.iniModController,
    required this.iniModModController,
    required this.breakFactorController,
    required this.breakFactorKatalogController,
    required this.breakFactorModController,
    required this.beTalentModController,
    required this.onTpDiceCountChanged,
    required this.onTpFlatChanged,
    required this.onTpFlatModChanged,
    required this.onKkBaseChanged,
    required this.onKkThresholdChanged,
    required this.onKkBaseModChanged,
    required this.onKkThresholdModChanged,
    required this.onWmAtChanged,
    required this.onWmAtModChanged,
    required this.onWmPaChanged,
    required this.onWmPaModChanged,
    required this.onIniModChanged,
    required this.onIniModModChanged,
    required this.onBreakFactorChanged,
    required this.onBreakFactorKatalogChanged,
    required this.onBreakFactorModChanged,
    required this.onBeTalentModChanged,
    required this.abnutzung,
  });

  /// Nahkampf zeigt WM PA, Fernkampf nicht.
  final WeaponCombatType combatType;

  final TextEditingController tpDiceCountController;
  final TextEditingController tpFlatController;
  final TextEditingController tpFlatModController;
  final TextEditingController kkBaseController;
  final TextEditingController kkThresholdController;
  final TextEditingController kkBaseModController;
  final TextEditingController kkThresholdModController;
  final TextEditingController wmAtController;
  final TextEditingController wmAtModController;
  final TextEditingController wmPaController;
  final TextEditingController wmPaModController;
  final TextEditingController iniModController;
  final TextEditingController iniModModController;

  /// Grund-Bruchfaktor der Waffe samt Abnutzung im Spiel.
  final TextEditingController breakFactorController;

  /// Bruchfaktor der unveränderten Waffe laut Katalog; leer, wenn nicht
  /// erfasst.
  final TextEditingController breakFactorKatalogController;

  /// Verbesserung des Bruchfaktors durch die Waffe selbst.
  final TextEditingController breakFactorModController;
  final TextEditingController beTalentModController;

  final ValueChanged<int> onTpDiceCountChanged;
  final ValueChanged<int> onTpFlatChanged;
  final ValueChanged<int> onTpFlatModChanged;
  final ValueChanged<int> onKkBaseChanged;
  final ValueChanged<int> onKkThresholdChanged;
  final ValueChanged<int> onKkBaseModChanged;
  final ValueChanged<int> onKkThresholdModChanged;
  final ValueChanged<int> onWmAtChanged;
  final ValueChanged<int> onWmAtModChanged;
  final ValueChanged<int> onWmPaChanged;
  final ValueChanged<int> onWmPaModChanged;
  final ValueChanged<int> onIniModChanged;
  final ValueChanged<int> onIniModModChanged;
  final ValueChanged<int> onBreakFactorChanged;

  /// Meldet den Katalog-BF; `null`, wenn das Feld geleert wurde.
  final ValueChanged<int?> onBreakFactorKatalogChanged;
  final ValueChanged<int> onBreakFactorModChanged;
  final ValueChanged<int> onBeTalentModChanged;

  /// Abnutzung des Bruchfaktors gegenüber dem Katalog; `null`, wenn der
  /// Katalog-BF nicht erfasst ist.
  final int? abnutzung;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final melee = combatType == WeaponCombatType.melee;
    return WeaponEditorSectionCard(
      title: 'Basiswerte',
      subtitle:
          'Werte der unveränderten Waffe, wie sie aus dem Katalog kommen.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Beide Zeilen nutzen dieselbe Feldbreite und denselben Abstand und
          // brechen deshalb an derselben Stelle um: Jedes Mod bleibt unter
          // seinem Basiswert.
          Wrap(
            key: const ValueKey<String>('combat-weapon-form-basiswerte'),
            spacing: _feldAbstand,
            runSpacing: _feldAbstand,
            children: [
              _numberField(
                keyName: 'combat-weapon-form-dice-count',
                label: 'Würfel',
                controller: tpDiceCountController,
                onChanged: onTpDiceCountChanged,
              ),
              _numberField(
                keyName: 'combat-weapon-form-tp-flat',
                label: 'TP Wert',
                controller: tpFlatController,
                onChanged: onTpFlatChanged,
              ),
              _numberField(
                keyName: 'combat-weapon-form-kk-base',
                label: 'KK-Basis',
                controller: kkBaseController,
                onChanged: onKkBaseChanged,
              ),
              _numberField(
                keyName: 'combat-weapon-form-kk-threshold',
                label: 'KK-Schwelle',
                controller: kkThresholdController,
                onChanged: onKkThresholdChanged,
              ),
              _numberField(
                keyName: 'combat-weapon-form-wm-at',
                label: 'WM AT',
                controller: wmAtController,
                onChanged: onWmAtChanged,
              ),
              if (melee)
                _numberField(
                  keyName: 'combat-weapon-form-wm-pa',
                  label: 'WM PA',
                  controller: wmPaController,
                  onChanged: onWmPaChanged,
                ),
              _numberField(
                keyName: 'combat-weapon-form-ini-mod',
                label: 'WM Ini',
                controller: iniModController,
                onChanged: onIniModChanged,
              ),
              _optionalNumberField(
                keyName: 'combat-weapon-form-bf-katalog',
                label: 'BF Katalog',
                controller: breakFactorKatalogController,
                onChanged: onBreakFactorKatalogChanged,
              ),
              _numberField(
                keyName: 'combat-weapon-form-be-talent-mod',
                label: 'BE',
                controller: beTalentModController,
                onChanged: onBeTalentModChanged,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Modifikatoren', style: theme.textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(
            'Verbesserungen der Waffe selbst, z. B. meisterlich geschmiedet '
            '(TP +1, TP/KK −1/−1, BF −1, WM AT +1).',
            key: const ValueKey<String>('combat-weapon-form-mod-hint'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            key: const ValueKey<String>('combat-weapon-form-modifikatoren'),
            spacing: _feldAbstand,
            runSpacing: _feldAbstand,
            children: [
              // Würfel haben keinen Mod: Der Platz bleibt leer, damit die
              // übrigen Mod-Felder unter ihrem Basiswert stehen.
              const SizedBox(width: _feldBreite),
              _numberField(
                keyName: 'combat-weapon-form-tp-flat-mod',
                label: 'TP Mod',
                controller: tpFlatModController,
                onChanged: onTpFlatModChanged,
              ),
              _numberField(
                keyName: 'combat-weapon-form-kk-base-mod',
                label: 'KK-Basis Mod',
                controller: kkBaseModController,
                onChanged: onKkBaseModChanged,
              ),
              _numberField(
                keyName: 'combat-weapon-form-kk-threshold-mod',
                label: 'KK-Schwelle Mod',
                controller: kkThresholdModController,
                onChanged: onKkThresholdModChanged,
              ),
              _numberField(
                keyName: 'combat-weapon-form-wm-at-mod',
                label: 'WM AT Mod',
                controller: wmAtModController,
                onChanged: onWmAtModChanged,
              ),
              if (melee)
                _numberField(
                  keyName: 'combat-weapon-form-wm-pa-mod',
                  label: 'WM PA Mod',
                  controller: wmPaModController,
                  onChanged: onWmPaModChanged,
                ),
              _numberField(
                keyName: 'combat-weapon-form-ini-mod-mod',
                label: 'WM Ini Mod',
                controller: iniModModController,
                onChanged: onIniModModChanged,
              ),
              _numberField(
                keyName: 'combat-weapon-form-bf-mod',
                label: 'BF Mod',
                controller: breakFactorModController,
                onChanged: onBreakFactorModChanged,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Bruchfaktor aktuell', style: theme.textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(
            'Der Grund-BF startet mit dem Katalogwert und steigt durch '
            'Abnutzung (Patzer, Bruchtest). Wirksam ist Grund-BF plus BF Mod.',
            key: const ValueKey<String>('combat-weapon-form-bf-hint'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: _feldAbstand,
            runSpacing: _feldAbstand,
            children: [
              _numberField(
                keyName: 'combat-weapon-form-bf',
                label: 'Grund-BF',
                controller: breakFactorController,
                onChanged: onBreakFactorChanged,
              ),
              WeaponReadOnlyField(
                label: 'Abnutzung',
                value: abnutzung == null ? '-' : _vorzeichen(abnutzung!),
                keyName: 'combat-weapon-form-bf-abnutzung',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'KK-Basis und KK-Schwelle bestimmen auch INI/GE; ihre Mods wirken '
            'nur auf den Schaden.',
            key: const ValueKey<String>('combat-weapon-form-kk-mod-hint'),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  static String _vorzeichen(int wert) {
    if (wert > 0) return '+$wert';
    if (wert < 0) return '−${wert.abs()}';
    return '±0';
  }

  static const double _feldBreite = 132;
  static const double _feldAbstand = 10;

  /// Zahlenfeld, das leer bleiben darf: Ein leeres Feld meldet `null`.
  Widget _optionalNumberField({
    required String keyName,
    required String label,
    required TextEditingController controller,
    required ValueChanged<int?> onChanged,
  }) {
    return SizedBox(
      width: _feldBreite,
      child: TextField(
        key: ValueKey<String>(keyName),
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (raw) {
          final text = raw.trim();
          if (text.isEmpty) {
            onChanged(null);
            return;
          }
          final parsed = int.tryParse(text);
          if (parsed != null) {
            onChanged(parsed);
          }
        },
      ),
    );
  }

  Widget _numberField({
    required String keyName,
    required String label,
    required TextEditingController controller,
    required ValueChanged<int> onChanged,
  }) {
    return SizedBox(
      width: _feldBreite,
      child: TextField(
        key: ValueKey<String>(keyName),
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (raw) {
          final parsed = int.tryParse(raw.trim());
          if (parsed != null) {
            onChanged(parsed);
          }
        },
      ),
    );
  }
}
