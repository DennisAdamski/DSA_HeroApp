part of 'gefecht_ansicht.dart';

/// Schnellleiste, Rundenwechsel und Begleitabschnitte der Gefechtsansicht.
///
/// Ausgelagert, damit die Ansicht übersichtlich bleibt; alle Aufrufe laufen
/// weiterhin über denselben Guard `_run` und dieselben Prüfungen.
extension _GefechtAnsichtTeile on _GefechtAnsichtState {
  // Dieselbe Prüfung wie der Abschnittsknopf, ohne Dialogvorbelegung.
  Gefechtspruefung? _schnellpruefung(
    Gefechtszustand s,
    HeroComputedSnapshot snapshot,
    RulesCatalog? katalog,
    Gefechtsaktion aktion,
  ) => katalog == null
      ? null
      : pruefeGefechtAuftrag(
          s,
          snapshot,
          katalog,
          GefechtAuftrag(
            aktion: aktion,
            titel: '',
            zuschlag: 0,
            dk: s.dk,
            dauer: 1,
            kosten: 1,
          ),
        );

  // Häufigste Handlungen bleiben auf schmalen Fenstern immer erreichbar.
  Widget _schnellleiste(
    Gefechtszustand s,
    HeroComputedSnapshot snapshot,
    RulesCatalog? k, {
    bool fixiert = true,
  }) {
    VoidCallback? oeffnen(Gefechtsaktion aktion, String titel) =>
        _busy || k == null
        ? null
        : () => _run(() => _aktion(s, snapshot, k, aktion, titel));
    // Langer Druck: derselbe Rechenweg wie auf den Kampfwerte-Kacheln.
    final werte = gefechtsKampfwerte(s, snapshot, k);
    VoidCallback? rechenweg(String id) {
      final wert = werte.where((w) => w.id == id).firstOrNull;
      return wert == null ? null : () => zeigeGefechtKampfwert(context, wert);
    }

    return GefechtSchnellleiste(
      fixiert: fixiert,
      aktionen: [
        GefechtSchnellaktion(
          titel: 'Attacke',
          symbol: Icons.sports_martial_arts,
          schluessel: 'gefecht-leiste-attacke',
          pruefung: _schnellpruefung(s, snapshot, k, Gefechtsaktion.angriff),
          onPressed: oeffnen(Gefechtsaktion.angriff, 'Angreifen'),
          onLangDruck: rechenweg('at'),
        ),
        GefechtSchnellaktion(
          titel: 'Parade',
          symbol: Icons.shield_outlined,
          schluessel: 'gefecht-leiste-parade',
          pruefung: _schnellpruefung(s, snapshot, k, Gefechtsaktion.parade),
          onPressed: oeffnen(Gefechtsaktion.parade, 'Parieren'),
          onLangDruck: rechenweg('pa'),
        ),
        GefechtSchnellaktion(
          titel: 'Ausweichen',
          symbol: Icons.directions_run,
          schluessel: 'gefecht-leiste-ausweichen',
          onLangDruck: rechenweg('aw'),
          pruefung: _schnellpruefung(
            s,
            snapshot,
            k,
            Gefechtsaktion.freiesAusweichen,
          ),
          onPressed: oeffnen(
            Gefechtsaktion.freiesAusweichen,
            'Freies Ausweichen',
          ),
        ),
        if (fixiert) ...[
          GefechtSchnellaktion(
            titel: 'Probe',
            symbol: Icons.search,
            schluessel: 'gefecht-leiste-probe',
            onPressed: _busy ? null : _probe,
          ),
          GefechtSchnellaktion(
            titel: 'Runde +1',
            symbol: Icons.update,
            schluessel: 'gefecht-leiste-runde',
            onPressed: _busy ? null : () => _run(() async => _naechsteRunde(s)),
          ),
        ],
      ],
    );
  }

  // LeP-/AuP-Lage (WdS S. 11) und wundbedingte Kampfunfähigkeit, gut sichtbar.
  List<Widget> _lagebanner(HeroComputedSnapshot snapshot) {
    final texte = [
      if (snapshot.wundEffekte.kampfunfaehig)
        'Durch Wunden kampfunfähig; Kampfaktionen sind gesperrt.',
      ?gefechtsLagetext(gefechtsLage(snapshot)),
    ];
    return [
      for (final t in texte)
        _warnflaeche(
          key: ValueKey('gefecht-lage-$t'),
          child: ListTile(
            leading: const Icon(Icons.warning_amber_rounded),
            title: Text(t),
          ),
        ),
    ];
  }

  // Warnungen auf gesiegelter Fläche: Siegelrot getönt statt Material-Karte.
  Widget _warnflaeche({required Key key, required Widget child}) {
    final karto = context.karto;
    return Padding(
      key: key,
      padding: const EdgeInsets.only(top: Abstand.normal),
      child: KartoFlaeche(
        toenung: karto.siegel.withValues(alpha: 0.12),
        child: ListTileTheme(iconColor: karto.siegel, child: child),
      ),
    );
  }

