# Konto, Sync und Konflikte

Ausgelagert aus der früheren `CLAUDE.md` (Stand 16.10.2026) und um den aktuellen
Konto-Lebenszyklus ergänzt. Die kurze [CLAUDE.md](../../CLAUDE.md) enthält die
harten Regeln und den Themenindex.

- Registrierungen verlangen clientseitig mindestens zwölf Passwortzeichen;
  Firebase prüft zusätzlich seine serverseitige Kennwortrichtlinie. Nach dem
  Anlegen sendet `AuthService` eine E-Mail-Verifikation. Die Registrierung ist
  nur nach aktiver Kenntnisnahme der verlinkten Datenschutzerklärung möglich.
  Ein unbestätigtes Konto kann die App lokal nutzen, aber weder Firestore,
  Storage, Gruppen noch geschützte Backend-Funktionen verwenden. Unter
  `Einstellungen > Konto & Sync` lässt sich die Nachricht erneut senden und
  der Status nachladen.
- `Passwort vergessen?` sendet über Firebase eine Reset-Mail. Die UI antwortet
  für vorhandene und unbekannte Adressen gleich, damit kein Konto-Bestand
  offengelegt wird. Neue Registrierungen sind derzeit offen; die vorbereitete,
  aber nicht aktive Keyword-Variante ist in
  [`registration_security.md`](../registration_security.md) abgegrenzt.
- Vor dem erstmaligen Erzwingen der verifizierten Cloud-Regeln werden bekannte
  Bestandskonten einmalig administrativ bestätigt. Das Werkzeug
  `npm run accounts:verify-existing` im Ordner `functions/` ist standardmäßig
  ein schreibfreier Trockenlauf; nur der ausdrücklich ergänzte Parameter
  `-- --apply` ändert Konten. Es protokolliert ausschließlich Summen und keine
  E-Mail-Adressen. Erst nach erfolgreicher Migration dürfen Firestore- und
  Storage-Regeln veröffentlicht werden.

- `Einstellungen > Konto & Sync` steuert optionalen Firebase-Login,
  manuellen Konto-Sync und Konfliktaufloesung. Ohne Login nutzt die App das
  lokale Offline-Profil; mit Login nutzt sie ein getrenntes Profil unter
  `Helden/accounts/<uid>`.
- Abmelden entfernt die Online-Helden von diesem Gerät. Vorher gleicht
  `bestaetigeUndMeldeAb` (`lib/ui/screens/auth/abmelden_dialog.dart`, Ablauf
  `pruefeVorAbmeldung`) ein letztes Mal ab; offene Konflikte, nicht
  abgeschlossene Entscheidungen oder ein Sync-Fehler lösen eine Warnung mit
  „Trotzdem abmelden“ aus. Die lokale Bereinigung läuft im `AppStartupGate`
  beim Wechsel der Konto-UID (`KontoProfilBereinigung`, nach dem Schließen aller
  Boxen), aber nur nach der bestätigten Abmeldung (`BestaetigteAbmeldung`):
  Die Vormerkung wird einmal ausgewertet und danach auch bei abweichender
  oder fehlender vorheriger Konto-UID verworfen.
  Meldet Firebase das Konto selbst ab (Token widerrufen, Konto gesperrt),
  bleibt das Kontoprofil samt nicht übertragener Änderungen liegen und dient
  der nächsten Anmeldung desselben Kontos. Sie löscht nie über
  `SyncingHeroRepository` (das schriebe Tombstones in die Cloud). Desktop/Mobil:
  Die Boxen des Kontoprofils (`KontoProfilBereinigung.kontoBoxen`) werden
  entfernt, Avatar-Dateien der Konto-Helden ebenfalls, außer ihre ID existiert
  auch im Offline-Profil (`keepLocal` kopiert mit gleicher ID). Web: Offline- und
  Konto-Profil teilen sich die Boxen, deshalb gehen nur Helden mit Sync-Stand
  (`HiveSyncMetadataStore.heldenIds`) samt Zustand und Avatar-Zwischenspeicher.
  `externe_helden_v1` bleibt bewusst unberührt: Die Box gehört nicht zum
  Heldensync; ihre Einträge stammen aus Gruppen (`groups_v2`, siehe unten) und
  kommen nach dem Anmelden mit dem Gruppen-Sync zurück. Nur manuelle Einträge
  alter, gesperrter Gruppen existieren ausschließlich lokal. Neue Konto-Boxen
  müssen in `kontoBoxen` eingetragen werden; der Test
  `test/data/konto_profil_bereinigung_test.dart` fängt Vergessenes ab.
