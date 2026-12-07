# House Rules v1 Mapping (DSA Excel)

Quelle: `Charaktersheet_DSA_mit_Hausregeln Hexe.xlsx`

## Implementierte Kernwerte

- LeP Max
  - Sheet: `Eigenschaften`
  - Excel-Hinweis: Formelbereich um `O20/P20`
  - App: `baseLeP = CEIL((KO + KO + KK) / 2)`, dann `+ mods.lep + bought.lep + min(level,21)`

- Au Max
  - Sheet: `Eigenschaften`
  - Excel-Hinweis: Formelbereich um `O21/P21`
  - App: `baseAu = CEIL((MU + KO + GE) / 2)`, dann `+ mods.au + bought.au + 2 * min(level,21)`

- AsP Max
  - Sheet: `Eigenschaften`
  - Excel-Hinweis: Formelbereich um `P22`
  - App: `baseAsp = CEIL((MU + IN + CH) / 2)`, dann `+ mods.asp + bought.asp + 2 * min(level,21)`

- KaP Max
  - Sheet: noch nicht eindeutig gemappt
  - App MVP: deterministischer Platzhalter `max(0, mods.kap + bought.kap)`

- MR
  - Sheet: `Eigenschaften` (MR-Berechnungsblock)
  - App: `baseMr = ROUND((MU + KL + KO) / 5)`, dann `+ mods.mr + bought.mr + ROUND(min(level,21) / 3)`

- Ini-Basis
  - Sheet: `Nahkampf`/`Rechner`-Bezug, Kernformel analog im Attributsatz
  - App: `CEIL((MU + MU + IN + GE) / 5) + mods.iniBase`

- GS, Ausweichen
  - MVP als Platzhalter mit Modifikator-Additionen (`base=0`) bis exakte Zellzuordnung fertig ist.

## Rundungsregeln

- Alle Formeln nutzen Dart-`ceil()`/`round()` entsprechend der aktuell gemappten Excel-Formeln.
- Negative Endwerte werden auf `0` geklemmt, wo es sich um Ressourcen-Maxima handelt.

## Magie-System

### Datenmodell

- **HeroSpellEntry**: Speichert ZfW (spellValue), Modifikator, Hauszauber-Flag, Begabungs-Flag, die konkret gelernte Zauber-Repräsentation (`learnedRepresentation`) samt Herkunftstradition (`learnedTradition`) sowie optionale heldenspezifische Text-Overrides pro aktiviertem Zauber; das Listenfeld `specializations` bleibt nur noch als Legacy-Kompatibilitaet bestehen.
- **HeroSpellTextOverrides**: Optionales Override-Objekt fuer importierte Zauberdetails (`aspCost`, `targetObject`, `range`, `duration`, `castingTime`, `wirkung`, `modifications`, `variants`) pro aktiviertem Zauber.
- **MagicSpecialAbility**: Name + optionale Notiz fuer magische Sonderfertigkeiten.
- **repraesentationsTraditionen** (`Map<String, String>`): Gewaehlte Tradition je
  Repraesentationskuerzel. Nur noetig, wenn ein Kuerzel mehrere Traditionen mit
  unterschiedlicher Leiteigenschaft traegt — aktuell ausschliesslich `Geo`
  (Herr der Erde → KL, Diener Sumus → IN, Wege der Zauberei S. 19).
- **HeroSheet** (schemaVersion 27): Enthaelt `spells` (Map<String, HeroSpellEntry>), `representationen`, `merkmalskenntnisse`, `magicSpecialAbilities`, `magicLeadAttribute`, strukturierte `talentSpecialAbilities`, `metaTalents` und `resourceActivationConfig`; Waffenmeisterschaften liegen in `combatConfig.waffenmeisterschaften`. Zauber-Eintraege koennen zusaetzlich `gifted`, `learnedRepresentation`, `learnedTradition` und `textOverrides` speichern.

### Regelfunktionen (`magic_rules.dart`, `learning_rules.dart`)

