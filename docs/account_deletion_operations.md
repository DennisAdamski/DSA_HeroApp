# Betrieb der Kontolöschung

Stand: 18. Oktober 2026. Die Implementierung ist erst produktiv verfügbar,
wenn Function und passender Client-Build getrennt veröffentlicht und gemeinsam
abgenommen wurden.

## Sicherheits- und Löschreihenfolge

Der Client verlangt das aktuelle Passwort und reauthentifiziert direkt vor der
Anfrage. Die Function akzeptiert ausschließlich eine bestätigte E-Mail, ein
widerrufsgeprüftes Firebase-ID-Token und eine höchstens fünf Minuten alte
Anmeldung. Ein mitgesendeter App-Check-Token muss gültig sein. Ein fehlender
Token bleibt vorläufig zulässig, weil Windows noch keinen produktiven
App-Check-Provider besitzt.

Die serverseitige Reihenfolge ist absichtlich wiederholbar:

1. `users/{uid}` rekursiv einschließlich privater Remote-Geheimnisse löschen;
2. eigene `groups_v2` löschen, sonst Mitgliedschaft und Heldensnapshot dieser
   UID entfernen;
3. `feedbackSubmissions` und `feedbackRateLimits` dieser UID entfernen;
4. E-Mail-gebundene Registrierungstickets und Rate-Limit-Metadaten entfernen;
5. Storage-Präfix `avatars/{uid}/` entfernen;
6. Firebase-Auth-Konto zuletzt löschen.

Öffentliche GitHub-Issues werden nicht automatisch entfernt. Die Function gibt
keine internen Fehlerdetails an den Client zurück. Bei einem Verbindungsabbruch
ist der Endzustand möglicherweise bereits erreicht; die App wiederholt die
destruktive Anfrage deshalb nicht automatisch.

## Lokale Bereinigung

Lokale Daten sind im Dialog standardmäßig abgewählt. Bei ausdrücklicher Auswahl
trennt die App den Remote-Settings-Schreibweg, entfernt Katalog-Passwort und
API-Key und merkt das Konto in `BestaetigteAbmeldung` vor. Nach dem Abmelden
räumt `KontoProfilBereinigung` das Kontoprofil wie bei jeder Abmeldung. Reine
Offline-Helden bleiben unberührt. Ohne Auswahl bleiben die Daten liegen.

## Bestätigung nach der Löschung

Die Löschung meldet das Gerät ab und baut dabei die App neu auf. Das Ergebnis liegt
deshalb in `abgeschlosseneKontoloeschung`; `KontoGeloeschtHinweis` zeigt es über dem
neuen Aufbau, bis der Nutzer es bestätigt.

## Bekannte Grenzen

- Gemeinsame Gruppeneinträge (`shared_heroes`, `shared_info`) in Gruppen anderer
  bleiben samt `createdByUid`/`updatedByUid` erhalten.
- Ein zweites, noch angemeldetes Gerät behält sein ID-Token bis zu einer Stunde.
  Die Firestore-Regeln prüfen keinen Widerruf; gleicht es in dieser Zeit ab,
  können unter `users/{uid}` wieder Dokumente entstehen.

## Getrennter Rollout

Vor einem Test-Web-Build:

```powershell
firebase deploy --only functions:accountDeletionApiTest
```

Nach erfolgreicher Testabnahme wird Produktion separat freigegeben:

```powershell
firebase deploy --only functions:accountDeletionApi
```

Der Build erhält die jeweilige URL über `ACCOUNT_DELETION_API_URL`. CI und
`tool/deploy_web.ps1` setzen für `test` und `production` automatisch den
passenden Export. Ein pauschales Functions- oder Firebase-Deployment ist nicht
Teil dieses Ablaufs.

## Abnahme und Teilfehler

- falsches Passwort, unbestätigte E-Mail und mehr als fünf Minuten alte
  Anmeldung werden ohne Datenänderung abgewiesen;
- fremde Origin sowie ein ungültiger mitgesendeter App-Check-Token werden
  abgewiesen;
- nach einem Fehler vor dem letzten Schritt bleibt das Auth-Konto für einen
  erneuten manuellen Versuch erhalten;
- ein Fehler der optionalen lokalen Bereinigung verhindert die Abmeldung nicht,
  wird aber ausdrücklich als lokaler Rest gemeldet;
- nach erfolgreicher Cloud-Löschung darf kein Zugriff auf Firestore, Storage
  oder die Auth-Sitzung mehr möglich sein;
- der Löschlauf wird mit bereits fehlenden Dokumenten und Dateien wiederholt;
- öffentliche GitHub-Issues bleiben bestehen und werden nur nach individueller
  Prüfung über den Kontaktweg bearbeitet.