- Konto-Sync für Helden läuft über `SyncingHeroRepository`, ein
  plattformspezifisches Remote-Gateway (`FirestoreHeroSyncGateway`, auf Windows
  `RestFirestoreHeroSyncGateway`), `HiveSyncMetadataStore` und die Modelle in
  `lib/domain/sync_models.dart`. Konflikte dürfen nicht still überschrieben
  werden; die UI muss lokal, online oder beide behalten anbieten.
- **Windows-Beobachtung und Tombstones (SYNC-11, 16.11.2026):**
  `RestFirestoreHeroSyncGateway` beobachtet per `runQuery`: zuerst alles,
  danach nur Dokumente mit `lastModified` ab der Serverzeit der letzten
  Abfrage minus `ueberlappung` (5 min, Rand gegen Uhrabweichungen anderer
  REST-Schreiber), alle `vollabgleichAlle` (15 min) wieder alles. Die
  Beobachtung wendet Datensätze einzeln an; ein fehlendes Dokument bedeutet
  dort nie „gelöscht“. Solange das Fenster verborgen ist (`aktiv`, aus dem
  `AppLifecycleListener` des Startup-Gates), ruht die Abfrage. Tombstones
  entfernt `syncNow` nach `kTombstoneAufbewahrung` (180 Tage), wenn hier kein
  Held mit der ID liegt und nichts offen ist; die Gateways
  (`RemoteTombstoneBereinigung`) löschen nur den unveränderten Tombstone.
  Ein Gerät, das länger offline war, lädt einen dort noch vorhandenen Helden
  danach wieder hoch.
- **Wiederanlauf nach Fehlern (SYNC-12, 27.11.2026):** Vor allem im Web
  scheiterte der Sync oft und blieb gescheitert, bis man von Hand abglich.
  Ursachen: (1) Ein Firestore-Listener (`snapshots()`) ist nach seinem ersten
  Fehler endgültig beendet; Änderungen anderer Geräte kamen danach nicht mehr
  an. (2) Ein gescheiterter Upload (Updates laufen als Transaktion und
  brauchen anders als ein `set()` den Server) wurde erst vom nächsten
  `syncNow` nachgeholt, und `lastFailure` blieb so lange stehen. Ein Tab im
  Hintergrund, Standby oder ein Netzwechsel genügten. Seitdem nimmt
  `SyncingHeroRepository` eine `SyncWiederholung`
  (`lib/data/sync/sync_wiederholung.dart`, Logik in
  `syncing_hero_repository_wiederholung.dart`): Ein abgebrochener Listener
  startet nach 5 s … 5 min neu, ein vorübergehender Fehler (Netz, Anmeldung,
  unbekannt; nicht Konflikt oder unlesbarer Datensatz) löst nach 10 s … 5 min
  erneut `syncNow` aus. Beide Folgen sind endlich; danach ruht es, bis die App
  wieder sichtbar wird (`wiederholeNachFehler` aus dem Lebenszyklus des
  Startup-Gates) oder jemand abgleicht. Jeder `syncNow` startet beendete
  Listener mit. Nur das Startup-Gate setzt die Wiederholung; Tests lassen sie
  weg, damit kein Fehler einen Timer hinterlässt
  (`test/data/sync_wiederholung_test.dart`). `cancelled` und
  `resource-exhausted` gelten im Gateway als Netzwerkfehler.
- **Konflikte entstehen nur noch für echte Widersprüche** (ARCH-06): Nach
  jedem Abgleich legt `_saveMetadata` den Inhalt des Stands mit seiner
  Revision in `SyncBasisStore` ab (Box `sync_basis_v1`, je Konto; ohne
  Inhalt, etwa bei Löschungen, entfällt sie). Ändern beide Geräte, führt
  `fuehreSyncZusammen` (`lib/domain/sync_zusammenfuehrung.dart`) Basis,
  Lokal und Online zusammen: Maps je Schlüssel, Listen über `id`/`instanzId`,
  AP und Ressourcen als Zähler, Würfelprotokoll als Vereinigung. Ohne
  Widerspruch geschieht das still
  (`syncing_hero_repository_zusammenfuehrung.dart`), sonst bleibt der
  Konflikt: `konfliktVorschau` nennt nur die widersprüchlichen Werte,
  `resolveConflictAutomatisch` führt mit Entscheidungen je Wert zusammen
  (Schlüssel `held:`/`zustand:`), der gebundene Zustand läuft mit. Die UI
  (`SyncKonfliktKarte`, `lib/ui/widgets/sync_konflikt_karte.dart`, im Gate und
  in den Einstellungen) bietet „Nur Online“, „Nur Lokal“, „Beide behalten“ und
  „Automatisch“, in der Reihenfolge der Spalten. Ohne gültige Basis
  (Revision passt nicht, ältere Abgleiche) gibt es kein „Automatisch“; ein
  Abgleich ohne lokale Änderung trägt die Basis nach. Neue Listenmodelle
  brauchen eine stabile `id`, sonst gelten sie als unteilbar.