- **Verfuegbarkeit parsen** (`parseSpellAvailability`): Parst Strings wie `"Mag6, Hex3, Dru(Elf)2"` in strukturierte `SpellAvailabilityEntry`-Objekte.
- **Traditions-Extraktion** (`extractTraditions`): Gibt die Haupttraditions-Kuerzel zurueck (z.B. `['Mag', 'Hex']`).
- **Verfuegbarkeitsliste pro Held** (`availableSpellEntriesForRepresentations`): Liefert alle Availability-Eintraege, deren Haupttradition der Held besitzt. `Dru(Elf)2` bedeutet: ein Druide kann den Zauber in elfischer Repräsentation lernen; die Ziel-Repräsentation ist `Elf`, die Herkunftstradition `Dru`.
- **Availability-Formatierung** (`formatAvailabilityEntries`): Zeigt alle Verbreitungen eines Zaubers lesbar an, z.B. `"Elf 6; Dru -> Elf 2"`.
- **Lernkomplexitaeten** (`reduceLernkomplexitaet`, `effectiveTalentLernkomplexitaet`, `effectiveSpellLernkomplexitaet`): Nutzen die geordnete Skala `A* < A < B < C < D < E < F < G < H` und klemmen Reduktionen auf `A*`.
- **Effektive Steigerung** (`effectiveSteigerung`): Erhoeht die Basis zuerst um `+2`, wenn der Zauber in Fremdrepräsentation gelernt wurde, und reduziert danach additiv um je eine Stufe fuer Hauszauber, passende Merkmalskenntnisse und Begabung.
- **Merkmale parsen** (`parseSpellTraits`): Splittet Merkmale-Strings wie `"Eigenschaften, Elementar (Erz)"` in eine Liste.
- **MR-Hinweis für Zauberproben** (`describeSpellMagicResistanceProbe`): Leitet für die Detailanzeige aus expliziten MR-Modifikationstexten und dem Zielobjekt ab, ob die Magieresistenz in die Probe einbezogen werden soll. Da der Katalog den `(+MR)`-Probezusatz noch nicht strukturiert speichert, bleibt die Ableitung bewusst als Hinweis formuliert.
- **Talent-Maxima** (`computeTalentMaxValue`, `computeCombatTalentMaxValue`): Normale Talente nutzen die hoechste Probe-Eigenschaft, Kampftalente die feste Sonderregel `GE/KK` bzw. `FF/KK` plus `+3` oder `+5` bei Begabung.
- **Begabung/Unfähigkeit aus Vor-/Nachteilen** (`hero_begabung_rules.dart`): Katalogeinträge mit `lernspalte`-Wirkung verschieben die Spalte ihrer Ziele (Talent, Talentgruppe, Nah-/Fernkampf, Sprachen/Schriften, Zauber, Merkmal je Treffer, Ritualkenntnis). Begabung wirkt wie das Häkchen (eine Spalte, Maximum `+5`), Unfähigkeit verteuert um eine Spalte ohne Einfluss aufs Maximum. Abgeleitet, nicht gespeichert.
- **Magisches Meisterhandwerk** (`meisterhandwerk_rules.dart`, WdH S. 256, WdZ S. 37): Katalogeinträge mit `meisterhandwerk`-Wirkung erlauben bei Proben auf das gewählte Talent (höchstens fünf über alle Varianten) einen AsP-Einsatz: vorab +2 TaW je AsP bis zum doppelten TaW; nachträglich 1 AsP je fehlendem TaP zur Rettung (nicht bei Patzer, höchstens TaW) oder 1 AsP je TaP\* bis zur Höhe der TaP\*, darüber bis zum TaW 2 AsP + 1 Erschöpfung je TaP\*. Gebucht über den Ablauf `MeisterhandwerkEinsetzen`.
- **Ressourcen-Aktivierung** (`resource_activation_rules.dart`): Aktiviert Magie automatisch bei `AE`/`AsP`-Modifikatoren aus Rasse, Kultur, Profession oder Vorteilen und goettliche Ressourcen bei `KE`/`KaP`; beide Bereiche koennen pro Held manuell uebersteuert werden.
- **Rast & Regeneration** (`rest_rules.dart`): Liest relevante Vor-/Nachteile aus `vorteileText` und `nachteileText`, wertet `Regeneration I/II` aus Talent-SF sowie `Meisterliche Regeneration` aus magischen SF aus und berechnet Au-, LeP- und AsP-Regeneration inklusive KO-/IN-Proben, Krankheit, Umweltmodifikatoren und Abbau von `Ueberanstrengung` vor `Erschoepfung`.

