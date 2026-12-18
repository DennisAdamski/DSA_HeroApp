import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dsa_heldenverwaltung/ui/screens/shared/planung_bearbeiten_guard.dart';
import 'package:dsa_heldenverwaltung/domain/externer_held.dart';
import 'package:dsa_heldenverwaltung/state/async_value_compat.dart';
import 'package:dsa_heldenverwaltung/state/externe_helden_providers.dart';
import 'package:dsa_heldenverwaltung/state/hero_providers.dart';
import 'package:dsa_heldenverwaltung/ui/widgets/karto_variante.dart';

/// Zeigt die Mitglieder einer Gruppe als Karten-Liste an.
class GruppeMitgliederListe extends ConsumerWidget {
  const GruppeMitgliederListe({
    super.key,
    required this.heroId,
    required this.gruppenCode,
    this.kontoGruppe = true,
    this.syncAvailable = false,
  });

  final String heroId;
  final String gruppenCode;

  /// `false` bei Altgruppen: Dort ist alles nur lokal und entfernbar.
  final bool kontoGruppe;

  /// Ob Cloud-Sync-Aktionen derzeit erlaubt sind (Mitglieder entfernen).
  final bool syncAvailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mitglieder = ref.watch(
      gruppenMitgliederProvider((heroId: heroId, gruppenCode: gruppenCode)),
    );
    // Nur der Besitzer einer Konto-Gruppe entfernt Mitglieder.
    final istBesitzer =
        kontoGruppe &&
        syncAvailable &&
        (ref
                .watch(gruppenAnsichtProvider(gruppenCode))
                .valueOrNull
                ?.istBesitzer ??
            false);

    // Auch Mitglieder ohne (eindeutige) Heldenkarte: nur über die UID zu
    // finden und zu entfernen.
    final zugaenge = istBesitzer
        ? _ZugaengeVerwalten(
            gruppenCode: gruppenCode,
            onEntfernen: (zugang) => _entferneMitglied(
              context,
              ref,
              name: zugang.heldName ?? 'Mitglied ohne Heldenkarte',
              entferne: (actions) => actions.entferneGruppenMitgliedNachUid(
                heroId: heroId,
                gruppenCode: gruppenCode,
                mitgliedUid: zugang.uid,
              ),
            ),
          )
        : null;

    if (mitglieder.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text(
                'Noch keine Mitglieder',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          ?zugaenge,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Mitglieder (${mitglieder.length})',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        for (final held in mitglieder)
          _ExternerHeldKarte(
            held: held,
            // Mitglieder einer Konto-Gruppe kehren beim Sync zurueck; nur
            // gemeinsame Eintraege lassen sich (fuer alle) loeschen.
            onEntfernen: !kontoGruppe || held.istManuell
                ? () => _entferneHeld(context, ref, held.id)
                : null,
            onAusGruppeEntfernen: istBesitzer && held.istVerknuepft
                ? () => _entferneMitglied(
                    context,
                    ref,
                    name: held.name,
                    entferne: (actions) => actions.entferneGruppenMitglied(
                      heroId: heroId,
                      gruppenCode: gruppenCode,
                      quelleHeroId: held.quelleHeroId!,
                    ),
                  )
                : null,
          ),
        ?zugaenge,
      ],
    );
  }

  Future<void> _entferneHeld(
    BuildContext context,
    WidgetRef ref,
    String externerHeldId,
  ) async {
    final darfBearbeiten = await bestaetigeBearbeitungBeiPlanung(
      context: context,
      heroId: heroId,
    );
    if (!darfBearbeiten || !context.mounted) {
      return;
    }
    await ref
        .read(heroActionsProvider)
        .removeExternerHeld(
          heroId: heroId,
          gruppenCode: gruppenCode,
          externerHeldId: externerHeldId,
        );
  }

  Future<void> _entferneMitglied(
    BuildContext context,
    WidgetRef ref, {
    required String name,
    required Future<String> Function(HeroActions actions) entferne,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final darfBearbeiten = await bestaetigeBearbeitungBeiPlanung(
      context: context,
      heroId: heroId,
    );
    if (!darfBearbeiten || !context.mounted) {
      return;
    }
    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$name aus der Gruppe entfernen?'),
        content: const Text(
          'Das Mitglied verliert den Zugriff auf die Gruppe, seine Heldenkarte '
          'verschwindet daraus. Der Beitrittscode wird erneuert, damit es '
          'nicht sofort wieder beitreten kann; der neue Code wird in die '
          'Zwischenablage kopiert.',
        ),
        actions: [
          TextButton(
            key: const ValueKey<String>('gruppe-mitglied-entfernen-abbrechen'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            key: const ValueKey<String>('gruppe-mitglied-entfernen-ok'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Entfernen'),
          ),
        ],
      ),
    );
    if (bestaetigt != true) {
      return;
    }
    try {
      final code = await entferne(ref.read(heroActionsProvider));
      await Clipboard.setData(ClipboardData(text: code));
      ref.invalidate(gruppenAnsichtProvider(gruppenCode));
      ref.invalidate(gruppenZugaengeProvider(gruppenCode));
      messenger.showSnackBar(
        SnackBar(
          content: Text('$name wurde entfernt. Neuer Beitrittscode kopiert.'),
        ),
      );
    } on Exception catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Fehler: $error')));
    }
  }
}