- Die Sync-Basis ist der **lokale** Stand: Nach dem Übernehmen eines
  Online-Stands merken `_storeHeroMetadata`/`_storeStateMetadata` den Hash
  dessen, was lokal liegt. Den Schreiber-Hash (`remoteHash`) **nie** als
  `localHash` merken: Kann diese Version den Stand nicht verlustfrei
  darstellen, gälte die verkürzte Fassung sonst als lokale Änderung und würde
  ohne Konflikt hochgeladen (Befund ARCH-07-B10). Ein lokaler Stand, der der
  hiesigen Darstellung des Online-Stands gleicht, gilt als identisch. Ein
  Abgleich allein schreibt nie. Getestet wird das mit
  `speichereFremdenStand` in `test/data/sync_app_versionen_test.dart`.
- Bewertungen eines Dokuments laufen nacheinander (`_abgleichReihenfolge` in
  `SyncingHeroRepository`): Listener, `syncNow` und Uploads lesen sonst
  denselben Ausgangsstand und melden einen Konflikt mit sich selbst. Ein
  Upload überträgt immer den **frisch geladenen** lokalen Stand, nie eine beim
  Aufruf erfasste Fassung. Datensätze mit einer Revision, die dieses Gerät
  schon hinter sich gelassen hat (`_ueberholteRevisionen`), werden ignoriert.
- Die stille Zusammenführung lädt hoch und schreibt erst danach lokal. Wer in
  dieser Zeit speichert, wird nicht überschrieben: `_schreibeHeld` /
  `_schreibeZustand` übertragen seine Änderung auf die zusammengeführte
  Fassung; widerspricht sie dem Online-Stand, bleibt lokal alles stehen, die
  Basis entfällt und ein Konflikt entscheidet. Getestet in
  `test/data/sync_gleichzeitige_abgleiche_test.dart`.
- Ein Übertragungsfehler lässt `saveHero` nie scheitern, gleich welchen Typs:
  Der lokale Stand ist dann schon gespeichert, der Fehler steht im Sync-Status.
- `saveHero` endet wie `saveHeroState` nach dem **lokalen** Speichern; der
  Upload läuft je Held gebündelt im Hintergrund (`_heldUploads`,
  `GebuendelteLaeufe`). Früher wartete jedes Speichern auf die
  Upload-Transaktion, und weil Bogenänderungen je Held nacheinander laufen
  (`reiheBogenvorgangEin`), stauten sich Münzschritte in „Dabei“ und
  Inventaränderungen hinter dem Netz (offline endlos). `syncNow`,
  Konfliktentscheidungen und Tests warten über `warteAufUebertragungen` auf
  beide Upload-Arten; Tests, die nach `saveHero` den Online-Stand prüfen,
  rufen es vorher auf (`test/data/bogen_schnell_aendern_sync_test.dart`).
- Entscheidungen zu Offline-Helden (`Offline-Held: …`-Konflikte beim Wechsel in
  ein Konto) müssen persistiert werden, sonst wiederholt sich die Frage bei
  jedem Start: die Konfliktliste lebt nur im Speicher und keiner der drei
  Auflösungswege verändert das Offline-Profil. `SyncingHeroRepository` schreibt
  dafür ein `OfflineHeroReview` in die Box `offline_hero_review_v1` im
  Konto-Profil (`lib/data/hive_offline_hero_review_store.dart`). Der Offline-Held
  selbst wird nie gelöscht. Widerrufbar unter
  `Einstellungen > Konto & Sync > Offline-Helden`.
