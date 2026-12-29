import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dsa_heldenverwaltung/domain/probe_engine.dart';
import 'package:dsa_heldenverwaltung/domain/dice_log_entry.dart';
import 'package:dsa_heldenverwaltung/domain/hero_unterwegs.dart';
import 'package:dsa_heldenverwaltung/rules/derived/begleiter_zustand_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/reittier_probe_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/ressourcen_aenderung_rules.dart';
import 'package:dsa_heldenverwaltung/state/hero_computed_snapshot.dart';
import 'package:dsa_heldenverwaltung/ui2/shell/karto_verwaltungs_ziel.dart';

/// Prüft das Verlassen eines Editors; false erhält Ansicht und Entwurf.
typedef KartoVerlassenPruefung = Future<bool> Function();

/// Ressourcen, die der Spielbereich über den Bestandsweg bearbeiten lässt.
///
/// Eigener Aufzählungstyp, weil `ResourceType` und `VitalKind` in `lib/ui/`
/// liegen und UI2 von dort nichts importiert. Die Zuordnung auf den
/// Bestandstyp macht ausschließlich die Brücke.
enum KartoRessource {
  /// Lebensenergie (LeP).
  lebensenergie,

  /// Ausdauer (AuP).
  ausdauer,

  /// Astralenergie (AsP); nur bei aktivierter Magie.
  astralenergie,

  /// Karmaenergie (KaP); nur bei aktivierten göttlichen Ressourcen.
  karma,
}

/// Begrenzte Übergangsbrücke zu bestehenden Fachansichten und Dialogen.
abstract interface class KartoBestandsAdapter {
  /// Baut die gemeinsame Verwaltung und registriert ihren Leave-Guard.
  ///
  /// Über [ziel] schlägt eine Kachel der Spielansicht den passenden Abschnitt
  /// auf (Kachel-Shortcut). Die Verwaltung setzt den Wechsel über denselben
  /// Weg um wie ein Tippen auf den Reiter, also mit der Prüfung ungespeicherter
  /// Änderungen.
  Widget verwaltung({
    required String heroId,
    required bool korrekturenGesperrt,
    required ValueChanged<KartoVerlassenPruefung?> onVerlassenRegistriert,
    KartoVerwaltungsZiel? ziel,
  });

  /// Zeigt den Katalog der vorhandenen Steigerungssitzung.
  Widget planKatalog(String heroId);

  /// Zeigt Vorschau und Historie derselben Sitzung.
  Widget planHistorie(String heroId);

  /// Baut die vorhandenen Eigenschafts-Schnellproben.
  ///
  /// Der Snapshot wird durchgereicht, damit die Brücke keine zweite
  /// Providerbeobachtung für dieselben Werte aufmacht.
  Widget spielEigenschaftsproben({
    required String heroId,
    required HeroComputedSnapshot werte,
  });

  /// Baut die vorhandenen Kampf-Schnellproben samt Nebenhand und Schild.
  Widget spielKampfproben({
    required String heroId,
    required HeroComputedSnapshot werte,
  });

  /// Baut die häufigen Proben des Helden (ARCH-01): antippbar, mit Verwalten
  /// (Reihenfolge, Entfernen).
  ///
  /// Gewürfelt wird über denselben Weg wie in der Probensuche; gespeichert
  /// wird nur ein Verweis je Probe, nie ein Wert.
  Widget spielFavoritenproben({required String heroId});

  /// Baut die Anzeige laufender Effekte — ohne eigene Schaltfläche.
  ///
  /// Die Verwaltenaktion steht laut Projektrichtlinie im Abschnittskopf der
  /// aufrufenden Ansicht und läuft über [effekte].
  Widget spielEffekte({
    required String heroId,
    required HeroComputedSnapshot werte,
  });

  /// Baut das vorhandene Würfelprotokoll samt seiner Filter.
  ///
  /// Mit [hoechstens] nur die neuesten so vielen Würfe, ohne Filter – die
  /// knappe Fassung der Spielansicht.
  Widget spielProtokoll(HeroComputedSnapshot werte, {int? hoechstens});

  /// Baut Belastung, Wunden und Statuswerte aus denselben Werten.
  ///
  /// Ohne [mitBelastung] entfallen Erschöpfung und Überanstrengung; die
  /// Spielansicht führt sie in „Dabei“.
  Widget spielZustand({
    required String heroId,
    required HeroComputedSnapshot werte,
    bool mitBelastung = true,
  });

  /// Öffnet Anlegen, Import und weitere Aktionen der bisherigen Heldenliste.
  Future<void> heldenVerwalten(BuildContext context);

