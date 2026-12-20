part of 'karto_spielansicht.dart';

extension _KartoSpieltischFokus on _KartoSpielansichtState {
  // Der Einstieg wechselt mit der Sitzung und behält denselben Navigationsweg.
  Widget _schnellaktionen(BuildContext context, HeroComputedSnapshot werte) {
    final gefecht = ref.watch(gefechtMitInitiativeProvider(heroId));
    final einstieg = GefechtEinstieg(
      heroId: heroId,
      werte: werte,
      bestand: bestand,
      aktion: aktion,
      vorBearbeitung: vorHeldenbearbeitung,
      hervorgehoben: true,
      stil: kartoSchnellaktionStil(context, context.karto.messing),
      knopfKey: const ValueKey('karto-spiel-gefecht'),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (gefecht != null) ...[
          KartoFlaeche(
            key: const ValueKey('karto-spieltisch-gefecht'),
            innen: const EdgeInsets.all(Abstand.weit),
            toenung: context.karto.messing.withValues(alpha: 0.1),
            child: Wrap(
              spacing: Abstand.block,
              runSpacing: Abstand.normal,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Runde ${gefecht.runde}',
                  style: Theme.of(context).textTheme.titel,
                ),
                if (gefechtsOffenerSchritt(gefecht) case final schritt?)
                  Text(schritt),
                einstieg,
              ],
            ),
          ),
          const SizedBox(height: Abstand.normal),
        ],
        KartoSpielaktionen(
          kuerzelHinweis: 'Strg K',
          gefecht: gefecht == null ? einstieg : null,
          onProbeSuchen: () => aktion(
            () =>
                bestand.probeSuchen(context: context, ref: ref, heroId: heroId),
          ),
          onRegeln:
              bestand.regelnNachschlagenVerfuegbar &&
                  ref.watch(catalogContentVisibleProvider)
              ? () => aktion(() => bestand.regelnNachschlagen(context: context))
              : null,
          onRast: () =>
              aktion(() => bestand.rast(context: context, heroId: heroId)),
          onSchaden: () => aktion(
            () => bestand.schadenErhalten(
              context: context,
              ref: ref,
              heroId: heroId,
            ),
          ),
        ),
        KartoZuletztGewuerfelt(
          protokoll: werte.state.diceLog,
          onWiederholen: (eintrag) => aktion(
            () => bestand.probeWiederholen(
              context: context,
              ref: ref,
              heroId: heroId,
              eintrag: eintrag,
            ),
          ),
        ),
      ],
    );
  }

  // Zeigt die unmittelbar benötigten Werte, bevor das freie Kachelraster beginnt.
  Widget _spieltischStand(
    BuildContext context,
    HeroComputedSnapshot werte, {
    required bool favoritenSichtbar,
  }) {
    final zustand = werte.state;
    final maxima = werte.derivedStats;
    final effekte = zustand.activeSpellEffects;
    return Padding(
      padding: const EdgeInsets.only(bottom: Abstand.block),
      child: Wrap(
        spacing: Abstand.block,
        runSpacing: Abstand.eng,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('LeP ${zustand.currentLep} / ${maxima.maxLep}'),
          Text('AuP ${zustand.currentAu} / ${maxima.maxAu}'),
          if (werte.resourceActivation.magic.isEnabled)
            Text('AsP ${zustand.currentAsp} / ${maxima.maxAsp}'),
          if (werte.resourceActivation.divine.isEnabled)
            Text('KaP ${zustand.currentKap} / ${maxima.maxKap}'),
          if (effekte.activeEffectIds.isNotEmpty ||
              effekte.instanzen.isNotEmpty)
            TextButton.icon(
              onPressed: () => aktion(
                () => bestand.effekte(context: context, heroId: heroId),
              ),
              icon: const Icon(Icons.auto_awesome_outlined, size: 18),
              label: const Text('Aktive Zaubereffekte'),
            ),
          if (favoritenSichtbar && werte.hero.probenFavoriten.isNotEmpty)
            TextButton.icon(
              onPressed: () => _vergroessern(KartoSpielkachelArt.proben),
              icon: const Icon(Icons.star_outline, size: 18),
              label: const Text('Lieblingsproben'),
            ),
        ],
      ),
    );
  }
}
