# Datenschutz- und Rechtstext-Betrieb

Stand: 18. Oktober 2026. Diese technische Dokumentation ersetzt keine
individuelle Rechtsberatung. Die veröffentlichten Texte und die dokumentierte
Fanprojekt-Freigabe müssen vor dem öffentlichen Release fachlich geprüft werden.

## Öffentliche Seiten und Pflichtangaben

Die Flutter-Web-App stellt `/datenschutz` und `/impressum` ohne Anmeldung bereit.
Beide Texte sind außerdem unter `Einstellungen > Rechtliches` verlinkt. Die
Kontaktdaten kommen aus öffentlichen Build-Parametern:

- `LEGAL_RESPONSIBLE_NAME`
- `LEGAL_STREET_ADDRESS`
- `LEGAL_POSTAL_CODE`
- `LEGAL_CITY`
- `LEGAL_COUNTRY`
- `LEGAL_CONTACT_EMAIL`

CI und `tool/deploy_web.ps1` brechen einen Release ab, sobald einer dieser Werte
fehlt. Lokale Entwicklungsbuilds zeigen stattdessen eine unübersehbare Warnung.
Die Werte sind kein Secret: Sie erscheinen bestimmungsgemäß im Impressum.

Die Registrierung verlangt eine aktive Kenntnisnahme der verlinkten
Datenschutzerklärung. Die Formulierung ist bewusst keine Einwilligung: Konto
und Sync beruhen auf der angeforderten App-Funktion, während optionale
Verarbeitungen separat erklärt und ausgelöst werden. Nach der Registrierung
sendet Firebase eine Bestätigungs-E-Mail. Unbestätigte Konten bleiben lokal
nutzbar, erhalten aber keinen Zugriff auf Firestore, Storage, Gruppen oder das
Feedback-Backend. Der Passwort-Reset antwortet unabhängig vom Kontobestand mit
derselben neutralen Meldung.

## Verzeichnis der Verarbeitungstätigkeiten

| Vorgang | Daten | Zweck | Rechtsgrundlage | Empfänger | Löschung |
|---|---|---|---|---|---|
| Lokale Heldenverwaltung | Helden, Einstellungen, lokale Geheimnisse | App-Funktion | Vertrag bzw. Nutzeranfrage | keine | durch Nutzer oder Betriebssystem |
| Konto und Sync | E-Mail, Auth-Metadaten, Helden, Zustände, Sync-Metadaten | geräteübergreifender Sync | Art. 6 Abs. 1 lit. b DSGVO | Google/Firebase | Konto-/Einzellöschung, danach Anbieterfristen |
| Avatare | Bilddateien unter Konto-UID | Anzeige und Sync | Art. 6 Abs. 1 lit. b DSGVO | Google Cloud Storage | Einzellöschung oder Kontolöschung |
| App-Sicherheit | IP-, Geräte-, Token- und App-Check-Daten | Missbrauchs- und Zugriffsschutz | Art. 6 Abs. 1 lit. f DSGVO | Google/Firebase | Anbieter- und Sicherheitsfristen |
| Feedback | freigegebener Text, technische Diagnose, Request-ID | öffentliches GitHub-Issue | Art. 6 Abs. 1 lit. a DSGVO | GitHub, öffentlich | Metadaten 7 Tage; Issue grundsätzlich unbefristet bzw. auf Anfrage |
| Bildgenerierung | Prompt, optionales Referenzbild | angeforderte Bildgenerierung | Art. 6 Abs. 1 lit. a DSGVO | OpenAI | standardmäßige Abuse-Logs bis zu 30 Tage, vorbehaltlich Ausnahmen |
| Kartenbild (eigene Kacheln) | IP-Adresse, Browserangaben bzw. App-Kennung; keine Helden- oder Kontodaten | Hintergrund der Aventurien-Karte (Standort-Kachel, Vollbild), nur in Builds mit `KARTEN_KACHELN` | Art. 6 Abs. 1 lit. f DSGVO (Auslieferung des Kartenbilds wie das Hosting der App) | Google/Firebase (Hosting-Site `heldensync-karten`) | Kacheln im Browser- bzw. Bildcache; Serverprotokolle nach Firebase-Vorgaben |
| Ortsdaten (Avesmaps) | IP-Adresse, App-Kennung bzw. Browserangaben, bei der Ersatzsuche der eingegebene Ortsname, bei den Ortsdetails die Kennung des Standorts, bei Reisewegen die Kennungen von Start- und Zielort samt Wegarten und Optimierung; keine Helden- oder Kontodaten | Ortsauswahl mit Kartenposition (Standort, Reiseroute), Standort-Kachel (Lageskizze, Gebiete), Reisewege der Reiseroute | Art. 6 Abs. 1 lit. b DSGVO (vom Nutzer ausgelöste Ortsfunktion) | Betreiber von Avesmaps (avesmaps.de) | Ortsliste und Reisewege (je Weg 30 Tage) lokal bis zur Löschung der App-Daten; Serverprotokolle nach Vorgabe des Betreibers |
| Klangkulisse (Freesound) | IP-Adresse, Geräte- bzw. Browserangaben, OAuth-Zugangstoken des eigenen Freesound-Kontos, Suchbegriffe; keine Helden- oder Kontodaten | Hintergrundklänge, Musik und Effekte im optionalen Klangpult | Art. 6 Abs. 1 lit. b DSGVO (vom Nutzer ausgelöste Funktion) | Freesound (Universitat Pompeu Fabra, Barcelona) | Zugangstoken im sicheren Gerätespeicher bis zur Abmeldung; keine lokale Kopie der Klänge; Serverprotokolle nach Vorgabe des Betreibers |