### UI-Tab (Magie)

- **hero_magic_tab.dart**: Hauptdatei des Magie-Tabs im HeroWorkspaceScreen, aufgeteilt in Part-Files:
  - `magic_header_section.dart` — Repraesentationen (mit Traditionswahl bei
    mehrdeutigen Kuerzeln), abgeleitete Leiteigenschaft und Merkmalskenntnisse
  - `magic_special_abilities_section.dart` — Magische Sonderfertigkeiten verwalten
  - `magic_active_spells_table.dart` — Tabelle aktivierter Zauber (ZfW, Mod, gelernte Repräsentation, effektive Steigerung, Hauszauber, Begabung, Katalog-Varianten)
  - `magic_spell_catalog_table.dart` — Katalog-Zauber filtern, alle Verbreitungen anzeigen und mit Repräsentationswahl aktivieren
- Geschuetzte Langtexte wie `wirkung` und verschluesselte `variants` werden
  in der aktiven Zaubertabelle nur als Detail-Hinweis angezeigt und erst im
  Zauberdetaildialog entschluesselt; heldenspezifische Overrides bleiben direkt
  sichtbar.

### Katalog

- Zauber-Definitionen (`SpellDef`) kommen aus `magie.json` im Katalog.
- Vor- und Nachteile kommen aus `vorteile.json` und `nachteile.json` als
  `HeroTraitDef`. Die Heldenübersicht schreibt ausgewählte Einträge weiterhin
  als parserkompatible Textfragmente in `vorteileText` und `nachteileText`;
  bekannte Katalogfragmente werden aus `unknownModifierFragments`
  herausgefiltert. Regelwirkungen bleiben bewusst bei den bestehenden
  Parsern und Regelmodulen, statt alle DSA-Vor-/Nachteile vollautomatisch
  nachzubauen.
- `SpellDef` enthaelt neben Grunddaten auch Detailfelder aus `Liber Cantiones` wie `source` (erste Zauberseite), `targetObject`, `wirkung`, `modifications` und `variants`.
- Die importierten Langtexte werden fuer die Laufzeitdarstellung whitespace-normalisiert; PDF-Zeilenumbrueche werden nicht layoutgetreu uebernommen.
- Offensichtliche OCR-/Silbentrennungsfehler aus der PDF werden im Importer konservativ bereinigt.
- Im Magie-Tab zeigt der Detaildialog fuer aktivierte Zauber die effektiven Werte aus `SpellDef` plus optionalen `HeroSpellTextOverrides`; `source` bleibt dabei read-only. Merkmale und der abgeleitete MR-Hinweis werden immer aus dem Katalog angezeigt.
- Konstanten `kRepresentationen` und `kMerkmale` in `rules_catalog.dart` definieren die verfuegbaren Repraesentationen und Merkmale.

### Magische Sonderfertigkeiten: Voraussetzungen und Stufenketten

