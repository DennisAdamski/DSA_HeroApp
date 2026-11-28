import 'package:flutter/material.dart';

/// Schreibgeschütztes Wertfeld der Waffen-Editor-Sektionen (Vorschau,
/// Meisterschaft).
class WeaponReadOnlyField extends StatelessWidget {
  /// Erstellt ein Wertfeld mit [label] und [value]; [keyName] trägt der Text.
  const WeaponReadOnlyField({
    super.key,
    required this.label,
    required this.value,
    required this.keyName,
  });

  /// Feldbeschriftung.
  final String label;

  /// Angezeigter Wert.
  final String value;

  /// Schlüssel des Wert-Texts für Tests.
  final String keyName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 132,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
          filled: true,
          fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.4,
          ),
        ),
        child: Text(
          value,
          key: ValueKey<String>(keyName),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge,
        ),
      ),
    );
  }
}