  // Talent- und Eigenschaftsproben laufen über denselben Guard wie Aktionen.
  void _probe() => _run(
    () => zeigeGefechtsTalentprobe(
      context: context,
      ref: ref,
      heroId: widget.heroId,
      bestand: _bruecke,
    ),
  );

  // Rundenwechsel für Leiste und Rundenleiste mit denselben Sperren.
  void _naechsteRunde(Gefechtszustand s) {
    if (gefechtFolgewuerfeOffen(
      ref.read(gefechtPatzerProvider(widget.heroId)),
    )) {
      throw StateError('Offene Patzer-/Bruchfolgen zuerst abschließen.');
    }
    if (s.gemeinsameInitiative) {
      ref
          .read(gefechtInitiativeProvider.notifier)
          .naechsteRunde(vonRunde: s.runde);
    } else {
      _controller.setzen(naechsteGefechtsrunde(s));
    }
  }

  // Fachdialoge behalten die vorhandenen Schreibwege und den gemeinsamen Guard.
  Widget _vitalwerte(Gefechtszustand s, HeroComputedSnapshot snapshot) =>
      GefechtVitalwerte(
        heroId: widget.heroId,
        werte: snapshot,
        haltung: GefechtHaltungswahl(
          zustand: s,
          onAendern: _controller.setzen,
          gesperrt: _busy,
        ),
        aktionen: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Schaden erhalten',
              icon: const Icon(Icons.heart_broken_outlined),
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => widget.bestand.schadenErhalten(
                        context: context,
                        ref: ref,
                        heroId: widget.heroId,
                      ),
                    ),
            ),
            IconButton(
              tooltip: 'Effekte verwalten',
              icon: const Icon(Icons.auto_fix_high),
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => widget.bestand.effekte(
                        context: context,
                        heroId: widget.heroId,
                      ),
                    ),
            ),
          ],
        ),
        child: Column(
          children: [
            KartoRessourcenleiste(
              werte: snapshot,
              onBearbeiten: (r) => _run(
                () => widget.bestand.ressourceBearbeiten(
                  context: context,
                  heroId: widget.heroId,
                  ressource: r,
                ),
              ),
            ),
            widget.bestand.spielZustand(heroId: widget.heroId, werte: snapshot),
            widget.bestand.spielEffekte(heroId: widget.heroId, werte: snapshot),
          ],
        ),
      );
  // Laufende Zauberwirkungen bleiben im Gefecht sichtbar und bedienbar.
  Widget _zauberwirkungen() => GefechtZauberwirkungen(
    heroId: widget.heroId,
    bestand: () => _bruecke,
    gesperrt: _busy,
    onAktion: _run,
    effekteVerwalten: () => _run(
      () => widget.bestand.effekte(context: context, heroId: widget.heroId),
    ),
  );

  // Auslösbare Artefakte bleiben unabhängig von den magischen Kenntnissen.
  Widget _artefakte(HeroComputedSnapshot snapshot) {
    final artefakte = gefechtsArtefakte(snapshot.hero);
    return artefakte.isEmpty
        ? const SizedBox.shrink()
        : KartoAbschnitt(
            titel: 'Artefakte',
            symbol: Icons.auto_awesome_outlined,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < artefakte.length; i++)
                    ListTile(
                      key: ValueKey('gefecht-matrixgeber-$i'),
                      contentPadding: EdgeInsets.zero,
                      enabled: !_busy,
                      leading: const Icon(Icons.auto_awesome),
                      title: Text(
                        artefakte[i].gegenstand.isEmpty
                            ? 'Artefakt'
                            : artefakte[i].gegenstand,
                      ),
                      subtitle: Text(
                        artefaktZusammenfassung(artefakte[i].artefaktDaten!),
                      ),
                      onTap: () => _run(
                        () => benutzeGefechtsMatrixgeber(
                          context: context,
                          ref: ref,
                          heroId: widget.heroId,
                          bestand: _bruecke,
                          eintrag: artefakte[i],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
  }

  Widget _ausruestung(HeroComputedSnapshot snapshot) => KartoAbschnitt(
    titel: 'Geführte Ausrüstung',
    symbol: Icons.backpack_outlined,
    aktion: TextButton(
      onPressed: _busy
          ? null
          : () => _run(
              () => zeigeGefechtsausruestung(
                context: context,
                ref: ref,
                heroId: widget.heroId,
                bestand: _bruecke,
              ),
            ),
      child: const Text('Wechseln'),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(gefechtsHandbelegung(snapshot.hero.combatConfig)),
        Text(
          'RS ${snapshot.combatPreviewStats.rsTotal} · BE ${snapshot.combatPreviewStats.beKampf}',
        ),
        const Text('Waffen und Rüstungsteile im Ausrüstungspopup wechseln.'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const ValueKey('gefecht-inventar'),
          onPressed: _busy
              ? null
              : () => _run(
                  () => zeigeGefechtsInventar(
                    context: context,
                    ref: ref,
                    heroId: widget.heroId,
                    bestand: _bruecke,
                  ),
                ),
          icon: const Icon(Icons.backpack_outlined),
          label: const Text('Inventar · Gegenstand benutzen'),
        ),
      ],
    ),
  );
}