Alle Kettenstufen führen die unmittelbare Vorstufe als strukturierte Voraussetzung;
Verweise können den vollständigen Namen oder den Basisnamen mit `stufe` verwenden.
Das gilt auch für Stufen mit Traditionszusätzen und unnummerierte erste Stufen.
Ergänzt sind insbesondere Spontane Regeneration II–V, Meisterliche Zauberkontrolle II
und Semipermanenz II sowie die Zusatzpaket-Ketten Arkane Sensitivität I–II und
Zweihändiger Kampf I–III. Die Katalogmetadaten bleiben die verbindliche Quelle;
Namen werden zur Laufzeit nicht automatisch zu neuen Ketten verbunden.

Die Auswahl blendet magische/karmale Bereiche ohne effektive Magie-/Karmabefähigung
aus. Maßgeblich ist `computeHeroResourceActivation`, einschließlich manueller
Overrides, unabhängig vom aktuellen AsP-/KaP-Vorrat. Der je Held gespeicherte
Schalter „Unpassende Sonderfertigkeiten anzeigen“ hebt nur die Ausblendung auf.
Bestand und geplante Einträge bleiben sichtbar, ebenso die Voraussetzungen
sichtbarer Ziele als Referenzknoten. Erwerbsprüfung und Meisterentscheid bleiben
unverändert.

- Alle 105 Eintraege in `magische_sonderfertigkeiten.json` tragen den Block
  `voraussetzungen_struktur`; das Schema steht in `docs/technical_overview.md`
  Abschnitt 4.9. Der Freitext `voraussetzungen` bleibt die Anzeigequelle und
  wird bei belegten Katalogkorrekturen mit der Struktur abgeglichen.
- Drei Sammeleintraege wurden in Einzelstufen aufgeteilt. Die alten Namen
  bleiben als `alias_namen` der jeweils ersten Stufe erhalten, damit
  Bestandshelden weiterhin als Besitzer erkannt werden:

  | frueher | jetzt | `alias_namen` an Stufe I |
  |---|---|---|
  | `Eiserner Wille I / II` (200 AP / 300 AP) | `magsf_eiserner_wille_i` (200 AP), `magsf_eiserner_wille_ii` (300 AP) | `Eiserner Wille I / II`, `Eiserner Wille` |
  | `Dämonenbindung I / II (ZHB)` (150 AP / 250 AP) | `magsf_daemonenbindung_i`, `magsf_daemonenbindung_ii` | `Dämonenbindung I / II (ZHB)`, `Dämonenbindung` |
  | `Spontane Regeneration I–V` (300 AP pro Stufe) | `emsf_spontane_regeneration_i` bis `…_v`, KO-Schwelle 16/17/18/19/20 | `Spontane Regeneration I–V`, `Spontane Regeneration` |

- Bereits getrennte Paare bekamen nur die `kette`-Metadaten: Regeneration I/II,
  Matrixregeneration I/II, Meisterliche Zauberkontrolle I/II,
  Kraftlinienmagie I/II, Semipermanenz I/II sowie Aurapanzer / Aurapanzer II.
- Vier Eintraege sind als `nur_information` markiert, weil die zugehoerige
  Kenntnis ein eigenes Heldenfeld hat und nicht als Sonderfertigkeit gefuehrt
  wird: `magsf_repraesentation`, `magsf_ritualkenntnis_tradition`,
  `magsf_merkmalskenntnis_einzelnes_merkmal` und `magsf_zauberspezialisierung`.
  Sie bleiben im Picker nachschlagbar, haben dort aber keinen Schalter.
- Traditionsrituale können `{"art": "tradition", …}` und benannte
  `ritualkenntnis`-Bedingungen kombinieren. Traditionen werden auch aus
  Repräsentationen abgeleitet; allein erfüllen sie deshalb keine geforderte
  Ritualkenntnis. Kugelzauber und Odûn-Gaben haben zusätzlich Voraussetzungen
  je Variante. Ottagaldr hat keine pauschale Gildenmagier-Bedingung.

#### Katalogkorrektur magischer Voraussetzungen (11. Oktober 2026)

