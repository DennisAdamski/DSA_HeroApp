part of 'gefecht_ansicht.dart';

extension _GefechtAnsichtFokus on _GefechtAnsichtState {
  // Im Rundenfokus stehen nur Angaben und Handlungen der aktuellen Lage.
  Widget _rundenfokus(
    Gefechtszustand s,
    HeroComputedSnapshot snapshot,
    RulesCatalog? katalog,
    Gefechtswerte werte,
  ) {
    final distanz = s.dk;
    final gegner = s.kontext.kontakt;
    final kontext = [
      if (gegner.isEmpty) 'Kein Ziel gewählt' else gegner,
      if (werte.fernkampf)
        'Fernkampf'
      else if (distanz != null)
        gefechtsDistanzname(distanz),
    ];
    final zusatz = gefechtZusatzMarken(s, werte);
    final schmal = kartoBreiteVon(context) == KartoBreite.schmal;
    final lage = GefechtRundenleiste(
      onAktion: _run,
      zustand: s,
      werte: werte,
      gesperrt: _busy,
      onAendern: _controller.setzen,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final fokus = GefechtRundenfokus(
          runde: s.runde,
          kontext: kontext.join(' · '),
          vitalstand:
              'LeP ${snapshot.state.currentLep} / ${snapshot.derivedStats.maxLep}',
          aktionen:
              'Attacke ${gefechtsAngriffe(s)} · Parade ${gefechtsParaden(s, werte)} '
              '· Frei ${gefechtFreieMarken(s, werte)}'
              '${zusatz > 0 ? ' · Zusatz $zusatz' : ''}',
          schritt: _offeneHandlung(s, snapshot, werte),
          schnellaktionen: schmal
              ? null
              : _schnellleiste(s, snapshot, katalog, fixiert: false),
        );
        final spalte = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            fokus,
            const SizedBox(height: Abstand.weit),
            lage,
          ],
        );
        if (!s.gemeinsameInitiative) return spalte;
        if (constraints.maxWidth >= kGefechtDreispaltig) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: spalte),
              const SizedBox(width: Abstand.block),
              Expanded(child: _initiative()),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            fokus,
            const SizedBox(height: Abstand.normal),
            KartoFlaeche(
              child: ExpansionTile(
                key: PageStorageKey('gefecht-initiative-${widget.heroId}'),
                title: const Text('Initiative anzeigen'),
                leading: const Icon(Icons.groups_outlined),
                children: [_initiative()],
              ),
            ),
            const SizedBox(height: Abstand.weit),
            lage,
          ],
        );
      },
    );
  }

  // Die Schreibwege der Initiative sind in beiden Layouts dieselben.
  Widget _initiative() => GefechtInitiativkarte(
    heroId: widget.heroId,
    gesperrt: _busy,
    onAktion: _run,
  );

  // Gebuchte Angriffe bleiben bis zur Rückmeldung an der Rundenspitze.
  Widget? _offeneHandlung(
    Gefechtszustand s,
    HeroComputedSnapshot snapshot,
    Gefechtswerte werte,
  ) {
    if (s.handlung == null && s.angriffsergebnisse.isEmpty) {
      if (s.dk != null || werte.fernkampf) return null;
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton.icon(
          key: const ValueKey('gefecht-fokus-distanz'),
          onPressed: _busy ? null : () => _run(_distanzWaehlen),
          icon: const Icon(Icons.straighten),
          label: const Text('Distanzklasse wählen'),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.handlung != null) _handlung(s, snapshot),
        for (final ergebnis in s.angriffsergebnisse)
          GefechtAngriffsergebnisAnzeige(
            ergebnis: ergebnis,
            heroId: widget.heroId,
            bestand: _bruecke,
            gesperrt: _busy || s.handlung != null,
            onAktion: _run,
          ),
      ],
    );
  }

  // Die Auswahl ändert dieselbe Distanzklasse wie die Begegnungsleiste.
  Future<void> _distanzWaehlen() async {
    final distanz = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Distanzklasse wählen'),
        content: SingleChildScrollView(
          child: GefechtDkWahl(
            wert: null,
            onChanged: (wert) => Navigator.pop(context, wert),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Abbrechen'),
          ),
        ],
      ),
    );
    if (distanz == null || !mounted) return;
    final aktuell = ref.read(gefechtMitInitiativeProvider(widget.heroId));
    if (aktuell != null) _controller.setzen(aktuell.copyWith(dk: distanz));
  }
}