/// Klappbare Liste aller Mitgliedschaften für den Besitzer, nach UID.
class _ZugaengeVerwalten extends ConsumerWidget {
  const _ZugaengeVerwalten({
    required this.gruppenCode,
    required this.onEntfernen,
  });

  final String gruppenCode;
  final void Function(GruppenZugang zugang) onEntfernen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zugaenge = ref.watch(gruppenZugaengeProvider(gruppenCode));
    final liste = zugaenge.valueOrNull ?? const <GruppenZugang>[];
    final ohneKarte = liste.where((z) => z.heldName == null).length;
    return ExpansionTile(
      key: const ValueKey<String>('gruppe-zugaenge'),
      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
      title: Text('Zugänge verwalten (${liste.length})'),
      subtitle: ohneKarte == 0
          ? null
          : Text(
              ohneKarte == 1
                  ? '1 Mitglied ohne Heldenkarte'
                  : '$ohneKarte Mitglieder ohne Heldenkarte',
            ),
      children: [
        if (zugaenge.hasError)
          const ListTile(
            title: Text('Mitglieder konnten nicht geladen werden.'),
          )
        else
          for (final zugang in liste)
            ListTile(
              key: ValueKey<String>('gruppe-zugang-${zugang.uid}'),
              dense: true,
              title: Text(zugang.heldName ?? 'Ohne Heldenkarte'),
              subtitle: Text('Konto ${_kurzUid(zugang.uid)}'),
              trailing: IconButton(
                tooltip: 'Aus der Gruppe entfernen',
                icon: const Icon(Icons.person_off_outlined),
                onPressed: () => onEntfernen(zugang),
              ),
            ),
      ],
    );
  }

  static String _kurzUid(String uid) =>
      uid.length <= 8 ? uid : '…${uid.substring(uid.length - 8)}';
}

class _ExternerHeldKarte extends StatelessWidget {
  const _ExternerHeldKarte({
    required this.held,
    required this.onEntfernen,
    required this.onAusGruppeEntfernen,
  });

  final ExternerHeld held;
  final VoidCallback? onEntfernen;

  /// Nur für den Besitzer: das Mitglied dieser Karte aus der Gruppe werfen.
  final VoidCallback? onAusGruppeEntfernen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final herkunft = [
      held.rasse,
      held.kultur,
      held.profession,
    ].where((s) => s.isNotEmpty).join(' · ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAvatar(theme),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          held.name,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (held.istVerknuepft)
                        Tooltip(
                          message: 'Mitglied der Gruppe (Heldenkarte)',
                          child: Icon(
                            Icons.cloud_done_outlined,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                        )
                      else
                        Tooltip(
                          message: 'Gemeinsamer Eintrag der Gruppe',
                          child: Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  if (herkunft.isNotEmpty)
                    Text(
                      herkunft,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _StatChip(label: 'Stufe', value: held.level),
                      _StatChip(label: 'LeP', value: held.maxLep),
                      if (held.maxAsp > 0)
                        _StatChip(label: 'AsP', value: held.maxAsp),
                      _StatChip(label: 'Au', value: held.maxAu),
                      _StatChip(label: 'INI', value: held.iniBase),
                    ],
                  ),
                  if (held.notizen.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      held.notizen,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (onEntfernen != null || onAusGruppeEntfernen != null)
              PopupMenuButton<String>(
                key: ValueKey<String>('gruppe-mitglied-menue-${held.id}'),
                onSelected: (value) {
                  if (value == 'entfernen') onEntfernen!();
                  if (value == 'ausGruppe') onAusGruppeEntfernen!();
                },
                itemBuilder: (_) => [
                  if (onEntfernen != null)
                    const PopupMenuItem(
                      value: 'entfernen',
                      child: ListTile(
                        leading: Icon(Icons.person_remove_outlined),
                        title: Text('Entfernen'),
                        dense: true,
                      ),
                    ),
                  if (onAusGruppeEntfernen != null)
                    const PopupMenuItem(
                      value: 'ausGruppe',
                      child: ListTile(
                        leading: Icon(Icons.person_off_outlined),
                        title: Text('Aus der Gruppe entfernen'),
                        dense: true,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(ThemeData theme) {
    if (held.avatarThumbnailBase64 != null &&
        held.avatarThumbnailBase64!.isNotEmpty) {
      try {
        final bytes = base64Decode(held.avatarThumbnailBase64!);
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            bytes,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _placeholderAvatar(theme),
          ),
        );
      } on FormatException {
        // Ungueltige Base64-Daten.
      }
    }
    return _placeholderAvatar(theme);
  }

  Widget _placeholderAvatar(ThemeData theme) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.person_outline,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(kartoRadiusOder(context, 12)),
      ),
      child: Text('$label $value', style: theme.textTheme.labelSmall),
    );
  }
}