Umfang: ausschließlich `magische_sonderfertigkeiten.json` und Dokumentation;
keine Änderung an Dart, Tests oder den separaten Erwerbs-/Bindungsabläufen.
Alle 105 Einträge, IDs, Aliasnamen, Varianten, Stufenketten und AP-Kosten
bleiben erhalten. Nicht modellierte Bedingungen sind manuell zu prüfen;
ein `hinweis` innerhalb einer ODER-Gruppe ist keine automatische Sperre.

Die Quellen wurden über den DSA-MCP gelesen. Offizielle Regeln aus
**Wege der Helden** (WdH) und **Wege der Zauberei** (WdZ) sind von den
Hausregeln aus **Epische Stufen** getrennt:

| Betroffene Einträge | Korrektur / verbleibende Grenze | MCP-Quelle (Chunk-ID) |
|---|---|---|
| Repräsentation | Neun Repräsentationen; Schamanen, Derwische, Durro-Dûn, Zibiljas und Zaubertänzer haben grundsätzlich RK ohne eigene Repräsentation. Hinweis zur dritten Repräsentation enthält erneut 50 ZfP; eigener Erwerbsdialog unverändert. | WdH S. 290 (4824–4825); WdZ S. 19 (4986) |
| Bannschwert, Geber der Gestalt, Höhere Dämonenbindung, Hexenflüche, Schalenzauber, Stabzauber, Schuppenbeutel, Schlangenring-Zauber, Trommelzauber, Zaubertänze, Zibilja-Rituale, Zauberzeichen | Benannte RK-Bedingungen ergänzen die Tradition; RK-Alternativen per ODER, insbesondere RkW 11 bei Geber der Gestalt und Höherer Dämonenbindung. Beim Bannschwert gilt die nicht-metallische Einschränkung für Druiden **und** Geoden. Nicht eindeutig benannte schamanische RK bleibt Hinweis. | WdH S. 285–293 (4810, 4814–4816, 4826–4828, 4831, 4833–4834) |
| Druidische Dolchrituale | Geodischer Zugang nur Herr der Erde; RK Druide oder Geode erforderlich. Bann, Leib und Opferdolch nur Druiden; RkW und Zusatzbedingungen je Variante als Hinweis. | WdH S. 285–286 (4811–4812) |
| Druidische Herrschaftsrituale | RK Druide oder Geister Binden; schamanische Alternative nur Ferkina-/Trollzacker-Schamanen. Kultur und variantenabhängige Bedingungen bleiben manuell. | WdH S. 286 (4812) |
| Vertrautenbindung | Hexe, Geode **Diener Sumus**, Zibilja oder Goblin-Schamanin; jeweils passende RK, bei Goblin-Schamaninnen Geister Binden 7. Kultur/Profession bleiben Hinweis, der separate Bindungsablauf unverändert. | WdH S. 292 (4830) |
| Ottagaldr, Tanz der Mada | Unbelegte Gildenmagier-Sperre entfernt. Ottagaldr umfasst beteiligte Nichtzauberer; Lehrzugang und Gemeinschaft bleiben Hinweis. Tanz der Mada ohne Unstet, weitere Zugänge nach Meisterentscheid. | WdH S. 289, 291–292 (4823, 4828–4830) |
| Elementarharmonisierte Aura | Elementare Merkmalskenntnis **oder** elementare Begabung. Dämonische Kenntnisse/Begabungen, Pakt und der verbotene Vorteil Affinität zu Dämonen bleiben ausdrückliche manuelle Ausschlüsse; kein falsches Nachteilsverbot für diesen Vorteil. | WdH S. 286 (4812–4813) |
| Kugelzauber, Odûn-Gaben, Keulenrituale, Kristallomantische Rituale, Schalen-/Stab-/Schlangenring-Zauber, Schuppenbeutel, Trommelzauber, Zibilja-Rituale | Hinweise führen Variantenbeschränkungen, RkW-Schwellen und Vorrituale konkret auf. Kristallkraft Bündeln hat einen schamanischen Sonderzugang für Achaz-Schamanen. Keine automatische Prüfung der ausgewählten Variante. | WdH S. 287–293 (4817–4819, 4823, 4826–4828, 4831, 4834) |
| Freizauberei | CH statt KL nur bei eigeborenen Hexen; strukturierte Eigeboren-/Hexen-Alternative. IN-26-Alternative verlangt IN als Leiteigenschaft, diese Zuordnung bleibt Hinweis. Kenntnisse/Zauber betreffen das gewählte Merkmal; ZfW 12 nur für ausschließlich fremdrepräsentierte Zauber. | Epische Stufen S. 38 (25772) |
| Arkane Meisterschaft, Elementaraspekt, Infinitum-Runen, Meisterlicher Artefaktschmied, Merkmalsgroßmeister | Passende Merkmals-/RK-Zuordnung und dynamische Schwellen ausdrücklich manuell prüfen. Namenlose RK 18 bei Infinitum-Runen durch einen zutreffenden Hinweis ersetzt. Artefaktschmied: IN-Alternative nur Elfen; Summe 40 und ARCANOVI-Variante weiterhin Hinweis. Merkmalsgroßmeister: zusätzliche Eigenschaft ist die andere aus KL/IN. | Epische Stufen S. 35–41, 49 (25769–25772, 25774, 25782) |
| Pfad der Uralten, Sirenensang | Weitere Käufe erhöhen nur die IN-Anforderung, KO bleibt 15. Sirenensang: Singen 22 oder Wohlklang mit Singen 17, zusätzlich Zweistimmiger Gesang. | Epische Stufen S. 49–50 (25782–25783) |
| Elementarbund, Abspaltung, Astraler Zugriff, Vertiefter Bund, Zauberbund | Nicht `nurEpisch` (die Hausregel erlaubt auch nicht-epische Symbionten), gesperrt über `epic_rules_v1.magic_sf`. MR, 10.000 Gesamt-AP, Eigenschaftssummen, Dschinn-Loyalität und Geweihten-Ausschluss bleiben Hinweis. Repräsentation, Loyalitätsprobe und Dschinn-Steigerung sind nicht modelliert. | Epische Stufen S. 69–73 |
| Symbiontenzauber: Elementare Einheit, Elementares Werkzeug, Erwachen der Elemente, Faust des Elements | In `magie.json` mit `ruleMeta.sourceKey` `epic_rules_v1.magic_sf`, ohne `availability` (keine Repräsentation im Katalog), `steigerung` = Komplexität. Lernschwierigkeit als Hauszauber, Bindung an die SF und das eigene Element stehen nur im Wirkungstext; Faust des Elements ist ein Eintrag für alle sechs Elemente, keine `kHexalogien`-Gruppe. | Epische Stufen S. 74–76 |