  /// Öffnet Login oder Registrierung für den optionalen Konto-Sync.
  ///
  /// Die leere Heldenwahl bietet das ohne Konto prominent an; Bildschirm und
  /// Auth-Dienst bleiben beim Bestand.
  Future<void> anmelden(BuildContext context, {bool registrieren = false});

  /// Öffnet Einstellungen und prüft vor einem dortigen Oberflächenwechsel.
  Future<void> einstellungen(
    BuildContext context, {
    KartoVerlassenPruefung? vorOberflaechenwechsel,
  });

  /// Öffnet die gemeinsame Probensuche mit bestehenden Würfelaktionen.
  ///
  /// Jeder Treffer trägt einen Stern, der die Probe in die häufigen Proben
  /// ([spielFavoritenproben]) aufnimmt.
  Future<void> probeSuchen({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
  });

  /// Würfelt die Probe eines Protokolleintrags nochmal über den normalen
  /// Probendialog (SPIEL-01); meldet, wenn sie nicht mehr im Bogen steht.
  Future<void> probeWiederholen({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required DiceLogEntry eintrag,
  });

  /// Ob der Regelnachschlag auf dieser Plattform verfügbar ist.
  ///
  /// Der Regelwerk-Index läuft nur auf Desktop und im Web; wo er fehlt, blendet
  /// die Spielansicht den Einstieg aus.
  bool get regelnNachschlagenVerfuegbar;

  /// Öffnet die Volltextsuche in den Regelwerken (heldenunabhängig).
  Future<void> regelnNachschlagen({required BuildContext context});

  /// Öffnet die durchsuchbaren Berechnungsschritte aller erklärbaren Werte
  /// (ARCH-04); gerechnet wird ausschließlich in den Regelmodulen.
  Future<void> berechnungsschritte({
    required BuildContext context,
    required String heroId,
  });

  /// Öffnet die Karte „Regelprofil“ des Bestands (ARCH-04): festgehaltene
  /// Pakete, Updatevorschau, Zusatzpakete und Lösen des Profils.
  ///
  /// Geschrieben wird nur über die ausdrücklichen Aktionen der Karte.
  Future<void> regelprofil({
    required BuildContext context,
    required String heroId,
  });

  /// Öffnet die vorhandene Rastbedienung.
  Future<void> rast({required BuildContext context, required String heroId});

  /// Öffnet den geführten Ablauf „Schaden erhalten“.
  ///
  /// Gerechnet und gespeichert wird im Bestand (`schaden_rules.dart`,
  /// Ablauf `SchadenErhalten`); UI2 kennt keine Würfel- oder Wundlogik.
  Future<void> schadenErhalten({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
  });

  /// Öffnet die vorhandene Verwaltung laufender Effekte.
  Future<void> effekte({required BuildContext context, required String heroId});

  /// Öffnet die vorhandene Bedienung einer einzelnen Ressource.
  ///
  /// Der Spielbereich zeigt Ressourcen nur an; Schrittweiten, Überheilung und
  /// Untergrenze bleiben beim Bestandswidget, damit es keine zweite
  /// Plus-/Minus-Logik gibt.
  Future<void> ressourceBearbeiten({
    required BuildContext context,
    required String heroId,
    required KartoRessource ressource,
  });

  /// Verschiebt eine Ressource des Helden um [schritt] (Knöpfe der breiten
  /// Ressourcenkachel).
  ///
  /// Gerechnet wird im Bestand auf dem frisch geladenen, gespeicherten Wert,
  /// nie auf dem angezeigten; die Untergrenze und die Überheilung bleiben dort.
  /// Die Spielansicht ruft das ohne Re-Entrancy-Guard auf, damit jeder
  /// schnelle Klick zählt.
  Future<void> ressourceSchritt({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required KartoRessource ressource,
    required int schritt,
  });

  /// Ändert einen laufenden Wert (LeP, AsP, AuP) eines Begleiters (V2).
  ///
  /// Gerechnet wird im Bestand auf dem gespeicherten Wert
  /// (`aendereBegleiterPool`), nie auf dem angezeigten; die Spielansicht
  /// ruft das ohne Re-Entrancy-Guard auf, damit jeder schnelle Klick zählt.
  Future<void> begleiterWertAendern({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required String begleiterId,
    required BegleiterPool pool,
    required RessourcenAenderung aenderung,
  });

  /// Ändert den Wundzähler des Begleiters [begleiterId] um [schritt].
  ///
  /// Gerechnet wird im Bestand auf dem gespeicherten Wert. Wie [begleiterWertAendern] ohne Re-Entrancy-Guard.
  Future<void> begleiterWundenAendern({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required String begleiterId,
    required int schritt,
  });

