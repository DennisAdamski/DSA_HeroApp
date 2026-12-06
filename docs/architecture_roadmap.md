# To-do-Liste: Weiterentwicklung der Heldenverwaltung

Stand: 17.11.2026. Diese Liste führt **nur Status und offene Punkte**. Abgenommene
Aufgaben und der Verlauf der Teilstände stehen unverändert im
[Archiv](archiv/README.md); Verweise wie „ARCH-05 Teilstand (3)“ in Code und
Dokumentation meinen den dortigen Text.

Grundlage ist die Diskussion „Wenn du die App komplett neu bauen würdest, was
würdest du anpassen?“ (18.09.2026) mit sieben Vorschlägen (ARCH-01 bis ARCH-07)
und dem fachlichen Ausbau MAG-EFF und TRANK. Vor einer Umsetzung den jeweiligen
Ist-Zustand erneut prüfen und den konkreten Teilumfang festlegen.

## Kurzüberblick (17.11.2026)

| Bereich | Erledigt | Teilweise / offen |
| --- | --- | --- |
| Architektur (ARCH) | 01 bis 06 abgenommen; alle manuellen Prüfungen erledigt (18.11.) | 04 ebenfalls abgenommen (Lernregel-Reste zurückgestellt); 07 begleitend |
| Fachlicher Ausbau | MAG-EFF: 17 Zauberprofile; TRANK: Teilstände 1 und 2 | weitere Zauber zurückgestellt; Elixiere, Verbandszeug offen; Kräutersuche als Regelfunktion und Kachel in der Spielansicht (Wildnis, seit 12.–14.11.2026); Nahrungsbeschaffung (Nahrung sammeln, Pirsch-/Ansitzjagd, Tierfallen, Angeln, Speerfischen) in derselben Kachel (23.11.2026), Rationen ins Inventar und Geschossverlust (24.11.2026); Hetzjagd, gefundene Kräuter ins Inventar und Funde von Hand eintragen für am Tisch ausgespielte Proben (26.11.2026) |
| Spielabend (SPIEL) | 01 bis 07 | – |
| Weitere Themen | Gefecht, Gefechtslage 1–7, Reittiere P1, Vertraute V1/V2, Reiseroute Stufe 1 und 2 (Kartenbild live), Gruppen v2, Feedback, Redesign R1–R3, Aufräumserie REV-01–16 | siehe [Weitere Themen](#weitere-themen-stand-05112026) |

**Stand 18.11.2026:** Die manuelle Prüfsitzung (zwei Geräte bzw. Konten gegen
echtes Firebase) ist abgeschlossen: ARCH-02, ARCH-04 (Gruppenvorgabe), ARCH-06
und die Plattformprüfungen aus ARCH-07 sind bestanden; ARCH-04 ist abgenommen.
Alle Spielabend-Punkte (SPIEL-01 bis 07) sind erledigt. Fachlich bleiben nur die
zurückgestellten Ausbauthemen (MAG-EFF, TRANK, Reittiere P2/P3, Vertraute V3b/V3c,
Reiseroute, Gruppen v2) und die optionalen Lernregeln aus ARCH-04.

## Fachlicher Ausbau: MAG-EFF – Zaubereffekte

- [ ] **MAG-EFF – Zauberwirkungen auf Charaktere im Kampf und Spielgeschehen integrieren.**
  Recherche und Arbeitspakete: [Umsetzungsplan](zaubereffekte_integrationsplan.md)
  (Screening aller 288 Katalogzauber, Quellenbelege, Pakete MAG-EFF-01 bis -06).
  Voller bisheriger Statustext: [Archiv](archiv/mag-eff-trank.md).
  **Stand 16.10.2026:** 17 Zauberprofile umgesetzt (`spell_effects.json`):
  Axxeleratus, Attributo, Armatrutz, Fulminictus (Bestand); Blitz, Plumbumbarum,
  Adlerauge, Falkenauge, Psychostabilis, Ängste lindern, Gardianum, Balsam,
  Hexenspeichel, Ruhe Körper, Karnifilo, Seidenzunge, Lach dich gesund.
  Quellenbezogene `SpellEffectInstance`, Probenbeiträge, Verbrauch, Schutzvorrat
  und Heilereignisse stehen.
  **Zurückgestellt (Entscheidung 16.10.2026): alle weiteren Zauber bleiben
  offen** und werden zu einem anderen Zeitpunkt aufgenommen. Nächste
  Kandidaten laut Plan: Duplicatus, Klarum Purum und Folgetick-Profile
  (MAG-EFF-05); Hexenkrallen, Elementarpfeile, Eiseskälte, Horriphobus, Band und
  Fessel (MAG-EFF-06).
  **Befunde der Bestandszauber (Regelauftrag 19.10.2026,
  [Prüfprotokoll](zaubereffekte_integrationsplan.md#regelauftrag-bestandsbefunde-19102026)):**
  - [x] Armatrutz: zusätzlicher RS höchstens ZfW/2 (aufgerundet) als
    Begrenzungsschritt der RS-Herleitung; der gespeicherte Wert bleibt. Kosten
    jetzt mit abgerundeten Endkosten (Buchbeispiel 13 AsP). *(19.10.2026)*
  - [x] Axxeleratus: Athletik-TaW für Sprint/Sprung als Schalter in der
    Athletik-Probe (gesteigerter TaW ein zweites Mal). *(19.10.2026)*
  - [x] Blitz: Fernkampf um ZfP* erschwert, als Schritt im FK-Wert der Waffe
    (Vorschau und Gefecht). *(19.10.2026)*
  - [x] Karnifilo: MU/KK +5, KL/CH −5 nur für Proben, TP/KK, INI- und
    FK-Basis; AT/PA fest. *(19.10.2026)*
  - [x] **Tischregel Rundung (Nutzer, 18./19.10.2026)** angewandt: Kosten
    werden abgerundet, alle übrigen Werte aufgerundet, ausgenommen die MR; bei
    halbierten Abzügen wird der **Betrag** aufgerundet (Entscheid 20.10.2026,
    `halbiertAufgerundet`). Blitz mit Blindkampf rechnet jetzt alle Abzüge
    halbiert (Konzentrationsstärke halbiert die Zauberproben, beide zusammen
    nur einmal), Blitz-Dauer ZfW/2 Aktionen als Vorschlag, Attributo schlägt
    ZfP*/3 vor, Karnifilo nennt die Erschöpfung ZfP*/2 als Zahl (Hinweis,
    keine Buchung). Corpofesso bleibt mit allen weiteren Zaubern
    zurückgestellt. *(20.10.2026, Commit `5c1ecf2c`)*
  - [x] Armatrutz-Grenzhinweis im Gefecht-Wirkdialog (`gefechtsArmatrutzWerte`
    mit `grenze`). *(20.10.2026)*
  - [x] Karnifilo: Wunden mindern AT/PA (auch Armwunden) nicht und machen nicht
    kampfunfähig (`wundEffekteImKampfrausch`); FK, INI-Basis, GS und
    Probenverluste bleiben. *(20.10.2026, `test/rules/karnifilo_wunden_test.dart`)*

- [ ] **TRANK — Trankdefinitionen aus den Regelbüchern in einen Katalog übernehmen.**
  Ziel: die wichtigsten Tränke und Heilmittel mit Regelwerten und Belegen als
  Katalog (`alchimika.json`), damit Inventar, Anlegen und Anwenden daraus
  vorbelegen. Voller bisheriger Text: [Archiv](archiv/mag-eff-trank.md).
  **Stand 16.10.2026:** Teilstand 1 (sechs Mittel, Editoranbindung,
  `Vitalwirkung` als Vorbelegung) und Teilstand 2 (acht Elixiere der Tugenden
  über MAG-EFF-Instanzen, `ElixierEinnehmen`) sind umgesetzt.
  **Teilstand 3 und 4 (27.11.2026):** Mutelixier-Brechreiz (Schalter „Probe
  misslungen“ → Elixier erbrochen, keine Wirkung), Kleptomanie 7 als Zustand auf
  Zeit (Hinweis-Instanz ohne Rechnung), Hinweis bei Mehrfacheinnahme, acht
  Wandlungselixiere, Zaubertrank, vier Heilkräuter und drei Wundverbände
  (`zustaende`, `einnahmeProbe`, `lepWurf`; Details in
  [inventar_ausruestung.md](hinweise/inventar_ausruestung.md)).
  **Entschieden:** Hausregel-Abweichungen als eigenes Paket entfallen: Die
  Hausregeln (Epische Stufen S. 29, 31 f.) ändern Tränke und Wundbehandlung nur
  über Sonderfertigkeiten, keine Katalogwerte eines Mittels; ein Paket bräuchte
  erst Alchimika als patchbare Sektion im Resolver.
  **Offen:** Mibelsucht (Krankheit, 50 % bei Gewandtheit öfter als einmal pro
  Monat, WdA S. 40) nur als Text; Elixier gegen Verfall (Lebensjahre, keine
  Dauer) und Retro-Elixier (wirkt auf Kadaver, Dauer in Wochen bis Jahren, die
  `SpellDurationUnit` nicht kennt), Brandsalbe/Heilkräuter der Zoo-Botanica; Nachwirkungen („am
  nächsten Tag“) bleiben Text. Nicht Teil: Brauen, Rezepturenerwerb, Labor.
  Belege je Eintrag mit Buch und Seite, nichts ohne Beleg.

## Spielabend: Vorschläge aus dem Spielerdurchgang (23.10.2026)

Herkunft: Durchgang der Spielen-Ansicht auf `heldensync-test.web.app` aus
Spielersicht (Dialoge Probe suchen, Rast, Schaden erhalten, Regeln, Effekte
verwalten geöffnet, nichts bestätigt). **Nicht geprüft:** Gefecht beginnen und
Inventar. Die Punkte sind Beobachtungen der Oberfläche, **keine Entscheidungen**
und nicht gegen den Code geprüft. Vor einer Umsetzung Ist-Zustand prüfen und den
Teilumfang festlegen. Nach Wichtigkeit sortiert.

- [x] **SPIEL-01 — Talente und Zauber in Reichweite.** Beobachtung: Die Probensuche
  startet mit der Liste „Eigenschaften“; Talente und Zauber nur über Tippen oder
  Strg+K, keine „Zuletzt gewürfelt“-Chips oder Favoriten. Eigenschaften und
  Vor-/Nachteile (als Fließtext) belegen Platz, den man im Spiel selten braucht.
  **Umgesetzt:** Streifen „Zuletzt gewürfelt“ (bis zu sechs verschiedene Proben,
  neueste zuerst, abgeleitet aus dem Würfelprotokoll; ein Tipp wiederholt die
  Probe im normalen Probendialog; `zuletzt_gewuerfelt_rules.dart`, 24.10.2026).
  Angepinnte Favoriten gab es schon vorher (Abschnitt „Häufige Proben“, Stern in
  der Probensuche, `HeroSheet.probenFavoriten`, 22.10.2026, siehe
  [redesign_acceptance.md](redesign_acceptance.md)). Die Vor-/Nachteile stehen
  am Ende der Hauptspalte und lassen sich ein- und ausklappen (eingeklappt je
  Art eine Zeile, aufgeklappt jeder Eintrag mit Wirkung; geräteweit gemerkt in
  `AppSettings.merkmaleAufgeklappt`, kein Sync, 01.11.2026). Details in
  [ui_oberflaeche.md](hinweise/ui_oberflaeche.md). Bewusst offen: Das Protokoll
  hält nur 50 Einträge, ältere Proben fallen aus dem Streifen.
- [x] **SPIEL-02 — Gegenstände und Geld im Spiel.** Beobachtung: Auf der Spielen-Seite
  weder Dukaten noch Munition, Tränke oder Proviant; zur Belastung nur der
  Eintrag im Zustand-Block. Vorschlag: Block „Dabei“ mit Geld, Munition und
  Verbrauchbarem (+/−); ein Trank wendet beim Benutzen Effekt und Menge
  gemeinsam an (Anknüpfung an die TRANK-Pakete). Schreibwege nach den harten
  Regeln (frisch schreiben, ein Dokument je Ablauf).
  **Teilstand 01.11.2026:** Block „Dabei“ mit Geldstand (Münzschritte D/S/K,
  Dialog „Betrag ändern“) und Verbrauchsgegenständen mit −/+ in der
  Spielansicht; jeder Klick schreibt frisch und ändert nur sein Feld
  (`spiel_dabei_rules.dart`, `karto_dabei_abschnitt.dart`, Details in
  [ui_oberflaeche.md](hinweise/ui_oberflaeche.md)). **Trank benutzen
  (01.11.2026):** Einträge mit Vitalwirkung oder Katalogelixier tragen im Block
  „Benutzen“; es öffnet denselben Dialog wie das Gefechtsinventar
  (`gefechtsVitalwirkung`, Anwenden bzw. Einnehmen), der Wirkung und Stück
  selbst bucht. **Munition (07.11.2026):** Abschnitt „Munition“ mit −/+ je
  Geschoss benannter Fernkampfwaffen. Der Kampf-Slot führt den Bestand,
  geschrieben wird nur `RangedProjectile.count` über `mitMunitionsSchritt`
  (`mitKampfAenderung` + `mitGeschossSchritt`, vom gespeicherten Wert); das
  Inventar gleicht `updateHero` ab. Während eines laufenden Gefechts ist die
  Munition im Block gesperrt, weil das Gefecht Ladezustand und Schuss am
  Bestand führt (Tests in `spiel_dabei_rules_test.dart` und
  `karto_dabei_abschnitt_test.dart`). **Belastung (10.11.2026):** Abschnitt
  „Belastung“ im Block: getragenes Gewicht gegen die Tragkraft (WdS S. 144:
  TK = KK in Stein; Last mit halbem Gewicht für alles, was eng am Körper
  getragen wird (Rüstung, Kleidung, getragene Ausrüstung, Waffen in den Händen)
  und mit dem Gewicht des Geldes, BE-Folge und Hinweise, dauerhafte
  Tragkraftquellen wie die Bärenrune (`HeroSheet.tragkraftBoni`, nur
  Dauerhaftes, keine Kurzzeitzauber), epische KK-Haupteigenschaft × 1,5, dazu
  Erschöpfung und Überanstrengung mit −/+ (`tragkraft_rules.dart`,
  `tragkraft_rules_test.dart`, Details in
  [ui_oberflaeche.md](hinweise/ui_oberflaeche.md)). **Begleiter (10.11.2026):**
  Verbrauchsgegenstände, die Begleiter tragen, stehen je Begleiter im Block
  und zählen mit −/+ (ohne „Benutzen“; `dabeiBegleiterVerbrauch`). **Grenze:**
  die optionale Reiseregel „BE aus zusätzlicher Last je 25 %“ (Erschöpfung im
  Marsch) ist nicht eingerechnet. SPIEL-02 damit abgeschlossen.
- [x] **SPIEL-03 — Zustände und Dauer.** Beobachtung: „Aktive Effekte“ kennt Zauber,
  aber keine schnellen Marker für Betäubung, Furcht oder Schmerz; der
  Kampfrundenzähler ist flüchtig und zählt keine Effektdauern herunter.
  **Umgesetzt 18.11.2026** (Details in [ui_oberflaeche.md](hinweise/ui_oberflaeche.md)):
  eigene Kachel „Zustandsmarker“ (`KartoSpielkachelArt.marker`, hinter „Zustand“)
  mit freien Markern, optionaler Dauer in Runden, Notiz und Namensvorschlägen
  (Betäubung, Furcht, Schmerz, Verwirrung, Lähmung, Blind). Neues Modell
  `ZustandsMarker` (`id`, `name`, `rest`, `notiz`) in
  `HeroState.zustandsmarker`, nur bei Belegung im JSON (Hash-Pins und
  Bestandshelden unverändert); die Regeln stehen in
  `lib/rules/derived/zustandsmarker_rules.dart` (höchstens 30 Marker, Dauer
  0 bis 999). **Ohne Regelautomatik:** ein Marker ändert keine Werte oder
  Proben, „Nächste Runde“ in der Kachelkopfzeile zählt die Dauer aller
  laufenden Marker um eins herunter, ein abgelaufener Marker (0) bleibt stehen,
  bis er entfernt wird. Jeder Schritt schreibt frisch nur die Markerliste
  (`updateHeroState`) und zählt vom gespeicherten Wert. Sync: Die Liste fließt
  über die Marker-ID zusammen, `rest` ist Zähler (`zaehlerInMaps`; zählen beide
  Geräte, gilt jeder Schritt). **Bewusst nicht gebaut:** ein persistenter
  Rundenzähler und die Kopplung an den flüchtigen Gefechtsrundenwechsel (zwei
  Geräte oder ein Doppelklick würden doppelt zählen, bei Gruppeninitiative
  müssten mehrere Zustände geschrieben werden); die Kachel zählt deshalb
  eigenständig, die Runde zählt der Spieler. Tests:
  `test/domain/zustands_marker_test.dart`, `test/rules/zustandsmarker_rules_test.dart`,
  `test/ui2/spielen/karto_marker_kachel_test.dart`.
- [x] **SPIEL-04 — Regelnachschlag ohne Vorarbeit.** **Abgeschlossen 18.11.2026:**
  Prüfung auf der Produktions-Site bestanden (Nutzer); die inhaltliche Durchsicht
  und der Ausbau des Kompendiums laufen als laufende Redaktion weiter
  ([kurzregeln_redaktion.md](kurzregeln_redaktion.md)). **Teilstand 23.10.2026
  (Cloud-Weg, auf der Test-Site geprüft):** Entscheidung: Anbieten erst
  nach dem Entsperren, nur mit Login, Laden im Hintergrund. Gebaut:
  `dsa-rules-cli publish` (Fassung ohne Vektoren und Quellpfade, gzip, rund
  47 MB), Cloud Function `rulesIndexApi` (Konto, App Check, Passwortnachweis,
  signierte URL), Hintergrundlader mit Fortschritt im Dialog, Gating der drei
  Einstiege; Details in
  [mcp_dsa_rules.md](mcp_dsa_rules.md#veröffentlichen-über-die-cloud-spiel-04).
  **Eingerichtet und geprüft am 23.10.2026:** Secret `RULES_INDEX_PROOF`,
  Signierrecht, Storage-Regeln und `rulesIndexApiTest` sind live, die erste
  Fassung (`index-2ee077a64054`, 47,2 MB) liegt in `rules/`. Auf
  `heldensync-test.web.app` (entsperrt, angemeldet) lief der Hintergrund-
  Download bis 117 von 117 MB, die Suche öffnete sich von selbst und lieferte
  Treffer, nach dem Neuladen blieb die Wissensbasis erhalten. **Produktion
  (18.11.2026):** `rulesIndexApi` ist deployt und freigeschaltet
  (`RULES_INDEX_PRODUCTION_ENABLED=true`), der Web-Build auf
  `heldensync-ccf0b.web.app` trägt die Produktions-URL, die Prüfung dort ist
  bestanden. Desktop läuft über den lokalen Index (App Check kennt dort nur den
  Debugprovider). **Teilstand davor:**
  Leerzustand des Regeln-Dialogs überarbeitet (Server-Download als Hauptweg,
  ehrlicher Hinweis ohne Server, Stand der Wissensbasis, Download auch auf Web
  mit Verweis auf den Upload bei CORS-Fehler; Details in
  [plattform_werkzeuge.md](hinweise/plattform_werkzeuge.md)). **Kompendium
  umgesetzt 23.10.2026:** Reiter „Kurzregeln“ (Standard) im Regel-Nachschlag
  mit 67 eigenen Kurzfassungen aus Basisregelwerk, Wege des Schwerts, Wege der
  Zauberei und Errata, je mit Buch- und Seitenbeleg, offizielle Regel und
  Hausregel getrennt, v3-verschlüsselt (`kurzregeln.json`); läuft offline auch
  auf Mobil. Aufbau, Redaktionsablauf und bewusste Lücken (Furcht, Sucht) in [kurzregeln_redaktion.md](kurzregeln_redaktion.md).
  **Ausbau 06.12.2026:** acht weitere Einträge (75 gesamt): Waffenloser Kampf,
  Kälte, Hitze und Feuer, Ersticken, Durst und Hunger, Gifte, Krankheiten,
  Wundfieber (WdS, mit DSA-MCP belegt). Zweiter Ausbau am selben Tag:
  25 weitere Einträge (100 gesamt) mit den bisher ausgelassenen Manövern,
  Beidhändigem Kampf, Halbschwert, Trefferzonen, Gezieltem Schlag und Schuss,
  waffenlosen Stilen und Manövern sowie Listen zu Giften und Krankheiten.
  **Offen:** inhaltliche Durchsicht der Einträge am Spieltisch und Ausbau um
  weitere Themen; optional ein Aktualisierungsweg über Firestore. Beobachtung
  (zum Stand davor): „Regeln“ verlangt
  zuerst den manuellen Upload der `index.sqlite`; am Spieltisch, besonders auf
  Tablet oder Handy, praktisch eine Sackgasse. Vorschlag: mitgeliefertes
  Regel-Kompendium aus eigenen Zusammenfassungen (Option C in
  [spielmodus_konzept.md](spielmodus_konzept.md#24-regel-nachschlag-in-der-app));
  keine Volltexte offizieller Regelwerke im Klartext (harte Regel 13).
- [x] **SPIEL-05 — Würfelprotokoll.** Beobachtung: lange Liste ohne Trennung nach
  Spielabend oder Datum, nur Uhrzeit, bei 3W20 nur das erste Ziel und keine
  TaP*. **Umgesetzt 23.10.2026** (Details in
  [ui_oberflaeche.md](hinweise/ui_oberflaeche.md)): Gliederung nach Spielabend
  (Pause über sechs Stunden, Überschriften nur ab zwei Abenden), neue additive
  Felder `zielwerte` und `restpunkte` am `DiceLogEntry` (Anzeige „Ziele:
  13/12/14 | TaP*: 4“, nur für neue Würfe), „Nochmal würfeln“ an Eigenschafts-,
  Talent-, Zauber- und Kampf-Schnellproben über den normalen Probendialog mit
  aktuellen Werten. **Grenzen:** das Protokoll hält weiter höchstens
  `HeroState.diceLogMax` (50) Einträge, ältere Abende fallen heraus; beim
  Wiederholen gehen die damaligen Situationsmodifikatoren verloren; Gefechts-
  aufträge, Schaden und Rast lassen sich nicht wiederholen.
- [x] **SPIEL-06 — Notizen auffindbar machen.** Beobachtung: Notizen und Personen
  sind schnell angelegt, aber nicht durchsuchbar und nicht Ort oder Quest
  zugeordnet. Entscheidung 23.10.2026: Suche über **alle** Abenteuer (das
  laufende zuerst) und, statt freier Schlagworte, feste Felder **Ort** (vorbelegt
  aus dem Standort des Helden) und **Datum** (vorbelegt aus dem aktuellen Datum
  des Abenteuers); die Quest ist das Abenteuer selbst. Das aktuelle Datum steht
  als Chip schon im Abenteuerabschnitt der Spielansicht. **Umgesetzt**
  (Notizen und Personen; Details in
  [ui_oberflaeche.md](hinweise/ui_oberflaeche.md)): additive Felder `ort` und
  `datum` an `HeroNoteEntry`/`HeroAdventurePersonEntry` (nur bei Belegung im
  JSON), Vorbelegung in Dialog und Schnell-Erfassung, Zeile „Ort · Datum“ auf
  den Karten, Suchknopf mit Suchfeld in Abschnitt und Blatt. Die Dialoge für
  Abenteuer-Notizen und -Personen im Notizen-Tab der Verwaltung
  (Bestandsoberfläche) bearbeiten Ort und Datum jetzt ebenfalls (14.11.2026,
  Test in `hero_workspace_edit_mode_test.dart`). Die allgemeinen Notizen des
  Helden (`HeroSheet.notes`, nur im klassischen Notizen-Tab „Chroniken“)
  haben seit 21.11.2026 ein Suchfeld (`filtereNotizIndizes`,
  `notizen_suche_rules.dart`; filtert nur die Leseansicht, beim Bearbeiten
  stehen alle da). *Erledigt 05.11.2026:* Umlautfaltung (`suchFaltung`,
  REV-08: „ö“, „oe“ und „o“ fallen zusammen); das Datum ist strukturiert
  gespeichert (`HeroAdventureDateValue`, REV-01).
- [x] **SPIEL-07 — Spielansicht selbst anordnen.** Beobachtung: Die feste
  Haupt- und Seitenspalte verschenkte Platz (breite Abschnitte wie „Dabei“ mit
  viel Leerraum), Reihenfolge und Umfang ließen sich nicht anpassen. **Umgesetzt
  01.11.2026** (Details in [ui_oberflaeche.md](hinweise/ui_oberflaeche.md)):
  Kachelraster mit Spaltenzahl nach Breite, je Kachel Reihenfolge, Breite
  (schmal/mittel/voll), Ausblenden und Einklappen, soweit die Kachel es
  erlaubt; gespeichert je Held in `HeroSheet.spielansicht` und damit über den
  Helden-Sync abgeglichen. **Vorlage (14.11.2026):** geräteweite
  Vorlage in `AppSettings.spielansichtVorlage` (Menü „Vorlage“ im
  Anordnen-Modus: speichern, laden, entfernen); Helden ohne eigene Anordnung
  folgen ihr, am Helden wird nichts geschrieben. **Offen:** kontoweite Vorlage
  (Sync über Firestore, bewusst zurückgestellt), Anordnen während einer
  offenen Planung.
  **Größenstufen der Kacheln (04.11.2026):** Jede Kachel kennt
  `kompakt`/`normal`/`weit` nach ihrer eigenen Breite und zeigt in `weit` mehr
  oder anderes, ohne Standardbreiten zu ändern: Ressourcen (±5/±1), Kampf
  (Panel „Kampfwerte“), Zustand (zwei Spalten), Eigenschaften (Wundabzug an der
  Karte), Begleiter (nebeneinander, Block „Kampf“), Abenteuer (Personen neben
  Notizen), Reiseroute (5 Stationen, Avesmaps-Link), Vor- und Nachteile (3 Zeilen,
  Spalten), Würfelprotokoll (8 Würfe als Tabelle), Häufige Proben (Spalten),
  Dabei (12 Gegenstände). Aktive Effekte bleiben bewusst unverändert (höchstens
  drei Chips, nichts Weiteres in den Daten). Details und Schwellen in
  [ui_oberflaeche.md](hinweise/ui_oberflaeche.md). **Offen:** Sichtprüfung im
  Web (Kachel per Anordnen auf „Mittel“, Fenster ziehen, Schrift 2,
  Vergrößern-Dialog).

## Weitere Themen (Stand 05.11.2026)

Themen außerhalb von ARCH, MAG-EFF, TRANK und SPIEL. Details stehen im jeweils
verlinkten Plan; hier nur Status und offene Punkte.

| Thema | Status | Offen |
| --- | --- | --- |
| Gefecht ([Implementierung](gefecht_implementation.md), [Folgepakete](archiv/gefecht_folgepakete_plan.md)) | umgesetzt, Review und Restschulden abgeschlossen | – |
| [Gefechtslage](gefecht_lage_konzept.md) | Schritte 1–7 umgesetzt (16.10.2026) | Konzentration auf einen Gegner (Paradesperre), Bedienung der Taktik |
| [Reittiere](reittier_plan.md) | P1 umgesetzt (08.10.2026), P2a Proben auf der Reittierkarte und P2b freier Wundzähler (18.11.2026) | P2 Rest (echte Wundregeln für Tiere, Pferdeangriffe würfeln, Rittmeister-Boni), P3 Reiterkampf |
| [Vertraute](vertraute_plan.md) | V1 und V2 umgesetzt (08.10.2026), V3a Würfelhilfen im Gefecht (18.11.2026) | V3b Schaden an Begleiter buchen, V3c Initiative und Aktionen |
| [Reiseroute](reiseroute_plan.md) | Stufe 1 umgesetzt (03.11.2026): Stationsliste, Spielkachel, Zeitleiste. Avesmaps hat am 12.11.2026 geantwortet: Ortsdaten und Route über die Entwickler-API v1 erlaubt, Kacheln nicht. Seit 13.11.2026: Ortsauswahl mit Avesmaps-Orten und Kartenposition, Tabellenansicht im Blatt, Standort-Kachel mit Ortsdetails (D), Aventurien-Karte im Avesmaps-Stil mit Route und Vollbild, Kachelwerkzeug und Karten-Site vorbereitet. 19.11.2026: Kartenbild auf Test. 20.11.2026: Standort auf der Karte setzen, Reisewege (B2) mit Wahl je Etappe. 21.11.2026: Reiseplaner (B3) mit Zeitrechnung nach Regelwerk und „Unterwegs“. 23.11.2026: alles auf `main` (#286), Kartenbild live, Sichtprüfung auf Test und Produktion bestanden; Verweis am Standort (`HeroState.standortOrtId`) und Rücklinks über die Ortsdetails | – |
| [Gruppen v2](gruppen_sharing_offene_schritte.md) | abgesichert, Legacy-Pfad `gruppen/*` gesperrt; Mitglieder entfernen in der Oberfläche (22.11.2026) | Live-Listener, Windows-Transport, Emulator-Test, optional einmalige Einladungen |
| Zuletzt (13.–17.11.2026) | Sync: Windows fragt nur Geändertes ab, alte Tombstones verschwinden (SYNC-11); Katalog: Regeltexte in Alchimika, Vertrautenmagie und Paketen verschlüsselt (KAT-01); Heldensiegel (Bildsiegel, [Assets](heldensiegel_assets.md)); Spielen: Heldenbogen-Kacheln, Kompassrose; Gefecht: laufende Zaubereffekte pro Held (17.11.) | – |
| [Feedback als GitHub-Issue](feedback_github_plan.md) | in Produktion (16.10.2026) | – |
| [Redesign R1–R3](redesign_implementation.md) | umgesetzt, [Abnahme](redesign_acceptance.md) | – |
| Meisterhandwerk ([Hinweise](hinweise/katalog_sonderfertigkeiten.md)) | AsP-Einsatz bei Proben auf das gewählte Talent (03.11.2026) | – |
| Aventurischer Kalender ([Hinweise](hinweise/regeln_herleitung.md)) | Feiertage als Katalogdatei `feiertage.json`, „Feiertage in der Nähe“ im Datumsdialog, Datum per Plus-Taste weiterzählen (02.–05.11.2026) | – |

**Aufräumserie REV-01 bis REV-16 (05.11.2026, Merge #246).** Ergebnis eines
Code-Reviews; alle Punkte sind umgesetzt, die IDs stehen in den Commits und
Tests:

- REV-01: Notizen und Personen speichern ihr Datum strukturiert
  (`HeroAdventureDateValue`, gemeinsame Eingabe `KartoDatumFelder`).
- REV-02: Das Würfelprotokoll merkt sich die Probe über einen stabilen Verweis.
- REV-03/-04: Das Hintergrundladen der Wissensbasis endet bei jedem Fehler;
  BOMs entfernt.
- REV-05: ein Schreibweg für die Kartograph-Oberflächen (`karto_held_schreiben.dart`).
- REV-06: Die Bezugswege der Wissensbasis halten die Cloud-Fassung konsistent;
  WebDAV-Bezug entfernt.
- REV-07: Katalogschlüssel nur einmal ableiten.
- REV-08: eine Suchfaltung (`suchFaltung`) für Probensuche, Kurzregeln und Abenteuer.
- REV-09: Rundungsregel (WdH S. 6) an einer Stelle (`excel_rounding.dart`).
- REV-10: Profilwechsel-Vorschau einmal komponiert.
- REV-11: gemeinsamer Transport der Cloud-Function-Clients (`cloud_function_transport.dart`).
- REV-12: Feiertage als Katalogdatei statt Dart-Tabelle.
- REV-13/-14: Weit-Prüfung der Kacheln und Kalenderumrechnung je einmal.
- REV-15/-16: ein Helfer zum Verschieben in Listen (`liste_verschieben.dart`),
  Regeltest-Inventur im Pre-Push-Hook.

## Arbeitsweise und gemeinsame Grenzen

- Verbindlich bleibt [AGENTS.md](../AGENTS.md). Die Aufgaben sollen schrittweise
  in der bestehenden App umgesetzt werden. Ein vollständiger Neubau ist durch
  diese Liste nicht beschlossen.
- Flutter und Riverpod sowie die Trennung zwischen `HeroSheet`, `HeroState`
  und reinen Regelberechnungen beibehalten. Berechnungen gehören weiterhin
  ausschließlich nach `lib/rules/derived/`.
- Die kanonischen Katalogquellen bleiben die Split-JSON-Dateien unter
  `assets/catalogs/house_rules_v1/`. Bestehende Regelmodule und Tests weiterverwenden.
- Vor Änderungen an gespeicherten Modellen Migration, JSON-Import/-Export und
  Sync-Kompatibilität festlegen. Unbekannte Bestandsdaten erhalten und unklare
  Zuordnungen sichtbar machen. Bestehende Krypto-Wire-Formate unverändert lassen.
- Offene Produktentscheidungen sind pro Aufgabe benannt. Bei ihrer Umsetzung
  anhand des dann gültigen Auftrags klären; sie gelten hier nicht als entschieden.
- Pro abgeschlossenem Teilumfang Tests, Dokumentation und Commit gemeinsam
  abschließen. Ergebnis mit Aufgaben-ID und Commit in dieser Liste nachführen;
  relevante Erkenntnisse nach Duplikatprüfung in Mempalace hinterlegen.

## Übersicht und Reihenfolge

Die IDs entsprechen den sieben Punkten der ursprünglichen Empfehlung.
„Grundlage“ bezeichnet technische Vorarbeiten, „Aufbau“ darauf aufsetzende
Verbesserungen und „Begleitend“ fortlaufende Absicherung.

- [x] **ARCH-01 — Oberfläche nach Spielsituationen organisieren** · Aufbau (abgenommen 15.10.2026)
- [x] **ARCH-02 — Regelrelevante Eigenschaften strukturiert speichern** · Grundlage (abgenommen 18.11.2026)
- [x] **ARCH-03 — Gemeinsame Ausrüstungsdaten für Inventar und Kampf** · Grundlage (abgenommen 07.10.2026)
- [x] **ARCH-04 — Versionierte Regelprofile und erklärbare Berechnungen** · Aufbau (abgenommen 18.11.2026)
- [x] **ARCH-05 — Schreibende Aktionen fachlich aufteilen** · Grundlage (abgenommen 07.10.2026)
- [x] **ARCH-06 — Zusammengehörige Änderungen gemeinsam speichern und synchronisieren** · Aufbau (technisch abgenommen 12.10.2026)
- [ ] **ARCH-07 — Nutzerabläufe und Datenmigrationen absichern** · Begleitend

Reihenfolge war: Fixtures (ARCH-07), dann ARCH-02/03, ARCH-05, ARCH-04, ARCH-06 und
zuletzt ARCH-01. Heute offen ist nur noch ARCH-07 (begleitend). Der Oberflächen-Neubau läuft
nach den [Redesign-Plänen R1–R3](redesign_implementation.md).

## ARCH-01 — Oberfläche nach Spielsituationen organisieren

**Status: abgenommen** (funktional 11.10.2026, manuelle Bedienprüfung
15.10.2026). Verlauf, Paketstände R1–R3 und Prüfprotokoll:
[Archiv](archiv/arch-01.md), Nachweis in [redesign_acceptance.md](redesign_acceptance.md).

**Ergebnis:** Drei Arbeitsbereiche **Spielen**, **Held verwalten** und
**Entwicklung planen** im Neubau `lib/ui2/` (Bildsprache „Kartograph“) neben dem
Bestand `lib/ui/`. Die Weiche ist `AppRootSwitch`, die Übergangsbrücke
`KartoBestandsAdapter`. „Schaden erhalten“ ist ein geführter Ablauf mit
Rücknahme am Protokolleintrag.

**Offen bzw. abgespalten:**

- [x] Persönliche Favoriten („Häufige Proben“, 22.10.2026). *Entscheidungen
  (Nutzer, 22.10.2026):* Ablage **am Heldenbogen**, markiert werden **alle
  Probenarten** der Probensuche (Eigenschaft, Kampfwert, Talent, Zauber), bedient
  wird **nur in UI2**. *Umsetzung:* `HeroSheet.probenFavoriten` (nur bei Belegung
  im JSON) mit `HeroProbenFavorit`: nur ein Verweis `art:ref` (`talent:tal_x`),
  nie Name oder Wert. Die ID ist deterministisch, daher führt der Sync-Merge die
  Liste je Element zusammen (verschiedene neue Favoriten zweier Geräte ergeben
  keinen Konflikt, die Reihenfolge ist nur Anzeige). Höchstens 20
  (`kProbenFavoritenMax`); Listenregeln in `proben_favoriten_rules.dart`.
  Stern in der Probensuche (`mitFavoriten`, nur UI2: Spielen, Verwalten,
  Strg K), Abschnitt „Häufige Proben“ im Spielbereich nach den Ressourcen
  (`ProbenFavoritenListe`, über `KartoBestandsAdapter.spielFavoritenproben`):
  Tipp würfelt wie in der Suche, Menü „Nach vorn / Nach hinten / Entfernen“.
  Nicht auflösbare Favoriten (Zauber verlernt) bleiben gespeichert und lassen
  sich über einen Hinweis entfernen. Ausweichproben auf verwandte Talente haben
  keinen Stern (keine stabile Kennung). *Nicht gebaut:* die Filter
  Alle/Talente/Zauber des Mockups. Tests: `hero_proben_favorit_test.dart`,
  `proben_favoriten_rules_test.dart`, `karto_favoriten_bruecke_test.dart`,
  `karto_spielansicht_test.dart`.
- [x] Sync-Statusanzeige im Workspace: Fußeintrag der Navigation (breit) bzw.
  AppBar-Symbol mit Tooltip (schmal) aus `syncStatusProvider`, Zuordnung in
  `beschreibeKartoSync` (`lib/ui2/shell/karto_sync_anzeige.dart`); Tipp öffnet
  die Einstellungen. Ohne Konto entfällt der Eintrag bewusst, einen eigenen
  „Offline“-Zustand gibt es nicht. *(19.10.2026, `test/ui2/shell/karto_sync_anzeige_test.dart`.)*
- Ein persistenter Kampfrundenzähler bleibt bewusst aus (auch die Marker von
  SPIEL-03 zählen eigenständig), das Gefecht führt
  Runden flüchtig.
- Die Spielerrolle des Spielmodus-Konzepts bleibt; eine Spielleiterverwaltung
  ist kein impliziter Bestandteil.

## ARCH-02 — Regelrelevante Eigenschaften strukturiert speichern

**Status: abgenommen (manuelle Bedienprüfung vollständig, 18.11.2026).** Vor- und Nachteile (28.09.2026) und Herkunftsmerkmale
(12./13.10.2026) sind strukturiert gespeichert; die Liste führt, die Textfelder
sind nur Projektion für ältere Apps. Verlauf, Entscheidungen, Commits und
Grenzen: [Archiv](archiv/arch-02.md), dazu
[Spezifikation](superpowers/specs/2026-10-10-arch02-herkunftsmerkmale-design.md)
und [Plan](superpowers/plans/2026-10-10-arch02-herkunftsmerkmale.md).

**Offen:** nichts. Die manuelle Bedienprüfung (Gerätebedienung, Live-Sync mit
Firebase) ist am 18.11.2026 abgeschlossen.

*Automatisierte Abnahme wiederholt (16.10.2026).* `flutter analyze --no-pub`
ohne Befund; Gesamtsuite seriell (`--concurrency=1`, eigenes
`DSA_MCP_DATA_DIR`): 6177 bestanden, 3 übersprungen, 0 fehlgeschlagen. Damit
ist die in der Abnahme oben vermerkte unvollständige Wiederholung nachgeholt.

*Checkliste für die manuelle Bedienprüfung (offen, Gerät nötig).* Erst wenn
alle Punkte bestanden sind, ARCH-02 oben abhaken:

- [x] Übersicht: je Gruppe Rasse/Kultur/Profession einen direkten Modifikator
  und ein freies Fragment anlegen, ändern, entfernen; Werte im Bogen stimmen.
- [x] Merkmal: Herkunft über den gemeinsamen Dialog ändern (Übersicht und
  UI2-Merkmalsblatt); Wirkung bleibt unverändert, nur das Metadatum wechselt.
- [x] Schmal (360 px) und Textfaktor 2: keine Überläufe in Herkunftskarten,
  Dialogen und Merkmalsblatt.
- [x] Offene Planung: Bearbeiten fragt nach, „Abbrechen“ erhält die Sitzung,
  UI2-Merkmalsblatt ist schreibgeschützt.
- [x] Abweichung durch ältere App (Textfeld geändert): Bearbeiten gesperrt bis
  „Text übernehmen“ oder „Liste behalten“; nichts wird still aufgelöst. *(18.11.2026)*
- [x] Export → Import desselben Helden: Herkunft, Stufen, Varianten und
  Freitexte identisch. *(18.11.2026)*
- [x] Live-Sync mit zwei Geräten (Firebase): gleiche Änderung in einer Gruppe
  auf beiden Geräten ergibt einen sichtbaren Konflikt, verschiedene Gruppen
  führen still zusammen. *(18.11.2026)*

*Stand der Bedienprüfung (23.10.2026).* Die vier ersten Punkte wurden mit dem
Testhelden „x_Laila al-Beychaliban (Test)“ im Edge-Debugfenster
(`flutter run -d edge --web-port=5000`, 360 px per Fenster-Emulation,
Textfaktor 2 per Browser-Schriftgröße, keine Overflow-Meldungen in der Konsole)
geprüft. Das Debugfenster kann nicht synchronisieren: der App-Check-Abruf liefert
HTTP 403, weil das frische Profil einen nicht registrierten Debug-Token erzeugt.
Auf `heldensync-test.web.app` (Build `66698c5`) wurde im echten Edge ein
Kultur-Modifikator samt Freitext-Fragment angelegt, gespeichert, synchronisiert
(0 offene Konflikte) und wieder entfernt; dort ist nur die Zwei-Geräte-Prüfung
offen. Nicht geprüft: Abweichung durch ältere App und Export → Import. Die
Optikmängel bei 360 px/Textfaktor 2 (Button und Dialogtitel brachen mitten im
Wort um) sind behoben (14.11.2026): Button „+ Modifikator“, Dialogtitel in
`titleMedium`.

## ARCH-03 — Gemeinsame Ausrüstungsdaten für Inventar und Kampf

**Status: abgenommen** (07.10.2026). Verlauf, Entscheidungen vom 04.10.2026,
Teilstände und Restrisiken: [Archiv](archiv/arch-03.md).

**Ergebnis:** Jeder konkrete Gegenstand trägt eine stabile Instanz-ID; Slots
verweisen über `inventarInstanzId` zurück, `slotRef` ergänzt den Namensverweis
`sourceRef`. Menge und Stapel, Ablegen/Zurückholen, Verkaufen und
Zusammenführen laufen über das gemeinsame Modell; der Namensabgleich ist nur
noch Migration. Alle verschachtelten Modelle von Held und Zustand sowie
unbekannte Aufzählungswerte bleiben erhalten (Vollständigkeitswächter in
`test/domain/unbekannte_verschachtelte_felder_test.dart`).

**Offen:** nichts im Hauptpunkt. Bekannte Restrisiken (Regeln rechnen bei
unbekannten Aufzählungswerten mit dem Ersatz; verknüpfte Einträge übernehmen
`itemType`/`source` aus dem Slot) stehen im Archiv.

## ARCH-04 — Versionierte Regelprofile und erklärbare Berechnungen

**Ist-Zustand:** Aktive Hausregelpakete werden aus gemeinsamen Einstellungen
aufgelöst. `ModifierSourceBreakdown` erklärt bereits einen Teil der
Modifikatorherkunft; eine einheitliche Herleitung aller Regelwerte fehlt.

**Ziel:** Helden erhalten ein explizites Regelprofil mit festgelegten
Paketversionen. Gruppen können eine gemeinsame Vorgabe liefern. Ein Regelupdate
zeigt vor Übernahme seine Auswirkungen. Berechnungen liefern neben Ergebnissen
ihre Basis, Modifikatoren, Bedingungen und Quellen.

**Einstieg:** `lib/state/house_rules_providers.dart`,
`lib/state/catalog_providers.dart`, `lib/catalog/house_rule_pack.dart`,
`lib/catalog/house_rule_catalog_resolver.dart`,
`lib/catalog/house_rule_provenance.dart`, `lib/domain/hero_sheet.dart`,
`lib/rules/derived/modifier_source_breakdown.dart` und
[Katalog-Workflow](catalog_import_workflow.md).

- [x] Profilzuordnung, Versionierung und Auflösung definieren; Bestandshelden
  mit ihrem bisher wirksamen Regelsatz übernehmen. *(Modell und Auflösung
  Teilstand 12, Erstübernahme per Knopf Teilstand 14, Gruppenvorgabe Teilstand 16.)*
- [x] Vorschau für Profil-/Paketupdates implementieren: geänderte Werte und
  Erwerbsvoraussetzungen anzeigen, erst durch Übernahme verbindlich machen.
  *(Teilstand 13 ohne, Teilstand 14 mit Oberfläche.)*
- [x] Ein gemeinsames Ergebnisformat für Regelherleitungen einführen und
  schrittweise auf Basiswerte, Kampf, Talente, Magie und Steigerungen anwenden.
  Die UI zeigt die Herleitung aus dem Regelmodul, ohne sie selbst nachzurechnen.
  *(Format und Basiswerte seit Teilstand 1, Eigenschaften seit Teilstand 2,
  Kampfvorschau seit Teilstand 3, Schild- und Parierwaffen-PA seit
  Teilstand 4, Gefechtswerte Teilstand 6, Begleiter Teilstand 7, Talente
  Teilstand 8, Zauber Teilstand 9, Steigerungskosten Teilstand 10, Lernregeln Teilstand 11; Regelprofil-Grundlage Teilstand 12, Updatevorschau Teilstand 13, Oberfläche je Held Teilstand 14; offen bleibt
  der Erwerbsdialog, siehe Teilstand 10/11.)*

**Abnahme:** Zwei Helden mit verschiedenen Profilen können parallel geöffnet
werden, ohne einander zu beeinflussen. Gleiche Eingaben und Regelversionen
liefern reproduzierbare Ergebnisse. Ein Update verändert den Helden erst nach
Übernahme; angezeigte Herleitung und tatsächlich verwendeter Wert stimmen überein.

**Prüfung:** `test/state/house_rules_providers_test.dart`,
`test/catalog/house_rule_catalog_resolver_test.dart` sowie Regel- und UI-Tests
für Profilwechsel, Updatevorschau und Herleitungen ergänzen.

**Abhängigkeiten / offene Entscheidungen:** ARCH-02/03 erleichtern eindeutige
Wirkungsquellen. Gruppenvererbung gegenüber einer festen Profilkopie, Aufbewahrung
alter Paketstände und Verhalten bei fehlenden Paketen klären. Import/Export und
Sync müssen die reproduzierbare Profilzuordnung mittragen.

**Status: abgenommen (18.11.2026).** Herleitungen, Regelprofil und
Gruppenvorgabe sind umgesetzt und manuell geprüft. Die
Teilstände 1–15 (13.–18.10.2026) mit Entscheidungen, Prüfungen und Grenzen stehen
im [Archiv](archiv/arch-04.md):

- Herleitungsformat `Herleitung` und Basiswerte (1), Eigenschaften (2),
  Kampfvorschau (3), Schild und Parierwaffe (4), Gefechtswerte (5), Zielwert und
  Erschwernis im Gefechtsdialog (6), Begleiter (7), Talente (8), Zauber (9),
  Steigerungskosten (10, Nachtrag 16.10.2026: Erwerbs- und Abbaukosten in
  `erwerb_herleitung_rules.dart`), Lernregeln (11).
- Regelprofil am Helden `HeroSheet.regelProfil` mit Auflösung (12),
  Updatevorschau (13) und Oberfläche je Held in der Übersicht (14).
- Herleitungsreste der Proben (15): SB-Probe, ZfW\* im Probendialog,
  Zauberspezialisierung als Schalter, Gefechtsumbauten behalten die Herleitung.

**Entscheidungen 13.10.2026 (Nutzer).**

- **Reihenfolge:** zuerst das Herleitungsformat (ohne Daten- und
  Syncänderung), danach Regelprofil und Updatevorschau.
- **Profilquelle: live von der Gruppe.** Ein Gruppenheld folgt der aktuellen
  Vorgabe seiner Gruppe; eine geänderte Vorgabe wird ihm als Vorschau
  angeboten. Das braucht Firestore und ist deshalb unter Windows nicht
  verfügbar; dort und ohne Gruppe gilt die eigene Auswahl. Offen für den
  Profilteilumfang: Verhalten bei mehreren Gruppen eines Helden, beim
  Verlassen der Gruppe und ohne Verbindung.
- **Paketstand am Helden.** Der Held trägt die Patches seiner Pakete als
  Kopie und rechnet nach einem App-Update mit dem alten Stand weiter, bis die
  Vorschau übernommen wird. Ein fehlendes Paket rechnet aus der Kopie weiter
  und zeigt einen Hinweis. Der Basiskatalog selbst wird nicht eingefroren.

**Offene Punkte (Stand 16.10.2026).**

*Regelprofil:*

- [x] Profil auf „folgt global“ zurückführen: Knopf „Wieder den globalen
  Hausregeln folgen“ in der Karte „Regelprofil“ (`setzeRegelProfilZurueck`,
  16.10.2026); ein inzwischen geändertes Profil wird nie überschrieben.
- [x] Zusätzliche Pakete in der Vorschau wählen: Knopf „Zusätzliche Pakete
  wählen“ und Auswahl im Dialog „Regelprofil aktualisieren“
  (`zusatzPaketKandidaten`, Elternpakete kommen automatisch mit,
  `regelProfilVorschauMitZusatzProvider`); geschrieben wird erst mit
  „Übernehmen“ (16.10.2026).
- [x] Import/Export: das Profil reist mit dem Helden-JSON (Manifestkopien und
  Prüfsummen unverändert); ein Import rechnet nicht neu, ein abweichender
  Paketstand der Ziel-App erscheint als Updatevorschau
  (`test/data/hero_actions_import_export_test.dart`, 16.10.2026).
- [x] Einstieg in der UI2-Navigation: Punkt „Regelprofil“ im Workspace-Menü
  öffnet die Karte in einem Dialog (`KartoBestandsAdapter.regelprofil`,
  16.10.2026).
- [x] Epische Nachteile folgen dem Profil des Helden
  (`heroHouseRuleActiveProvider`, 16.10.2026).
- [x] Gruppenvorgabe („live von der Gruppe“, Teilstand 16, 22.10.2026).
  *Entscheidungen (Nutzer, 22.10.2026):* Ein Held kann mehreren Gruppen
  angehören, folgt aber nur dem Regelprofil **einer** Gruppe, der **primären**.
  Beim Verlassen bleibt das zuletzt aktive Regelprofil. Ohne Verbindung gilt das
  gespeicherte Profil des Helden weiter. *Umsetzung:* `groups_v2` ersetzt den
  gesperrten Legacy-Pfad; der Besitzer legt sein Profil als Vorgabe ab
  (`shared_info/regelprofil`, JSON-Text, nur Besitzer schreibt, Mitglieder
  lesen; Rules-Test in `functions/test/firestore_rules.rules.ts`). Am Helden
  markiert `HeroGruppenMitgliedschaft.primaer` die primäre Konto-Gruppe (nur bei
  `true` im JSON; die erste Konto-Gruppe wird von selbst primär, sonst
  `setzePrimaereGruppe`). Die Vorgabe erscheint als Vorschau in der Karte
  „Regelprofil“ (`gruppenVorgabeVorschauProvider`) und wirkt erst nach
  „Übernehmen“; Held ohne Profil wird mit dem globalen Stand verglichen. Windows
  (kein Firestore) und Offline lassen den Helden unverändert, eine bewusst
  ignorierte Vorgabe bleibt als Hinweis stehen. Die Gruppenseite
  (`GruppeRegelprofilKarte`) zeigt die Vorgabe, setzt die primäre Gruppe und
  gibt dem Besitzer „Mein Regelprofil als Vorgabe“ bzw. „Vorgabe entfernen“.

*Herleitungen:*

- [x] Lernspalte als Herleitung: Talente seit Teilstand 11
  (`herleiteTalentLernspalte`), Sprachen und Schriften seit 16.10.2026
  (gleiche Herleitung im Steigerungsdialog). Unverändert: die
  Sondererfahrungs-Ausnahme greift auf die schon verbilligten Kosten.
- [x] Die Probenziele des Würfelknopfs im Talente-Tab lesen jetzt
  `probenEigenschaften` aus dem Snapshot (16.10.2026).
- [x] Der Probendialog zeigt die TaW\*-Herleitung aufklappbar
  (`ResolvedProbeRequest.poolHerleitung`, gesetzt von `buildTalentProbeRequest`;
  Talente, Meta-Talente, Ausweichproben, Probensuche, Gefecht; 16.10.2026).
  Seit Teilstand 15 (18.10.2026) auch die SB-Probe der Wunddialoge
  (`sbProbeHerleitung`), Zauberproben (ZfW\*), die Liturgieprobe im Gefecht und
  die Gefechtsumbauten (Zuschläge, Ansagefolge, Mirakelbonus).
- [x] Eigenschaftsprobe als Ausweichen (Zuschlag ≥ 7, WdS S. 15): entfällt
  (Nutzerentscheidung 18.10.2026), bleibt Meisterentscheid am Tisch.
- [x] Bewusst offen aus den Lernregeln (Entscheidung 18.11.2026: **zurückgestellt,
  blockiert die Abnahme nicht**): zweite Repräsentation desselben Zaubers
  (Expertenregel, WdZ S. 74), Hexalogien für eigene Katalogzauber, Selbststudium
  und Lehrmeister-Gebühren (optionale Regeln). Sie sind optionale Regelausbauten
  ohne Auswirkung auf Profil, Herleitung oder Sync und werden bei Bedarf als
  eigene Aufgabe aufgenommen; Einzelheiten im [Archiv](archiv/arch-04.md)
  (Teilstand 11, „Bewusst offen“).
- [x] Gedächtnis-Vorteile bei Sonderfertigkeiten (16.11.2026): SF-Erwerb,
  Ritualkenntnis und Spezialisierungen von Wissenstalenten rechnen ¾ bzw. ½
  ein (`kGedaechtnisSonderfertigkeitIds`, Objektrituale über „(OR)“). Noch
  nicht: Einzelrituale außerhalb der Steigerungssitzung (Magie-Tab).
- [x] Gegenelement: Erwerbsdialog (Hinweis) und Magie-Tab (Symbol mit
  Erklärung) nennen den Grund für die schwerere Spalte (16.10.2026).
- [x] Zauberspezialisierung, Merkmalskenntnis- und Repräsentationsboni sowie
  AsP-Kosten geklärt (Teilstand 15, 18.10.2026): die Spezialisierung ist ein
  Schalter (+2 im spezialisierten Aspekt, WdH S. 292 f.) im Probendialog,
  Merkmalskenntnis (WdH S. 289) und Repräsentation wirken nur auf die schon
  hergeleitete Lernspalte, die AsP-Kosten stehen als Katalogtext im Regelhinweis.
  Keines davon ist ein ZfW\*-Schritt.

**Abnahme:** Profilzuordnung inkl. Gruppenvorgabe ist umgesetzt (22.10.2026) und
mit zwei Konten gegen echtes Firebase manuell geprüft (18.11.2026). Der
Punkt „bewusst offen aus den Lernregeln“ (zweite Repräsentation, Hexalogien,
Selbststudium/Lehrmeister-Gebühren) ist am 18.11.2026 als zurückgestellt
entschieden. **ARCH-04 ist damit abgenommen.** Offen bleibt nur der Erwerbsdialog
aus Teilstand 10/11, der kein Abnahmekriterium ist.

## ARCH-05 — Schreibende Aktionen fachlich aufteilen

**Status: abgenommen** (07.10.2026). Elf Teilstände (29.09.–07.10.2026),
Befunde, Prüfungen und die Abnahme gegen die Kriterien: [Archiv](archiv/arch-05.md);
Bestandsaufnahme der Schreibwege in [schreibpfade_inventar.md](schreibpfade_inventar.md).

**Ergebnis:** Fachlich benannte Abläufe in `lib/ablaeufe/` (Rast, Schaden
erhalten, Steigerungsrunde, Held importieren), ohne Riverpod und Flutter, geprüft durch
`test/ablaeufe/abhaengigkeiten_test.dart`. Bogen und Zustand schreiben frisch
und eingereiht (`aendereGespeichertenHelden`, `aendereGespeichertenZustand`,
`aendereHeldMitMeldung`, `aendereZustandMitMeldung`); Editorentwürfe
über `speichereEditorEntwurf`. Zonenwunden nach WdS stehen in
`wund_zonen_rules.dart`.

**Offen:** nichts im Hauptpunkt. Avatar- und Gruppenoperationen bleiben schmale
Methoden in `HeroActions`; „Ausrüstung wechseln“ ist bewusst keine eigene
Ablaufklasse. Neue Schreibwege folgen dem Muster aus CLAUDE.md.

## ARCH-06 — Zusammengehörige Änderungen gemeinsam speichern und synchronisieren

**Status: technisch abgenommen** (12.10.2026). Teilstände 1–3, Entscheidungen
vom 07.10.2026 und Abnahmeprüfung: [Archiv](archiv/arch-06.md) und
[arch06_abnahme.md](arch06_abnahme.md).

**Ergebnis:** Speichervertrag „ein Dokument je Ablauf“ mit `Vorgangsjournal`
(Import), Buchungsprotokoll und Schaden-Rücknahme, Konflikte nur für echte
Widersprüche (`fuehreSyncZusammen`, Sync-Basis), dauerhafter Wiederanlauf von
Konfliktentscheidungen (`SyncKonfliktVorgang`, `KonfliktWiederanlauf`).

**Offen:**

- [x] Geräte- und Live-Firebase-Prüfung (nur manuell möglich). *(18.11.2026)*
- Bekannte Grenzen: Bogen und Zustand liegen online in zwei getrennten
  Schreibzugriffen; Online-Tombstone mit „Nur Online“, Löschkonflikte,
  eigenständige Zustandskonflikte und Avatare sind nicht abgedeckt.
- [x] `deleteHero` während eines offenen Vorgangs *(19.10.2026)*: Vorher stellte
  der Wiederanlauf den gelöschten Helden still wieder her (lokal und online).
  Jetzt lehnt `SyncingHeroRepository.deleteHero` ab, solange der Held (oder eine
  Kopie) gesperrt ist: `HeldInKonfliktentscheidungException`, die Heldenliste
  zeigt die Meldung als Snackbar. Nach abgeschlossener Entscheidung löscht es
  wie gewohnt (`test/data/sync_loeschen_bei_vorgang_test.dart`).

## ARCH-07 — Nutzerabläufe und Datenmigrationen absichern

**Ist-Zustand:** Regel-, Domain-, Daten-, Provider- und Widgettests sind bereits
getrennt vorhanden. Die CI prüft unter anderem Analyse, Tests und einen
Web-Release-Build. Für den Umbau braucht es zusätzlich gezielte Nachweise über
vollständige Abläufe, alte Datenformate und unterbrochene Synchronisierung.

**Ziel:** Repräsentative Bestandshelden und kritische Nutzerabläufe sichern die
schrittweise Weiterentwicklung ab. Die Trennung der Testverantwortlichkeiten aus
der [Teststrategie](test_strategy.md) bleibt erhalten.

**Einstieg:** `test/domain/hero_sheet_model_test.dart`,
`test/data/hero_actions_import_export_test.dart`,
`test/data/syncing_hero_repository_test.dart`, `test/state/advancement_session_test.dart`,
`test/ui/smoke/widget_test.dart` und `.github/workflows/flutter-tests.yml`.

- [x] Kleine, anonymisierte bzw. synthetische Bestandsfixtures mit erwarteten
  Ergebnissen anlegen: normale, magische/karmale und epische Helden, eigene
  Textmerkmale, gleichnamige Ausrüstung und ältere Schema-Versionen.
- [x] Den Ablauf „importieren → steigern → ausrüsten → Spielaktion → schließen
  → wieder öffnen → exportieren“ auf Erhalt der gespeicherten Daten absichern.
  Tests für jede neue Migration direkt im jeweiligen Modellumbau ergänzen.
- [x] Unterbrochenen Sync, Wiederholung und Konflikte zweier Geräte reproduzierbar
  testen; automatisierte Prüfungen und nötige manuelle Plattformprüfungen in der
  Teststrategie sowie der CI nachvollziehbar verorten.

**Abnahme:** Jede eingeführte Migration hat einen Bestandsfall und einen Test
für erneutes Laden ohne weitere Veränderung. Kritische Abläufe prüfen reale
Speicher-/Ladegrenzen. Erwartungen für Regelwerte stehen in Regeltests, während
UI-/Ablauftests Navigation, Persistenz und Fehlerbehandlung prüfen. Abgedeckte
Plattformen und verbleibende manuelle Prüfungen sind ausdrücklich dokumentiert.

**Abhängigkeiten / offene Entscheidungen:** Vor ARCH-02/03 mit Fixtures beginnen
und alle Aufgaben begleiten. Umfang echter Integrationstests, Geräteauswahl und
CI-Ausführung anhand der betroffenen Plattformpfade konkretisieren.

**Status: Grundausstattung fertig, Hauptpunkt bleibt als begleitende Aufgabe
offen** (jede neue Migration braucht eine Fixture und einen Reload-Test).
Neun Bestandshelden unter `test/fixtures/heroes/`, Ablauf- und
Zwei-Geräte-Sync-Tests; die Befunde B1–B13 sind alle behoben. Umsetzungsstand,
Befundtabelle und Aktualisierungen: [Archiv](archiv/arch-07.md); Regeln in der
[Teststrategie](test_strategy.md#bestandsfixtures-arch-07).

**Manuelle Plattformprüfungen** aus der Teststrategie (Web/IndexedDB, native
Speicherpfade, `file_picker`, Konto-Sync gegen echtes Firebase): abgeschlossen
am 18.11.2026.

**Abdeckungsaudit neuer Modelle (16.10.2026).** Geprüft wurde, ob jedes seit der
Grundausstattung additiv eingeführte Modell die ARCH-07-Anforderungen erfüllt
(Schlüsselliste, Erhalt unbekannter Felder, unverändertes JSON nach erneutem
Laden). `test/domain/unbekannte_verschachtelte_felder_test.dart` führt dafür
67 Modelle in einer Tabelle (`_pruefeModelle`), darunter `HeroRegelProfil`,
`HeroRegelProfilPaket`, `HeroHerkunftsModifikator(en)`, `HeroMerkmal`,
`SpellEffectInstance`, `AlchimikumBezug`, `Vitalwirkung`, `ReittierAusbildung`,
`VertrautenBindung`, `BegleiterZustand` und `ZustandsBuchung`; `ArtefaktDaten`
deckt `unbekannte_ausruestungsfelder_test.dart` ab. Der Vollständigkeitswächter
im selben Test fängt jedes weitere Modell ab, die Hash-Pins aus
`bestandshelden_kompatibilitaet_test.dart` halten die Bestandsfixtures
unverändert. Migrationen mit Bestandsfall und Reload-Test: Herkunft
(`herkunft_migration_test.dart`, `herkunft_sync_test.dart`), Merkmale
(`merkmal_migration_test.dart`), Inventarverweise
(`bestandshelden_ausruestung_test.dart`). **Keine Lücke gefunden**, es wurden
keine Tests ergänzt. Gesamtsuite: 6177 bestanden, 3 übersprungen, 0 fehlgeschlagen.
Der Hauptpunkt bleibt bewusst offen (begleitend); verbleibend sind die
manuellen Plattformprüfungen aus der Teststrategie (Web/IndexedDB, native
Pfade, `file_picker`, Live-Firebase).

## Abschluss und Übergabe je Aufgabe

Eine Aufgabe erst in der Übersicht abhaken, wenn ihre Abnahmekriterien erfüllt
und die zugehörigen Prüfungen erfolgreich sind. Bei Teilergebnissen bleibt der
Hauptpunkt offen. Unter dem jeweiligen Abschnitt ergänzen:

- umgesetzter Teilumfang und Datum;
- zugehörige Commits und gegebenenfalls weiterführender Detailplan;
- tatsächlich ausgeführte Prüfungen und Ergebnis;
- verbleibende Entscheidungen, Risiken und nächster konkreter Schritt.

Als Mindestprüfung gelten `flutter analyze` und die relevanten `flutter test`-
Läufe gemäß AGENTS.md. README, CLAUDE.md und betroffene Dokumentation im selben
Commit aktualisieren. Diese Liste hält Aufgabenstatus und offene Arbeit fest;
die technische Gesamtdokumentation beschreibt weiterhin das tatsächlich
implementierte Verhalten.