Der Quellenbereich des Merkmalsgroßmeisters reicht bis **S. 49**, einschließlich
seiner Voraussetzungen; `seite`, `quelle` und der Citation-Locator wurden
abgeglichen. Die übrigen epischen Seitenangaben waren bereits passend.
Zauberzeichen steht in WdH auf S. 293. Zusatz-Vorstufen bei Meisterlicher
Zauberkontrolle II und Semipermanenz II bleiben die oben dokumentierte
**Projektkonvention**; die gelesenen WdH-Voraussetzungsblöcke auf S. 289/291
(4822/4827) nennen Stufe I nicht ausdrücklich. Das ist keine neu belegte
Regelbuchvoraussetzung.

**Noch umzusetzen, nicht durch diese Katalogkorrektur erledigt:**

- **Voraussetzungen je ausgewählter Variante:** gemeinsamer Daten-/Prüfpfad
  für Kugelzauber, Dolch-/Herrschafts-/Keulen-/Kristallrituale, Odûn-Gaben,
  Schalen-/Stab-/Schlangenring-Zauber, Schuppenbeutel, Trommelzauber und
  Zibilja-Rituale; einschließlich RkW, Vorritualen und Sonderzugängen.
- **Zaubererarten:** Z/H/V/B (und G bei Exorzist) aus WdH S. 284 (4807)
  sind keine Repräsentationslisten. Zulassung strukturiert modellieren;
  eingeschränkte Viertelzauberer-Ausnahmen separat behandeln. Die Katalognamen
  und epischen Z/ZH-Zulassungen sind derzeit keine vollständige Prüfung.