- Die Vergleichstabelle kennzeichnet Offline-Helden über
  `SyncConflict.isOfflineHeroConflict`: „Nur Lokal“ ersetzt den Konto-Stand
  durch den Offline-Stand oder übernimmt einen fehlenden Konto-Held. Die
  Namenszeile trägt nur den Konto-Namen bzw. `—`; ein fehlender Konto-Held ist
  keine Cloud-Löschung. „Gespeichert“ erscheint nur mit beiden Zeitstempeln.
- Inhaltlich identische Datensätze sind aber kein Konflikt: `isSyncContentIdentical`
  (`lib/domain/sync_object_diff.dart`) entscheidet das mit derselben Logik wie
  die Konflikt-UI (umsortierte Listen, `lastModified`/`schemaVersion` zählen als
  gleich); in dem Fall übernimmt die App die Online-Version und überspringt den
  Datensatz. Nur echte Unterschiede erzeugen einen Konflikt und werden als
  Tabelle `Feld | Online | Lokal` gezeigt
  (`lib/ui/widgets/sync_conflict_comparison_table.dart` mit den deutschen
  Feldnamen aus `lib/ui/widgets/sync_conflict_field_labels.dart`), sowohl im
  Start-Gate als auch unter `Einstellungen > Konto & Sync`.
- Ein `HeroState` gehört zu genau einem Helden und wird nie gegenläufig zu ihm
  entschieden: Solange zu einem Helden ein Konflikt offen ist, bekommt sein
  Zustands-Konflikt keinen eigenen Listeneintrag, sondern hängt in
  `_boundStateConflicts` am Helden-Konflikt und folgt dessen Entscheidung
  (`keepLocal` schiebt die lokalen Laufzeitwerte hoch, `keepRemote` übernimmt
  die Online-Werte, `keepBoth` gibt der lokalen Kopie die lokalen Werte). Der
  lokale Zustand muss dafür **vor** dem ersten Schreibzugriff eingelesen
  werden, sonst bekommt die Kopie die bereits übernommenen Online-Werte. Ein
  eigener `Zustand:`-Konflikt entsteht nur ohne offenen Helden-Konflikt;
  `SyncConflict.includesHeroState` steuert den Hinweis in der Konflikt-UI.
- Laufzeitzustände (`HeroState`) tragen wie `HeroSheet` ein `lastModified`,
  damit die Konflikt-UI beim `Zustand:`-Konflikt nicht auf beiden Seiten
  `Unbekannt` anzeigt. Gehasht wird ein Zustand ausschließlich über
  `heroStateContentHash` (`lib/domain/sync_models.dart`), das den Zeitstempel
  entfernt — genau wie `heroContentHash`. Wer irgendwo `stableContentHash`
  direkt auf `state.toJson()` anwendet, baut einen Scheinkonflikt bei jedem
  Speichern ein.
- Ohne Helden **und** ohne Login zeigen beide Startseiten eine hervorgehobene
  Konto-Karte (`Anmelden`, `Konto anlegen`) vor dem Anlegen: Bestand über
  `HeroHomeAccountPrompt` (`lib/ui/screens/home/`), UI2 in `KartoHeldenwahl`
  über die Adaptermethode `KartoBestandsAdapter.anmelden`. Sichtbar nur, wenn
  `authServiceProvider` einen Dienst liefert. Geöffnet wird immer
  `openSignInScreen` (`lib/ui/screens/auth/open_sign_in.dart`); der
  `SignInScreen` schließt sich nach Erfolg selbst.
- `FirebaseBootstrapResult.isAccountSyncAvailable` und eine bestätigte
  E-Mail-Adresse steuern gemeinsam den privaten Konto-Sync;
  `isFirestoreAvailable` steht für native Firestore-Funktionen wie
  Gruppen-Cloudaktionen und bleibt auf Windows deaktiviert.