  /// Öffnet „Schaden erhalten“ für den Begleiter [begleiterId].
  ///
  /// Der Bestandsdialog bucht LeP, Wunden und Protokoll in einem Schritt auf
  /// den gespeicherten Zustand.
  Future<void> begleiterSchaden({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required String begleiterId,
  });

  /// Würfelt [request] für einen Begleiter und protokolliert die Probe.
  ///
  /// Anders als bei Gefechtsproben des Helden bleibt der situative
  /// Modifikator im Dialog änderbar: Vorher fragt ihn niemand ab.
  Future<void> begleiterProbe({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required ResolvedProbeRequest request,
  });

  /// Würfelt eine Probe für das Reittier [begleiterId] und protokolliert sie.
  ///
  /// Reiten (mit dem Stufenmodifikator des Reittiers) oder LO; nur eine
  /// Würfelhilfe, gebucht wird nichts. Kann die Probe nicht aufgebaut werden
  /// (Reiten nicht geführt, Werte noch nicht geladen), erscheint der Grund als
  /// Meldung.
  Future<void> reittierProbe({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required String begleiterId,
    required ReittierProbeArt art,
  });

  /// Öffnet die vollständige Beschreibung des Zaubers [zauberId] (Wirkung,
  /// Varianten, Modifikationen, Quelle) schreibgeschützt.
  ///
  /// Geschützte Langtexte bleiben ohne Freischaltung gesperrt; geschrieben
  /// wird nichts am Helden. Ein unbekannter Zauber öffnet nichts.
  Future<void> zauberDetailsOeffnen({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required String zauberId,
  });

  /// Speichert den Standort des Helden im Laufzeitzustand.
  ///
  /// Schreibt frisch über `aendereZustandMitMeldung` und ersetzt nur die
  /// Felder `standort` und `standortOrtId`; ein leerer Text entfernt den
  /// Standort. [ortId] ist die Kennung eines ausdrücklich gewählten Orts,
  /// [kartenX]/[kartenY] seine Position (für die Station, falls das
  /// Verzeichnis den Ort nicht kennt). Ohne Wahl behält ein gleichbleibender
  /// Name den bisherigen Verweis, sonst verknüpft ein eindeutiger Name
  /// (`standortOrtIdNachWechsel`).
  Future<void> standortSetzen({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required String standort,
    String ortId = '',
    double? kartenX,
    double? kartenY,
  });

  /// Hält eine Reise im Laufzeitzustand fest.
  ///
  /// Schreibt frisch über `aendereZustandMitMeldung` genau ein Dokument:
  /// [unterwegs] ersetzt die laufende Reise (`null` beendet sie), ein
  /// gesetzter [standort] zugleich den Standort samt Verweis
  /// [standortOrtId] (leer ohne Verweis). Anders als [standortSetzen] legt
  /// der Weg keine Station an; die schreibt der Reiseablauf selbst am Bogen.
  /// Liefert, ob gespeichert wurde.
  Future<bool> reiseZustandSetzen({
    required BuildContext context,
    required WidgetRef ref,
    required String heroId,
    required HeroUnterwegs? unterwegs,
    String? standort,
    String standortOrtId = '',
  });

  /// Öffnet die Vertrautenaktionen (Vereinigung, Zauber würfeln, Proben …).
  Future<void> vertrautenAktionen({
    required BuildContext context,
    required String heroId,
    required String begleiterId,
  });

  /// Baut das Avatarbild eines Helden als quadratische Flaeche.
  ///
  /// Liegt in der Bruecke, weil Bilder ausschliesslich ueber
  /// `AvatarGalleryImage` gerendert werden duerfen: dort haengen die drei
  /// getrennten Zustaende (Laden, kein Bild, Fehlschlag mit Grund) und die
  /// Weitergabe der Bytes per Identitaet, ohne die der globale `ImageCache`
  /// bei jedem Rebuild verfehlt wird. Ein eigenes Bildwidget in UI2 auf
  /// `avatarBytesProvider` waere der naheliegende, aber falsche Weg.
  ///
  /// Der Ausschnitt richtet sich am erkannten Gesicht aus (Rahmung
  /// `portraet`), damit der runde Ring den Kopf zeigt und nicht die Brust.
  ///
  /// [ersatz] erscheint, solange kein Bild vorliegt oder es nicht ladbar ist.
  Widget heldenbild({
    required String heroId,
    required String dateiname,
    required double groesse,
    required Widget ersatz,
  });
}