- **Kultur, Profession, Gemeinschaft:** Ferkina-/Trollzacker- und
  Goblin-Schamaninnen, Achaz-Schamanen, Hexennächte, geodische Gemeinschaft,
  Ottagaldr und Lehrzugänge tatsächlich prüfen. Bis dahin können trotz
  konkretem Hinweis zu breite Freigaben bestehen. Ottagaldr und Tanz der Mada
  können außerdem durch die allgemeine Magiebereich-Sichtbarkeit für profane
  Helden verborgen bleiben; diese UI-Regel wurde nicht geändert.
- **Dynamische/bedingte Werte:** weitere Käufe bei Arkane Meisterschaft und
  Pfad der Uralten; Element-/Merkmalszuordnung bei Elementaraspekt und
  Merkmalsgroßmeister; IN-Leiteigenschaft, 2.500-AP-Summe und Zaubermengen
  bei Freizauberei; Attributsumme und Semipermanenz-ZfW beim Artefaktschmied;
  passende RK bei Infinitum-Runen. Die fehlenden Bedingungen brauchen
  gezielte Unterstützung im Regelmodul, keine Namensheuristik im Widget.
- **Dämonische Ausschlüsse:** Elementarharmonisierte Aura benötigt ein
  Vorteilsverbot für Affinität zu Dämonen, Ausschlüsse dämonischer
  Merkmalskenntnisse/Begabungen und eine Paktprüfung. Der aktuelle Parser
  unterstützt kein `vorteil_verboten`; daher bleibt dies ein Hinweis.
- **Ritualkenntnis-Abgleich:** Der aktuelle Wertprüfer gleicht benannte RK
  textuell ab, nicht über die Traditionsalias-Tabelle. Unterschiedliche
  Benennungen freier Ritualkategorien können falsch negative Ergebnisse
  liefern; insbesondere schamanische Teilfertigkeiten gezielt auflösen.
- **Elfische Zauberkontrolle:** eingeschränkte Kenntnis aus der elfischen
  Repräsentation für höhere SF nur berücksichtigen, wenn die damit verwendeten
  Zauber ebenfalls elfisch gesprochen werden (WdH S. 292, 4831–4832).
- **Eigene Magiedialoge:** die vollständige Prüfung beim Erwerb von
  Repräsentationen, Merkmalskenntnissen und Zauberspezialisierungen ist
  gesondert abzugleichen; deren `nur_information`-Katalogeinträge ersetzen
  keine Prüfung im zugehörigen Ablauf.

**Validierung am 11. Oktober 2026:** `flutter analyze` ohne Befunde;
139 bestehende Tests aus Katalog-/Schema-, Voraussetzungsauswerter-,
Traditions-/Heldenkontext-, Varianten- und Stufenkettenprüfungen bestanden
(`--concurrency=1`, acht Testdateien). Zusätzlich geprüft: 105 eindeutige
Einträge, ausschließlich bekannte Bedingungsarten, keine namenlosen
RK-Bedingungen, korrekte UTF-8-Texte sowie unveränderte IDs, Namen,
Aliasnamen, Varianten, AP-Kosten und Ketten. Keine Vollsuite und keine
Behauptung vollständiger automatischer Prüfung der oben offenen Regeln.

### Allgemeine Sonderfertigkeiten: Voraussetzungen

- Alle 26 Eintraege in `allgemeine_sonderfertigkeiten.json` tragen
  `voraussetzungen_struktur`. Sie kommen mit den bestehenden Bedingungsarten
  aus; neue brauchte es nur fuer den Kampfkatalog.