- **Gruppen (`groups_v2`)** laufen über `GruppenSyncService`
  (`lib/data/gruppen_sync_service.dart`) und die Gruppenaktionen in
  `HeroActions` (`erstelleGruppe`, `trittGruppeBei`, `syncGruppen`, …). Aufbau:
  `groups_v2/{id}` (`name`, `ownerUid`, `joinCode`) mit `members/{uid}`,
  `hero_snapshots/{uid}` (eigene Heldenkarte), `shared_heroes/{eintrag}` und
  `shared_info/notizen` und `shared_info/regelprofil` (Regelprofil-Vorgabe,
  nur der Besitzer schreibt, siehe `regeln_herleitung.md`). Beitritt ohne Backend: Der teilbare Beitrittscode ist
  `<groupId>.<joinCode>` (`GruppenBeitrittscode`); die Regel `canJoinGroup`
  vergleicht den `joinCode` per `get()` mit dem Gruppendokument, das nur
  Mitglieder lesen. Der Besitzer erneuert den Code jederzeit (alte Codes
  verfallen). Gemeinsame Einträge (NSC-Begleiter) und Notizen dürfen **alle**
  Mitglieder schreiben; Heldenkarten nur das jeweilige Mitglied (eine Karte je
  Konto und Gruppe). Mitglieder gehen selbst, der Besitzer löscht nur die ganze
  Gruppe. Am Helden markiert `HeroGruppenMitgliedschaft.kontoGruppe` das neue
  Format (nur bei `true` im JSON, Hash-Schutz); Gruppen ohne die Markierung
  stammen aus dem gesperrten Pfad `gruppen/*`, werden nie synchronisiert und
  lassen sich nur lokal entfernen. `syncGruppen` zieht den neueren Stand je
  gemeinsamem Eintrag, schreibt neuere lokale Stände hoch und entfernt
  Verschwundenes aus der Gruppe des Helden; es ändert nur `externeHeldIds` und
  `gruppenName`. Ein gemeinsamer Eintrag landet erst nach dem Upload lokal.
  Abgeglichen wird beim „Synchronisieren“ auf der Gruppen-Seite und automatisch
  vor „Gefecht beginnen“ (`syncGruppenVorGefecht` in `GefechtEinstieg`, acht
  Sekunden Zeitlimit; ein Fehler zeigt nur eine Meldung, das Gefecht startet
  mit dem lokalen Stand).
  Mitglied ist laut Regeln nur, wer einen Mitgliedseintrag in einer
  **bestehenden** Gruppe hat (`isGroupMember` prüft auch das Gruppendokument);
  ein Eintrag, der das Löschen überlebt, gibt keinen Zugriff mehr. Lesen und
  Aufräumen darf zusätzlich der Besitzer ohne eigenen Eintrag (`canReadGroup`),
  damit `loescheGruppe` nach einem Abbruch wiederholbar bleibt. Es entwertet
  zuerst den Beitrittscode; `entferneMitglied` erneuert ihn ebenfalls.
  Regeln: `functions/test/firestore_rules.rules.ts` (`npm run test:rules`,
  Java 21). **Mitglieder entfernen (22.11.2026):** Der Besitzer wählt im Menü der
  Heldenkarte „Aus der Gruppe entfernen“ (`GruppeMitgliederListe`, nur mit
  Sync und nur an Mitgliedskarten, nicht an gemeinsamen Einträgen). Die Aktion
  `entferneGruppenMitglied` (`hero_actions.dart`) löst die UID **frisch** aus
  `hero_snapshots` über die Held-ID der Karte auf, denn `ExternerHeld` speichert
  keine UID (kein Modellfeld): Bei keinem oder mehreren Treffern entfernt sie
  nichts (eine Karte kann fremde Held-IDs behaupten), der Besitzer ist nie
  Ziel. Dann `entferneMitglied` (Karte, Mitgliedseintrag, neuer Code) und ein
  Abgleich der Gruppe; ein Abgleichfehler kippt das Ergebnis nicht. Die Regeln
  bleiben die Grenze (Besitzer löscht fremde Einträge). Mitglieder ohne oder
  mit mehrdeutiger Karte (Beitritt ohne Karte liest trotzdem alles mit) zeigt
  der Besitzer-Bereich „Zugänge verwalten“ (`gruppenZugaengeProvider` aus
  `members`, `ladeMitgliedUids`); dort entfernt `entferneGruppenMitgliedNachUid`
  direkt per UID. Offen: Live-Listener
  statt manuellem „Synchronisieren“, Gruppen unter Windows (REST-Transport ohne
  Firestore-SDK).
- Unlesbare Online-Dokumente werden einzeln übersprungen (`dekodiereEinzeln`
  in beiden Gateways), und `syncNow` gleicht jeden Helden für sich ab: Ein
  einzelner Fehlschlag (kein Fehler der Leitung) steht danach im Sync-Status,
  die übrigen Helden gleichen trotzdem ab. Fehlt der Online-Stand eines laut
  Metadaten abgeglichenen Helden spurlos, meldet der Status das, statt den
  Upload still zu überspringen.