Firebase Authentication wird laut Firebase ausschließlich in US-Rechenzentren
verarbeitet. Andere verwendete Firebase-Dienste können auf globaler
Infrastruktur laufen. Maßgeblich bleiben die jeweils aktuellen
Verarbeitungsbedingungen, Unterauftragsverarbeiter und Transfermechanismen:

- https://firebase.google.com/support/privacy/
- https://firebase.google.com/terms/data-processing-terms
- https://developers.openai.com/api/docs/guides/your-data

## Technische und organisatorische Maßnahmen

- kontogebundene Firestore-/Storage-Regeln und standardmäßig gesperrte Pfade;
- TLS durch Firebase Hosting und Dienstendpunkte;
- App Check, widerrufsgeprüfte ID-Tokens und E-Mail-Verifikation vor
  gehärteten Feedback-Aufrufen;
- minimal berechtigte Service-Identitäten als Zielzustand;
- verschlüsselte Remote-Geheimnisse, getrennte Passphrase und keine
  dauerhafte Schlüsselablage im Web als Zielzustand;
- eng begrenzte CORS-Origins, Bild-MIME-Typen und Security-Header;
- Rate-Limits, kurze Metadatenfristen, Secret-Rotation und Zugriffsprüfungen;
- Dependency-, Secret- und SAST-Prüfungen sowie getrennte Deploy-Freigaben.

Offene Zielzustände dürfen nicht als bereits produktiv dargestellt werden.
Der konkrete Rollout- und Incident-Ablauf steht in
[`security_operations.md`](security_operations.md).

## Löschkonzept und Betroffenenanfragen

Die App bietet unter `Einstellungen > Konto & Sync` eine automatisierte
Kontolöschung an. Nach erneuter Passworteingabe entfernt die Backend-Function
idempotent den Firestore-Nutzerbaum einschließlich Remote-Geheimnissen,
Gruppenbesitz beziehungsweise Mitgliedschaften, Feedback-Metadaten,
Registrierungsartefakte, Avatare und zuletzt das Firebase-Auth-Konto. Das
ID-Token wird einschließlich Widerrufsstatus geprüft, die E-Mail muss bestätigt
sein und die Anmeldung darf höchstens fünf Minuten zurückliegen.

Lokale Daten werden wegen ihrer Gerätebindung separat und standardmäßig
abgewählt angeboten. Bei Zustimmung entfernt die App die lokalen Geheimnisse
(Katalog-Passwort, API-Key) und dieselben Kontodaten wie beim Abmelden; reine
Offline-Helden bleiben erhalten. Gemeinsame Einträge (`shared_heroes`,
`shared_info`) in Gruppen anderer bleiben samt Urheber-UID für die Gruppe
erhalten; auf Anfrage werden sie über `LEGAL_CONTACT_EMAIL` entfernt.
Öffentliche GitHub-Issues sind ausdrücklich ausgenommen; Lösch- und
Auskunftsanfragen werden ebenfalls über `LEGAL_CONTACT_EMAIL` bearbeitet und
dokumentiert.

Der Quellstand allein bedeutet noch keinen Live-Betrieb. Vor der Veröffentlichung
müssen die passende Test- beziehungsweise Produktions-Function separat
bereitgestellt und der Ablauf gemäß
[`account_deletion_operations.md`](account_deletion_operations.md) abgenommen
werden.

Für Auskunft und Datenübertragbarkeit ist ein maschinenlesbarer Kontoexport
vorgesehen. Öffentliche GitHub-Issues benötigen eine gesonderte Prüfung, weil
Forks, Benachrichtigungen und externe Caches nicht vollständig kontrolliert
werden können.

## Speichertechnologien und Einwilligung

Die App nutzt lokale Browser-/Gerätespeicherung ausschließlich für die vom
Nutzer angeforderten Funktionen. Analytics, Marketing und Werbe-Tracking sind
nicht eingebunden. Daher wird derzeit kein Cookie-Banner angezeigt. Jede neue
Telemetrie oder Drittanbieter-Einbindung erfordert vor Aktivierung eine erneute
Prüfung von Datenschutzerklärung, Rechtsgrundlage und § 25 TDDDG.