- Unpruefbares bleibt `hinweis`: die Aufenthaltsdauern bei Akklimatisierung,
  Gelaendekunde und Ortskenntnis, das Speziallabor bei Permanente Traenke, die
  Eigenschaftssumme bei Vollendetes Handwerk sowie die variantenabhaengigen
  Forderungen von Berufsgeheimnis und Faelscher.
- `easf_sumus_kind` nutzt eine Oder-Gruppe mit Und-Zweig fuer die Regel „KO 20
  (18 bei Resistenz gegen Krankheiten)".
- `easf_geist_ueberwaeltigen` verlangt laut Regelwerk die SF
  `Gefuehle vermitteln`, die es im Katalog nicht gibt — bleibt `hinweis`.

### Kampf-Sonderfertigkeiten: Voraussetzungen und Stufenketten

- Alle 87 Eintraege in `kampf_sonderfertigkeiten.json` tragen
  `voraussetzungen_struktur` (240 Bedingungen).
- Fuenf Bedingungsarten kamen dafuer hinzu, weil der Kampfkatalog als einziger
  ueber die SF-Kataloge hinaus verweist: `basiswert` (AT/PA/FK/INI),
  `manoever`, `waffenmeister`, `nachteil` und `rasse_verboten`.
- Fuenf Ketten: `ausweichen` (I–III), `ruestungsgewoehnung` (I–IV, Stufe IV ist
  der epische `esf_ruestungsgewoehnung_iv`), `schildkampf`, `parierwaffen` und
  `beidhaendiger_kampf` (je I–II).
- Die 23 Waffen-Grossmeister verlangen je `waffenmeister` auf ihr Kampftalent
  plus `TaW 24`. Zwei Namen weichen vom Eintragsnamen ab, weil der Talentname
  im Katalog anders lautet: `Zweihandhiebwaffen` → `Zweihand_Hiebwaffen`,
  `Zweihandschwerter` → `Zweihandschwerter_Säbel`.
- `Waffenmeister (Schild)` (Schildmeister, Fortgeschrittene Monsterparade)
  bleibt pruefbar, obwohl es kein Schild-Kampftalent gibt: Der Pruefkontext
  liest auch die freie Gattungsangabe `weaponType`.
- Bewusst `hinweis` statt Struktur: `Maximale BE 0/1` (Anwendungs-, keine
  Erwerbsbedingung), die AP-Schwelle des Waffenmeisters, der
  Eigenschaftsaufschlag der Grossmeister und die Stufen II/III der
  Meisterlichen Waffenfuehrung (ein Eintrag, drei Stufen im Text).
- Offene Regelwerks-Luecke: `Zweihaendiger Kampf III` wird von
  `esf_zweihandmeister` und `esf_fortgeschrittene_monsterparade` verlangt, hat
  aber weder unter den Kampf-SF noch unter den Manoevern einen Katalogeintrag.
- Die Freitexte schreiben das Sinnestalent uneinheitlich: `ksf_blindkampf`
  nennt `Sinnenschaerfe`, `esf_projektilblock` `Sinnesschaerfe`. Beide
  Freitexte bleiben als Regelwerkszitat stehen; der Strukturblock nutzt in
  beiden Faellen `Sinnesschaerfe`, weil das Talent im Katalog so heisst.

## Rast im Workspace

- Der breite Workspace-Inspector zeigt eine Lagerfeuer-Aktion `Rast`.
- Der Rast-Dialog unterstuetzt `Ausruhen`, `Schlafphase` und `Bettruhe`.
- KO- und IN-Proben, Wuerfe und Umweltmodifikatoren werden direkt im Rast-Fenster erfasst; das Ergebnis wird gesammelt in `HeroState` gespeichert.

## Wichtige Hinweise

- Farbmarkierungen (`B4C6E7`, `E7E6E6`) werden nicht allein fuer die Logik genutzt.
- Zellen werden explizit pro Formelbereich gemappt.
