import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_gegner_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/gefecht_vorgaben_rules.dart';
import 'package:dsa_heldenverwaltung/state/gefecht_begegnung_provider.dart';
import 'package:dsa_heldenverwaltung/state/gefecht_initiative_provider.dart';
import 'package:dsa_heldenverwaltung/state/gefecht_provider.dart';

/// Wahl des angegriffenen Gegners direkt in der Angriffskachel.
///
/// Setzt dasselbe Ziel wie „Als Ziel“ in der Gegnerkarte; der Angriff liest es
/// aus `kontext.gegnerId`.
class GefechtZielwahl extends ConsumerWidget {
  /// [waffenDk] und [fernkampf] bestimmen nur die sichtbare Start-DK.
  const GefechtZielwahl({
    super.key,
    required this.heroId,
    required this.waffenDk,
    required this.fernkampf,
    required this.gesperrt,
    required this.onAktion,
  });
  final String heroId, waffenDk;
  final bool fernkampf, gesperrt;
  final Future<void> Function(Future<void> Function()) onAktion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gefechtMitInitiativeProvider(heroId));
    final ziele = gefechtsAngreifbareGegner(
      ref.watch(gefechtBegegnungProvider),
    );
    if (s == null) return const SizedBox.shrink();
    if (ziele.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          s.kontext.kontakt.isEmpty
              ? 'Kein Ziel: Gegner unter „Gegner“ erfassen.'
              : 'Ziel: ${s.kontext.kontakt}',
          key: const ValueKey('gefecht-ziel-leer'),
        ),
      );
    }
    final aktuell = ziele.any((g) => g.id == s.kontext.gegnerId)
        ? s.kontext.gegnerId
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DropdownButtonFormField<String>(
        key: ValueKey('gefecht-ziel-$aktuell-${ziele.length}'),
        isExpanded: true,
        initialValue: aktuell,
        decoration: const InputDecoration(labelText: 'Ziel', isDense: true),
        hint: Text(
          s.kontext.kontakt.isEmpty ? 'Gegner wählen' : s.kontext.kontakt,
          overflow: TextOverflow.ellipsis,
        ),
        items: [
          for (final g in ziele)
            DropdownMenuItem(
              value: g.id,
              child: Text(g.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: gesperrt
            ? null
            : (id) => onAktion(() async {
                final g = ziele.where((g) => g.id == id).firstOrNull;
                if (g == null) return;
                ref
                    .read(gefechtProvider(heroId).notifier)
                    .setzen(
                      waehleGefechtsgegner(
                        s,
                        g,
                        heldId: heroId,
                        startDk: gefechtsStartDk(
                          waffenDk,
                          fernkampf: fernkampf,
                        ),
                      ),
                    );
              }),
      ),
    );
  }
}
