import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:dsa_heldenverwaltung/ablaeufe/schaden_protokoll.dart';
import 'package:dsa_heldenverwaltung/domain/hero_companion.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_kampfprofil_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_schaden_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_zustand_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/schaden_ruecknahme_rules.dart';
import 'package:dsa_heldenverwaltung/state/async_value_compat.dart';
import 'package:dsa_heldenverwaltung/state/hero_providers.dart';
import 'package:dsa_heldenverwaltung/ui/config/adaptive_dialog.dart';
import 'package:dsa_heldenverwaltung/ui/config/ui_spacing.dart';
import 'package:dsa_heldenverwaltung/ui/screens/shared/zustand_aendern.dart';

/// Öffnet „Schaden erhalten“ für [begleiter] des Helden [heroId].
Future<void> zeigeBegleiterSchaden({
  required BuildContext context,
  required String heroId,
  required HeroCompanion begleiter,
}) => showAdaptiveDetailSheet<void>(
  context: context,
  builder: (_) => ZustandFehlerBereich(
    child: _BegleiterSchadenDialog(heroId: heroId, begleiter: begleiter),
  ),
);

class _BegleiterSchadenDialog extends ConsumerStatefulWidget {
  const _BegleiterSchadenDialog({
    required this.heroId,
    required this.begleiter,
  });

  final String heroId;
  final HeroCompanion begleiter;

  @override
  ConsumerState<_BegleiterSchadenDialog> createState() =>
      _BegleiterSchadenDialogState();
}

class _BegleiterSchadenDialogState
    extends ConsumerState<_BegleiterSchadenDialog> {
  late final BegleiterKampfprofil _profil = begleiterKampfprofil(
    widget.begleiter,
  );
  final TextEditingController _tp = TextEditingController();
  late final TextEditingController _rs = TextEditingController(
    text: '${_profil.rs}',
  );
  bool _leichter = false;

  /// Von Hand gesetzte Wundzahl; `null` folgt dem Vorschlag.
  int? _wunden;
  bool _schreibt = false;

  /// Bleibt für Wiederholungen nach einem Fehler gleich: bucht nie doppelt.
  final String _vorgangId = const Uuid().v4();

  @override
  void dispose() {
    _tp.dispose();
    _rs.dispose();
    super.dispose();
  }

  Future<void> _uebernehme(BegleiterSchaden schaden) async {
    if (_schreibt) return;
    setState(() => _schreibt = true);
    final gespeichert = await aendereZustandMitMeldung(
      context: context,
      ref: ref,
      heroId: widget.heroId,
      was: 'Schaden',
      aenderung: (aktuell) {
        if (aktuell.buchungen.any((b) => b.id == _vorgangId)) return aktuell;
        final jetzt = DateTime.now();
        return bucheBegleiterSchaden(
          aktuell,
          widget.begleiter,
          schaden,
          id: _vorgangId,
          zeitpunkt: jetzt,
        ).withAppendedDiceLog(
          baueBegleiterSchadensProtokoll(
            name: _profil.name,
            schaden: schaden,
            zeitpunkt: jetzt,
            buchungId: _vorgangId,
          ),
        );
      },
    );
    if (!mounted) return;
    setState(() => _schreibt = false);
    if (gespeichert != null) Navigator.of(context).pop();
  }

  Widget _zahlfeld(
    String schluessel,
    String text,
    TextEditingController feld, {
    bool autofocus = false,
  }) => Expanded(
    child: TextField(
      key: ValueKey<String>(schluessel),
      controller: feld,
      autofocus: autofocus,
      enabled: !_schreibt,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      decoration: InputDecoration(labelText: text),
      onChanged: (_) => setState(() => _wunden = null),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = widget.begleiter;
    final state = ref.watch(heroStateProvider(widget.heroId)).valueOrNull;
    final tp = int.tryParse(_tp.text);
    final rs = int.tryParse(_rs.text) ?? 0;
    final vorschlag = tp == null
        ? 0
        : schlageBegleiterWundenVor(
            c,
            tp: tp,
            sp: BegleiterSchaden(tp: tp, rs: rs, wunden: 0).sp,
            leichterVerwundend: _leichter,
          );
    final wunden = _wunden ?? vorschlag;
    final schaden = tp == null
        ? null
        : BegleiterSchaden(tp: tp, rs: rs, wunden: wunden);
    final vorschau = state == null || schaden == null
        ? null
        : wendeBegleiterSchadenAn(state, c, schaden);
    final folgen = vorschau == null
        ? null
        : begleiterAbzuege(c, vorschau.begleiterZustaende[c.id]).text;
    final aurapanzer = begleiterAurapanzerText(_profil);
    return PopScope(
      canPop: !_schreibt,
      child: AlertDialog(
        key: const ValueKey<String>('begleiter-schaden-dialog'),
        title: Text('Schaden erhalten: ${_profil.name}'),
        content: SizedBox(
          width: kDialogWidthMedium,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _zahlfeld(
                      'begleiter-schaden-tp',
                      'TP',
                      _tp,
                      autofocus: true,
                    ),
                    const SizedBox(width: 12),
                    _zahlfeld('begleiter-schaden-rs', 'RS', _rs),
                  ],
                ),
                if (aurapanzer != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(aurapanzer),
                  ),
                SwitchListTile(
                  key: const ValueKey<String>('begleiter-schaden-leichter'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Verwundet leichter (KO/2)'),
                  subtitle: const Text('Gezielter Stich oder Geschoss mit *'),
                  value: _leichter,
                  onChanged: _schreibt
                      ? null
                      : (wert) => setState(() {
                          _leichter = wert;
                          _wunden = null;
                        }),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Neue Wunden: $wunden',
                        key: const ValueKey<String>('begleiter-schaden-wunden'),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>(
                        'begleiter-schaden-wunden-minus',
                      ),
                      tooltip: 'Eine Wunde weniger',
                      onPressed: _schreibt || wunden == 0
                          ? null
                          : () => setState(() => _wunden = wunden - 1),
                      icon: const Icon(Icons.remove),
                    ),
                    IconButton(
                      key: const ValueKey<String>(
                        'begleiter-schaden-wunden-plus',
                      ),
                      tooltip: 'Eine Wunde mehr',
                      onPressed: _schreibt || wunden >= kBegleiterWundenMax
                          ? null
                          : () => setState(() => _wunden = wunden + 1),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                if (state != null && schaden != null && vorschau != null)
                  Text(
                    '${schaden.sp} SP · LeP '
                    '${begleiterAktuellerPool(c, state, BegleiterPool.lep)} → '
                    '${begleiterAktuellerPool(c, vorschau, BegleiterPool.lep)}',
                    key: const ValueKey<String>('begleiter-schaden-vorschau'),
                  ),
                if (folgen != null) Text('Danach: $folgen'),
                const ZustandFehlerAnzeige(),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _schreibt ? null : () => Navigator.of(context).pop(),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            key: const ValueKey<String>('begleiter-schaden-uebernehmen'),
            onPressed:
                _schreibt ||
                    schaden == null ||
                    (schaden.sp == 0 && schaden.wunden == 0)
                ? null
                : () => _uebernehme(schaden),
            child: const Text('Übernehmen'),
          ),
        ],
      ),
    );
  }
}
