import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'package:dsa_heldenverwaltung/ablaeufe/reihenfolge_je_held.dart';
import 'package:dsa_heldenverwaltung/data/hero_repository.dart';
import 'package:dsa_heldenverwaltung/data/sync/gebuendelte_laeufe.dart';
import 'package:dsa_heldenverwaltung/data/sync/konflikt_wiederanlauf.dart';
import 'package:dsa_heldenverwaltung/data/sync/offline_hero_review_store.dart';
import 'package:dsa_heldenverwaltung/data/sync/remote_hero_sync_gateway.dart';
import 'package:dsa_heldenverwaltung/data/sync/sync_basis_store.dart';
import 'package:dsa_heldenverwaltung/data/sync/sync_konflikt_vorgang.dart';
import 'package:dsa_heldenverwaltung/data/sync/sync_metadata_store.dart';
import 'package:dsa_heldenverwaltung/data/sync/sync_wiederholung.dart';
import 'package:dsa_heldenverwaltung/data/unlesbare_helden_quelle.dart';
import 'package:dsa_heldenverwaltung/data/vorgangsjournal.dart';
import 'package:dsa_heldenverwaltung/domain/hero_sheet.dart';
import 'package:dsa_heldenverwaltung/domain/hero_state.dart';
import 'package:dsa_heldenverwaltung/domain/sync_controller.dart';
import 'package:dsa_heldenverwaltung/domain/sync_errors.dart';
import 'package:dsa_heldenverwaltung/domain/sync_models.dart';
import 'package:dsa_heldenverwaltung/domain/sync_object_diff.dart';
import 'package:dsa_heldenverwaltung/domain/sync_zusammenfuehrung.dart';

part 'syncing_hero_repository_vorgang.dart';
part 'syncing_hero_repository_wiederholung.dart';
part 'syncing_hero_repository_zusammenfuehrung.dart';

/// Wie lange ein Tombstone online bleibt, bevor der Abgleich ihn entfernt
/// (SYNC-11). Ein Gerät, das länger offline war, lädt einen dort noch
/// vorhandenen Helden danach wieder hoch.
const Duration kTombstoneAufbewahrung = Duration(days: 180);

/// HeroRepository-Dekorator mit accountgebundenem Remote-Sync.
///
/// Die UI liest und schreibt weiterhin gegen die lokale Repository-Abstraktion.
/// Dieses Repository spiegelt Aenderungen nach Remote, zieht Remote-Aenderungen
/// in den lokalen Cache und erzeugt explizite Konflikte statt stiller
/// Ueberschreibungen, sobald beide Seiten seit der letzten Basisrevision
/// geaendert wurden. Liegt der Inhalt dieser Basis vor ([basisStore]),
/// fuehrt es beide Staende vorher zusammen; ein Konflikt entsteht nur noch
/// fuer Werte, die beide Seiten verschieden geaendert haben (ARCH-06).
class SyncingHeroRepository
    implements HeroRepository, AppSyncController, UnlesbareHeldenQuelle {
  /// Erstellt ein synchronisierendes Repository.
  SyncingHeroRepository({
    required this.local,
    required this.remote,
    required this.metadataStore,
    required this.accountId,
    this.accountEmail,
    OfflineHeroReviewStore? offlineReviewStore,
    SyncBasisStore? basisStore,
    Vorgangsjournal? journal,
    bool startRemoteListener = true,
    this.wiederholung,
    DateTime Function()? uhr,
  }) : _uhr = uhr ?? DateTime.now,
       _beobachten = startRemoteListener,
       offlineReviewStore =
           offlineReviewStore ?? InMemoryOfflineHeroReviewStore(),
       basisStore = basisStore ?? SpeicherSyncBasisStore(),
       journal = journal ?? SpeicherVorgangsjournal() {
    _journalBereit = _ladeJournal();
    _starteBeobachtung();
  }

  /// Wiederanlauf nach Fehlern (SYNC-12); `null` schaltet ihn ab.
  ///
  /// Die App setzt ihn im Startup-Gate. Tests lassen ihn meist weg, damit
  /// kein Fehler einen Timer hinterlässt.
  final SyncWiederholung? wiederholung;

  // Ob die Online-Dokumente beobachtet werden (`startRemoteListener`).
  final bool _beobachten;
  bool _geschlossen = false;
  Timer? _wiederholungsTimer;
  int _wiederholungsVersuch = 0;
  Timer? _beobachtungsTimer;
  int _beobachtungsVersuch = 0;

  /// Lokales, offline-faehiges Repository.
  final HeroRepository local;

  // Uhr für die Aufbewahrungsfrist der Tombstones; in Tests ersetzbar.
  final DateTime Function() _uhr;

  /// Remote-Gateway fuer private Kontodaten.
  final RemoteHeroSyncGateway remote;

  /// Lokaler Metadatenspeicher fuer Basisrevisionen.
  final SyncMetadataStore metadataStore;

  /// Speicher fuer bereits getroffene Offline-Helden-Beschluesse.
  final OfflineHeroReviewStore offlineReviewStore;

  /// Inhalte der zuletzt abgeglichenen Staende fuer die Zusammenfuehrung.
  final SyncBasisStore basisStore;

  /// Journal der Konfliktentscheidungen (ARCH-06); überlebt den Neustart nur
  /// mit dem Hive-Journal des Profils.
  final Vorgangsjournal journal;

  /// Konto-ID des angemeldeten Users.
  final String accountId;

  /// Anzeigename oder E-Mail des angemeldeten Users.
  final String? accountEmail;

  final StreamController<SyncStatusSnapshot> _statusController =
      StreamController<SyncStatusSnapshot>.broadcast();
  final Map<String, _HeroConflictDetails> _heroConflicts =
      <String, _HeroConflictDetails>{};
  final Map<String, _OfflineHeroConflictDetails> _offlineHeroConflicts =
      <String, _OfflineHeroConflictDetails>{};
  final Map<String, _StateConflictDetails> _stateConflicts =
      <String, _StateConflictDetails>{};
  final Map<String, _DeletedHeroConflictDetails> _deletedHeroConflicts =
      <String, _DeletedHeroConflictDetails>{};

  /// Zustands-Konflikte, die an einen offenen Helden-Konflikt gebunden sind.
  ///
  /// Schluessel ist die Helden-ID. Ein `HeroState` gehoert zu genau einem
  /// Helden und darf nicht gegenlaeufig zu ihm entschieden werden -- diese
  /// Konflikte erscheinen deshalb nicht als eigener Listeneintrag, sondern
  /// werden mit der Entscheidung zum Helden aufgeloest.
  final Map<String, _BoundStateConflict> _boundStateConflicts =
      <String, _BoundStateConflict>{};
  final Map<String, SyncObjectDiff> _conflictDiffCache =
      <String, SyncObjectDiff>{};

  /// Zuletzt zur Pruefung uebergebene Helden des Offline-Profils.
  ///
  /// Wird gebraucht, um einen widerrufenen Beschluss ohne erneutes Oeffnen der
  /// Offline-Box wieder als Konflikt stellen zu koennen.
  List<HeroSheet> _offlineHeroesForReview = const <HeroSheet>[];

  StreamSubscription<List<RemoteHeroRecord>>? _heroSubscription;
  StreamSubscription<List<RemoteHeroStateRecord>>? _stateSubscription;

  /// Zustands-Uploads je Held: nie zwei gleichzeitig, schnelle Folgen gebündelt.
  late final GebuendelteLaeufe _zustandsUploads = GebuendelteLaeufe(
    nachLauf: _uebernimmZurueckgestelltenZustand,
  );

  /// Bogen-Uploads je Held, wie [_zustandsUploads]: Das Speichern wartet
  /// nicht auf die Cloud, schnelle Folgen ergeben höchstens zwei
  /// Übertragungen. Online-Stände, die währenddessen eintreffen, bewertet die
  /// Abgleichsreihenfolge ohnehin nach dem Upload; ein lokal voraus liegender
  /// Stand bleibt bei unveränderter Revision stehen.
  final GebuendelteLaeufe _heldUploads = GebuendelteLaeufe();

  /// Online-Stände, die während eines Zustands-Uploads eintrafen, je Held
  /// der neueste. Sie werden erst nach dem Upload bewertet: Solange er läuft,
  /// ist der lokale Stand der Übertragung voraus, und das Echo des eigenen
  /// Uploads sähe wie eine fremde Änderung aus.
  final Map<String, RemoteHeroStateRecord> _zurueckgestellteZustaende =
      <String, RemoteHeroStateRecord>{};

  /// Zuletzt selbst hochgeladene Zustandsrevisionen je Held (älteste zuerst).
  /// Trifft das Echo einer älteren davon nach einem neueren Upload ein, ist es
  /// überholt und wird ignoriert; sonst spränge die Anzeige kurz zurück.
  final Map<String, List<String>> _eigeneZustandsRevisionen =
      <String, List<String>>{};

  /// Fertig, sobald das Journal gelesen und die Sperren gesetzt sind.
  late final Future<void> _journalBereit;

  /// Gelesene Konfliktvorgänge je Journalschlüssel.
  final Map<String, SyncKonfliktVorgang> _vorgaenge =
      <String, SyncKonfliktVorgang>{};

  /// Für normalen Sync reservierte IDs (Original und Kopie offener Vorgänge
  /// sowie die IDs lesbarer unbekannter Einträge).
  final Set<String> _gesperrteIds = <String>{};

  /// Einträge, die diese App nicht ausführen darf; ohne bestimmbare IDs
  /// bleibt jeder schreibende Sync gesperrt.
  final Map<String, SyncKonfliktUnbekannt> _unbekannteVorgaenge =
      <String, SyncKonfliktUnbekannt>{};

  /// Laufende Entscheidungen je Held (Doppelklick teilt sie).
  final Map<String, Future<bool>> _laufendeEntscheidungen =
      <String, Future<bool>>{};

  /// Lokale Schreibzugriffe je Held nacheinander (Nutzer, Listener, Vorgang).
  final ReihenfolgeJeHeld _lokaleReihenfolge = ReihenfolgeJeHeld('Sync lokal');

  /// Bewertungen je Dokument nacheinander (Listener, Abgleich, Upload).
  ///
  /// Jede Bewertung liest Metadaten, lokalen und Online-Stand und schreibt
  /// danach. Liefen zwei zum selben Dokument gleichzeitig, stützten sich beide
  /// auf denselben Ausgangsstand: Die zweite scheiterte an der Revision der
  /// ersten und meldete einen Konflikt mit sich selbst.
  final ReihenfolgeJeHeld _abgleichReihenfolge = ReihenfolgeJeHeld(
    'Sync Abgleich',
  );

  /// Online-Revisionen, die dieses Gerät bereits hinter sich gelassen hat,
  /// je Metadatenschlüssel (älteste zuerst). Ein Datensatz mit einer solchen
  /// Revision stammt aus einem veralteten Schnappschuss und wird ignoriert;
  /// sonst setzte er den lokalen Stand kurz zurück.
  final Map<String, List<String>> _ueberholteRevisionen =
      <String, List<String>>{};

  SyncStatusSnapshot _status = const SyncStatusSnapshot();

  Future<T> _imAbgleich<T>(String schluessel, Future<T> Function() vorgang) {
    return _abgleichReihenfolge.reiheEin<T>(
      speicher: this,
      heroId: schluessel,
      vorgang: vorgang,
    );
  }

  String _heldAbgleich(String heroId) => 'held:$heroId';

  String _zustandAbgleich(String heroId) => 'zustand:$heroId';

  void _merkeUeberholt(SyncObjectKey key, String revision) {
    final revisionen = _ueberholteRevisionen.putIfAbsent(
      key.storageKey,
      () => <String>[],
    );
    if (revisionen.contains(revision)) {
      return;
    }
    revisionen.add(revision);
    if (revisionen.length > 32) {
      revisionen.removeAt(0);
    }
  }

  bool _istUeberholt(SyncObjectKey key, String revision) {
    return _ueberholteRevisionen[key.storageKey]?.contains(revision) ?? false;
  }

  RemoteHeroStateSyncGateway? get _stateRemote {
    if (remote is RemoteHeroStateSyncGateway) {
      return remote as RemoteHeroStateSyncGateway;
    }
    return null;
  }

  /// Aktueller Sync-Status fuer nicht-reaktive Aufrufer.
  @override
  SyncStatusSnapshot get currentStatus =>
      _status.copyWith(accountId: accountId, email: accountEmail);

  /// Reaktiver Status-Stream mit initialem Snapshot.
  @override
  Stream<SyncStatusSnapshot> watchStatus() async* {
    yield currentStatus;
    yield* _statusController.stream;
  }

  /// Fuehrt einen vollstaendigen Pull-/Push-Abgleich aus.
  @override
  Future<void> syncNow() async {
    // Ein nach einem Fehler beendeter Listener läuft mit jedem Abgleich an.
    if (wiederholung != null) _starteBeobachtung();
    _emitStatus(_status.copyWith(isSyncing: true, lastFailure: null));
    try {
      // Zuerst zu Ende führen, was eine Konfliktentscheidung offen ließ.
      await _nimmKonfliktVorgaengeAuf();
      final heroApplyFailures = await _syncHeroes();
      final stateApplyFailures = await _syncHeroStates();
      if (heroApplyFailures == 0 &&
          stateApplyFailures == 0 &&
          _ausstehendeVorgaenge == 0) {
        _emitStatus(
          _status.copyWith(
            isSyncing: false,
            lastSuccessfulSync: DateTime.now().toUtc(),
            lastFailure: null,
          ),
        );
        _wiederholungAbgeschlossen();
      } else {
        // Teilerfolg: lastFailure wurde bereits von den Apply-Methoden
        // gesetzt und bleibt sichtbar.
        _emitStatus(_status.copyWith(isSyncing: false));
      }
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'syncing_hero_repository',
          context: ErrorDescription('Manueller Konto-Sync fehlgeschlagen'),
        ),
      );
      _emitStatus(
        _status.copyWith(
          isSyncing: false,
          lastFailure: SyncFailure.fromError(
            error,
            occurredAt: DateTime.now().toUtc(),
          ),
        ),
      );
    }
  }

  /// Loest einen offenen Konflikt gemaess [resolution] auf.
  @override
  Future<void> resolveConflict(
    String conflictId,
    SyncResolutionChoice resolution,
  ) async {
    final offlineConflict = _offlineHeroConflicts[conflictId];
    if (offlineConflict != null) {
      await _resolveOfflineHeroConflict(offlineConflict, resolution);
      _offlineHeroConflicts.remove(conflictId);
      _conflictDiffCache.remove(conflictId);
      _removeConflictFromStatus(conflictId);
      return;
    }

    await _loeseKonflikt(
      conflictId,
      held: (details) => _entscheideHeld(details, switch (resolution) {
        SyncResolutionChoice.keepLocal => SyncKonfliktAktion.nurLokal,
        SyncResolutionChoice.keepRemote => SyncKonfliktAktion.nurOnline,
        SyncResolutionChoice.keepBoth => SyncKonfliktAktion.beideBehalten,
      }, const <String, SyncSeite>{}),
      geloescht: (details) => _resolveDeletedHeroConflict(details, resolution),
      zustand: (details) => _resolveStateConflict(details, resolution),
    );
  }

  /// Fuehrt beide Staende eines Konflikts zusammen (ARCH-06).
  @override
  Future<void> resolveConflictAutomatisch(
    String conflictId,
    Map<String, SyncSeite> entscheidungen,
  ) {
    return _loeseKonflikt(
      conflictId,
      held: (details) => _entscheideHeld(
        details,
        SyncKonfliktAktion.automatisch,
        entscheidungen,
      ),
      geloescht: (_) => throw StateError(
        'Ein gelöschter Held lässt sich nicht zusammenführen.',
      ),
      zustand: (details) => _loeseZustandAutomatisch(details, entscheidungen),
    );
  }

  /// Vorschau der automatischen Zusammenfuehrung eines Konflikts.
  @override
  Future<SyncKonfliktVorschau?> konfliktVorschau(String conflictId) async {
    final plan = await _planeZusammenfuehrung(
      conflictId,
      const <String, SyncSeite>{},
    );
    if (plan == null) {
      return null;
    }
    return SyncKonfliktVorschau(
      felder: plan.felder,
      vonLokal: plan.vonLokal,
      vonOnline: plan.vonOnline,
    );
  }

  // Loest einen Helden-, Loesch- oder Zustandskonflikt ueber den passenden
  // Weg. Hat sich der Online-Stand waehrend der Entscheidung erneut
  // geaendert, wird der Konflikt mit dem frischen Stand neu gestellt.
  Future<void> _loeseKonflikt(
    String conflictId, {
    required Future<bool> Function(_HeroConflictDetails details) held,
    required Future<void> Function(_DeletedHeroConflictDetails details)
    geloescht,
    required Future<void> Function(_StateConflictDetails details) zustand,
  }) async {
    final heroConflict = _heroConflicts[conflictId];
    if (heroConflict != null) {
      try {
        // `false`: Die Entscheidung wurde nicht ausgeführt (Konflikt mit
        // frischem Stand neu gestellt oder Vorgang angehalten); der Eintrag
        // in der Konfliktliste gehört dann schon dem neuen Konflikt.
        if (await held(heroConflict)) {
          _heroConflicts.remove(conflictId);
          _boundStateConflicts.remove(heroConflict.localHero.id);
          _conflictDiffCache.remove(conflictId);
          _removeConflictFromStatus(conflictId);
        }
      } on SyncPreconditionException {
        // Remote hat sich waehrend des offenen Dialogs erneut geaendert:
        // Konflikt mit frischem Remote-Stand neu oeffnen. Der gebundene
        // Zustand faellt mit weg, damit er nicht mit veralteter Revision
        // weiterlebt -- er wird beim erneuten Abgleich frisch erkannt.
        _heroConflicts.remove(conflictId);
        _conflictDiffCache.remove(conflictId);
        _boundStateConflicts.remove(heroConflict.localHero.id);
        _removeConflictFromStatus(conflictId);
        final fresh = await remote.loadHero(heroConflict.localHero.id);
        if (fresh != null) {
          await _openHeroConflict(
            localHero: heroConflict.localHero,
            remoteRecord: fresh,
            localTimestamp: heroConflict.localHero.lastModified,
          );
        }
      }
      return;
    }

    final deletedConflict = _deletedHeroConflicts[conflictId];
    if (deletedConflict != null) {
      try {
        await geloescht(deletedConflict);
        _deletedHeroConflicts.remove(conflictId);
        _conflictDiffCache.remove(conflictId);
        _removeConflictFromStatus(conflictId);
      } on SyncPreconditionException {
        // Remote hat sich waehrend des offenen Dialogs erneut geaendert.
        _deletedHeroConflicts.remove(conflictId);
        _conflictDiffCache.remove(conflictId);
        _boundStateConflicts.remove(deletedConflict.heroId);
        _removeConflictFromStatus(conflictId);
        final fresh = await remote.loadHero(deletedConflict.heroId);
        if (fresh != null && !fresh.isDeleted) {
          _openDeletedHeroConflict(
            heroId: deletedConflict.heroId,
            remoteRecord: fresh,
          );
        }
      }
      return;
    }

    final stateConflict = _stateConflicts[conflictId];
    if (stateConflict != null) {
      try {
        await zustand(stateConflict);
        _stateConflicts.remove(conflictId);
        _conflictDiffCache.remove(conflictId);
        _removeConflictFromStatus(conflictId);
      } on SyncPreconditionException {
        _stateConflicts.remove(conflictId);
        _conflictDiffCache.remove(conflictId);
        _removeConflictFromStatus(conflictId);
        final stateGateway = _stateRemote;
        final fresh = await stateGateway?.loadHeroState(
          stateConflict.remoteRecord.heroId,
        );
        if (fresh != null) {
          final heroId = stateConflict.remoteRecord.heroId;
          await _openStateConflict(
            heroId: heroId,
            localState:
                await local.loadHeroState(heroId) ?? stateConflict.localState,
            remoteRecord: fresh,
          );
        }
      }
    }
  }

  /// Berechnet das Feld-Diff eines offenen Konflikts bei Bedarf.
  ///
  /// Das Ergebnis wird pro Konflikt-ID gecacht und beim Aufloesen des
  /// Konflikts wieder verworfen.
  @override
  SyncObjectDiff? conflictDiff(String conflictId) {
    final cached = _conflictDiffCache[conflictId];
    if (cached != null) {
      return cached;
    }
    final diff = _computeConflictDiff(conflictId);
    if (diff != null) {
      _conflictDiffCache[conflictId] = diff;
    }
    return diff;
  }

  SyncObjectDiff? _computeConflictDiff(String conflictId) {
    final offlineConflict = _offlineHeroConflicts[conflictId];
    if (offlineConflict != null) {
      return computeSyncObjectDiff(
        offlineConflict.offlineHero.toJson(),
        offlineConflict.accountHero?.toJson(),
      );
    }
    final heroConflict = _heroConflicts[conflictId];
    if (heroConflict != null) {
      final remoteRecord = heroConflict.remoteRecord;
      return computeSyncObjectDiff(
        heroConflict.localHero.toJson(),
        remoteRecord.isDeleted ? null : remoteRecord.hero?.toJson(),
      );
    }
    final stateConflict = _stateConflicts[conflictId];
    if (stateConflict != null) {
      final remoteRecord = stateConflict.remoteRecord;
      return computeSyncObjectDiff(
        stateConflict.localState.toJson(),
        remoteRecord.isDeleted ? null : remoteRecord.state?.toJson(),
      );
    }
    return null;
  }

  /// Erzeugt Konflikte fuer Offline-Helden beim Wechsel in ein Konto-Profil.
  ///
  /// Der Aufrufer uebergibt bei jedem Start alle Helden des Offline-Profils.
  /// Gefragt wird nur zu Helden, die im Konto inhaltlich abweichen und zu denen
  /// noch kein Beschluss vorliegt. Dadurch entscheidet der Nutzer einmal
  /// bewusst, ob ein Offline-Held ins Konto uebernommen, ignoriert oder als
  /// Kopie erhalten wird.
  Future<void> queueOfflineProfileConflicts({
    required List<HeroSheet> offlineHeroes,
  }) async {
    _offlineHeroesForReview = List<HeroSheet>.unmodifiable(offlineHeroes);
    if (offlineHeroes.isEmpty) {
      return;
    }
    final reviews = <String, OfflineHeroReview>{
      for (final review in await offlineReviewStore.loadAll())
        review.heroId: review,
    };
    for (final offlineHero in offlineHeroes) {
      final review = reviews[offlineHero.id];
      if (review != null &&
          review.offlineHash == heroContentHash(offlineHero)) {
        // Der Nutzer hat zu genau diesem Stand bereits entschieden. Erst eine
        // Aenderung im Offline-Profil rechtfertigt eine erneute Frage.
        continue;
      }
      await _openOfflineHeroConflict(offlineHero);
    }
  }

  /// Bereits getroffene Entscheidungen zu Offline-Helden.
  @override
  Future<List<OfflineHeroReview>> listOfflineHeroReviews() {
    return offlineReviewStore.loadAll();
  }

  /// Verwirft den Beschluss zu [heroId] und stellt den Konflikt erneut.
  ///
  /// Der Konflikt kann nur wiederhergestellt werden, solange die Offline-Daten
  /// dieses Starts vorliegen; danach genuegt ein Neustart.
  @override
  Future<void> reopenOfflineHeroReview(String heroId) async {
    await offlineReviewStore.delete(heroId);
    for (final offlineHero in _offlineHeroesForReview) {
      if (offlineHero.id == heroId) {
        await _openOfflineHeroConflict(offlineHero);
        return;
      }
    }
  }

  /// Verwirft alle Beschluesse und stellt die offenen Fragen erneut.
  @override
  Future<void> clearOfflineHeroReviews() async {
    await offlineReviewStore.clear();
    for (final offlineHero in _offlineHeroesForReview) {
      await _openOfflineHeroConflict(offlineHero);
    }
  }

  String _offlineConflictId(String heroId) => 'offlineHero-$heroId';

  String _heroConflictId(String heroId) => 'hero-$heroId';

  String _deletedHeroConflictId(String heroId) => 'deletedHero-$heroId';

  String _stateConflictId(String heroId) => 'heroState-$heroId';

  /// True, solange zu [heroId] eine Helden-Entscheidung offen ist.
  bool _hasOpenHeroConflict(String heroId) {
    return _heroConflicts.containsKey(_heroConflictId(heroId)) ||
        _deletedHeroConflicts.containsKey(_deletedHeroConflictId(heroId));
  }

  /// Zieht einen bereits sichtbaren Zustands-Konflikt in den Helden-Konflikt.
  ///
  /// Die beiden Konflikte entstehen in getrennten Durchlaeufen; welcher zuerst
  /// erkannt wird, haengt an der Reihenfolge von [_syncHeroes] und
  /// [_syncHeroStates]. Kommt der Zustand zuerst, wird sein Listeneintrag hier
  /// wieder eingesammelt.
  void _absorbStateConflict(String heroId) {
    final stateConflictId = _stateConflictId(heroId);
    final details = _stateConflicts.remove(stateConflictId);
    if (details == null) {
      return;
    }
    _conflictDiffCache.remove(stateConflictId);
    _removeConflictFromStatus(stateConflictId);
    _boundStateConflicts[heroId] = _BoundStateConflict(
      localState: details.localState,
      remoteRecord: details.remoteRecord,
    );
  }

  /// Stellt die Frage zu einem Offline-Helden, sofern sie sich noch stellt.
  Future<void> _openOfflineHeroConflict(HeroSheet offlineHero) async {
    final conflictId = _offlineConflictId(offlineHero.id);
    if (_offlineHeroConflicts.containsKey(conflictId)) {
      return;
    }
    final accountHero = await local.loadHeroById(offlineHero.id);
    if (accountHero != null &&
        isSyncContentIdentical(offlineHero.toJson(), accountHero.toJson())) {
      // Inhaltlich identisch: keine Nutzerentscheidung noetig, das Konto
      // enthaelt bereits denselben Stand.
      return;
    }
    final conflict = SyncConflict(
      id: conflictId,
      objectType: SyncObjectType.hero,
      objectId: offlineHero.id,
      title: 'Offline-Held: ${offlineHero.name}',
      localSummary: offlineHero.name,
      // Die Zusammenfassung steht in der Namenszeile der Vergleichstabelle.
      remoteSummary: accountHero?.name ?? '—',
      detectedAt: DateTime.now().toUtc(),
      supportsKeepBoth: true,
      localApTotal: offlineHero.apTotal,
      localApAvailable: offlineHero.apAvailable,
      localUpdatedAt: offlineHero.lastModified,
      remoteApTotal: accountHero?.apTotal,
      remoteApAvailable: accountHero?.apAvailable,
      remoteUpdatedAt: accountHero?.lastModified,
    );
    _offlineHeroConflicts[conflictId] = _OfflineHeroConflictDetails(
      conflict: conflict,
      offlineHero: offlineHero,
      accountHero: accountHero,
    );
    _addConflictToStatus(conflict);
  }

  Future<int> _syncHeroes() async {
    // Erst laufende Uploads abwarten: sonst sähe der Abgleich ihre Echos.
    await _heldUploads.warteAufAlle();
    final records = await remote.loadAllHeroes();
    final applyFailures = await _applyRemoteHeroRecords(records);

    final remoteIds = records.map((record) => record.id).toSet();
    final localHeroes = await local.listHeroes();
    // Jeder Held für sich: Scheitert einer (etwa an einem unlesbaren
    // Online-Dokument), gleichen die übrigen trotzdem ab. Fehler der Leitung
    // betreffen dagegen alle und brechen den Abgleich wie bisher ab.
    final gescheitert = <String>[];
    for (final hero in localHeroes) {
      if (_istGesperrt(hero.id)) {
        continue;
      }
      try {
        if (remoteIds.contains(hero.id)) {
          final record = records.firstWhere((entry) => entry.id == hero.id);
          final metadata = await metadataStore.load(_heroKey(hero.id));
          if (record.revision == metadata?.remoteRevision) {
            final localHash = heroContentHash(hero);
            if (localHash != metadata?.localHash) {
              await _pushHeroIfSafe(hero.id);
            } else {
              await _ergaenzeBasis(_heroKey(hero.id), metadata!, hero.toJson());
            }
          }
          continue;
        }
        await _pushHeroIfSafe(hero.id);
      } on SyncException {
        rethrow;
      } on Object catch (error, stackTrace) {
        _meldeEinzelfehler('Held', hero.id, error, stackTrace);
        gescheitert.add(hero.id);
      }
    }
    _reportApplyFailures('Helden', gescheitert);
    await _entferneAlteTombstones(<(String, String, DateTime?, bool)>[
      for (final r in records) (r.id, r.revision, r.updatedAt, r.isDeleted),
    ], zustand: false);
    return applyFailures + gescheitert.length;
  }

  /// Entfernt online Tombstones, die älter als [kTombstoneAufbewahrung] sind
  /// (SYNC-11), samt ihren lokalen Sync-Metadaten.
  ///
  /// Nur, wenn hier kein Held mit der ID liegt und keine Entscheidung offen
  /// ist; das Gateway löscht nur den unveränderten Tombstone. Ein Gerät, das
  /// länger offline war und den Helden noch hat, lädt ihn danach wieder hoch.
  /// Ein Fehlschlag stört den Abgleich nicht: Der nächste versucht es erneut.
  Future<void> _entferneAlteTombstones(
    List<(String, String, DateTime?, bool)> eintraege, {
    required bool zustand,
  }) async {
    final bereinigung = remote;
    if (bereinigung is! RemoteTombstoneBereinigung) return;
    final grenze = _uhr().toUtc().subtract(kTombstoneAufbewahrung);
    for (final (id, revision, geaendert, geloescht) in eintraege) {
      if (!geloescht || geaendert == null || !geaendert.isBefore(grenze)) {
        continue;
      }
      if (_istGesperrt(id) || _hasOpenHeroConflict(id)) continue;
      try {
        if (await local.loadHeroById(id) != null) continue;
        final tombstones = bereinigung as RemoteTombstoneBereinigung;
        if (zustand) {
          await tombstones.entferneZustandsTombstone(id, revision: revision);
        } else {
          await tombstones.entferneHeldenTombstone(id, revision: revision);
        }
        final key = zustand ? _stateKey(id) : _heroKey(id);
        await metadataStore.delete(key);
        await basisStore.vergiss(key);
      } on Object catch (error, stackTrace) {
        _meldeEinzelfehler(
          zustand ? 'Zustands-Tombstone' : 'Helden-Tombstone',
          id,
          error,
          stackTrace,
        );
      }
    }
  }

  Future<int> _syncHeroStates() async {
    final stateGateway = _stateRemote;
    if (stateGateway == null) {
      return 0;
    }
    // Erst laufende Uploads abwarten: sonst sähe der Abgleich ihre Echos.
    await _zustandsUploads.warteAufAlle();
    final records = await stateGateway.loadAllHeroStates();
    final applyFailures = await _applyRemoteStateRecords(records);

    final recordsById = <String, RemoteHeroStateRecord>{
      for (final record in records) record.heroId: record,
    };
    final gescheitert = <String>[];
    for (final hero in await local.listHeroes()) {
      if (_istGesperrt(hero.id)) {
        continue;
      }
      try {
        final state = await local.loadHeroState(hero.id);
        if (state == null) {
          continue;
        }
        final record = recordsById[hero.id];
        if (record != null &&
            !await _hasPendingLocalStateChange(hero.id, state, record)) {
          await _ergaenzeZustandsbasis(hero.id, state, record);
          continue;
        }
        // Über dieselbe Bündelung wie beim Speichern, damit ein Klick während
        // des Abgleichs keinen zweiten, parallelen Upload startet.
        await _zustandsUploads.stosseAn(
          hero.id,
          () => _ladeZustandHoch(hero.id),
        );
      } on SyncException {
        rethrow;
      } on Object catch (error, stackTrace) {
        _meldeEinzelfehler('Zustand', hero.id, error, stackTrace);
        gescheitert.add(hero.id);
      }
    }
    _reportApplyFailures('Zustands', gescheitert);
    await _entferneAlteTombstones(<(String, String, DateTime?, bool)>[
      for (final r in records) (r.heroId, r.revision, r.updatedAt, r.isDeleted),
    ], zustand: true);
    return applyFailures + gescheitert.length;
  }

  /// Ob ein lokal geaenderter Zustand auf unveraenderter Online-Basis wartet.
  ///
  /// Gegenstueck zur Heldenpruefung in [_syncHeroes]: Ein Zustand, dessen
  /// Upload beim Speichern scheiterte (offline), weicht vom zuletzt
  /// abgeglichenen Hash ab, waehrend die Online-Revision noch der Basis
  /// entspricht. Ohne diese Pruefung erreichte er die Cloud erst mit der
  /// naechsten Zustandsaenderung (Befund ARCH-07-B8). Solange zum Helden eine
  /// Entscheidung offen ist, wartet der Zustand darauf: Er folgt dem Helden.
  Future<bool> _hasPendingLocalStateChange(
    String heroId,
    HeroState state,
    RemoteHeroStateRecord record,
  ) async {
    if (record.isDeleted || _hasOpenHeroConflict(heroId)) {
      return false;
    }
    final metadata = await metadataStore.load(_stateKey(heroId));
    if (metadata == null || record.revision != metadata.remoteRevision) {
      return false;
    }
    return heroStateContentHash(state) != metadata.localHash;
  }

  /// Übernimmt Remote-Helden einzeln und isoliert Fehler pro Datensatz.
  ///
  /// Gibt die Anzahl fehlgeschlagener Datensätze zurück; ein kaputter
  /// Datensatz bricht den Batch nicht mehr ab.
  Future<int> _applyRemoteHeroRecords(List<RemoteHeroRecord> records) async {
    await _journalBereit;
    final failedIds = <String>[];
    for (final record in records) {
      try {
        await _applyRemoteHeroRecord(record);
      } on Object catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'syncing_hero_repository',
            context: ErrorDescription(
              'Remote-Held ${record.id} konnte nicht übernommen werden',
            ),
          ),
        );
        failedIds.add(record.id);
      }
    }
    _reportApplyFailures('Helden', failedIds);
    return failedIds.length;
  }

  Future<void> _applyRemoteHeroRecord(RemoteHeroRecord record) {
    return _imAbgleich(
      _heldAbgleich(record.id),
      () => _bewerteRemoteHeld(record),
    );
  }

  Future<void> _bewerteRemoteHeld(RemoteHeroRecord record) async {
    if (_istGesperrt(record.id)) {
      // Eine Konfliktentscheidung legt den Helden gerade ab (ARCH-06).
      return;
    }
    final key = _heroKey(record.id);
    final metadata = await metadataStore.load(key);
    if (metadata?.remoteRevision != record.revision &&
        _istUeberholt(key, record.revision)) {
      // Veralteter Schnappschuss: Dieses Gerät ist schon weiter.
      return;
    }
    final localHero = await local.loadHeroById(record.id);

    if (record.isDeleted) {
      await _applyRemoteHeroDelete(record, metadata, localHero);
      return;
    }

    final remoteHero = record.hero;
    if (remoteHero == null) {
      return;
    }
    final remoteHash = _remoteHeroHash(record);
    if (localHero == null) {
      if (_isPendingLocalDelete(metadata)) {
        await _completePendingHeroDelete(record, metadata!);
        return;
      }
      await local.saveHero(remoteHero);
      await _storeHeroMetadata(remoteHero, record);
      return;
    }

    final localHash = heroContentHash(localHero);
    // Inhaltlich identisch ist auch ein lokaler Stand, der genau der
    // hiesigen Darstellung des Online-Stands gleicht, selbst wenn der Hash
    // des Schreibers abweicht (neuere Version, oder eine Basis aus der Zeit
    // vor Befund ARCH-07-B10). Er ist keine lokale Aenderung; die Basis wird
    // nachgefuehrt, statt ihn hochzuladen.
    if (localHash == remoteHash || localHash == heroContentHash(remoteHero)) {
      // Inhaltlich identisch: der Online-Stand ist massgeblich.
      await _adoptRemoteHero(remoteHero, record, localHero: localHero);
      return;
    }

    if (metadata != null && metadata.remoteRevision == record.revision) {
      return;
    }

    if (metadata != null && localHash == metadata.localHash) {
      await local.saveHero(remoteHero);
      await _storeHeroMetadata(remoteHero, record);
      return;
    }

    await _openHeroConflict(
      localHero: localHero,
      remoteRecord: record,
      localTimestamp: localHero.lastModified ?? metadata?.updatedAt,
    );
  }

  /// True, wenn die Metadaten eine lokal ausgefuehrte, remote aber noch
  /// nicht bestaetigte Loeschung markieren (siehe [deleteHero]).
  bool _isPendingLocalDelete(SyncMetadata? metadata) {
    return metadata != null &&
        !metadata.isDeleted &&
        metadata.localHash.isEmpty;
  }

  /// Holt eine lokal bereits ausgefuehrte Loeschung remote nach.
  ///
  /// Bei unveraenderter Remote-Revision wird der Tombstone geschrieben; hat
  /// sich Remote seit der lokalen Loeschung geaendert, entscheidet der Nutzer
  /// ueber den Loesch-Konflikt statt den Helden still wiederzubeleben.
  Future<void> _completePendingHeroDelete(
    RemoteHeroRecord record,
    SyncMetadata metadata,
  ) async {
    if (_istGesperrt(record.id)) {
      return;
    }
    if (record.revision != metadata.remoteRevision) {
      _openDeletedHeroConflict(heroId: record.id, remoteRecord: record);
      return;
    }
    final RemoteHeroRecord deleted;
    try {
      deleted = await remote.deleteHero(
        record.id,
        previousRevision: record.revision,
      );
    } on SyncPreconditionException {
      final fresh = await remote.loadHero(record.id);
      if (fresh != null && !fresh.isDeleted) {
        _openDeletedHeroConflict(heroId: record.id, remoteRecord: fresh);
      }
      return;
    }
    await _saveMetadata(
      key: _heroKey(record.id),
      localHash: '',
      remoteHash: '',
      remoteRevision: deleted.revision,
      isDeleted: true,
    );
    await _tombstoneStateBestEffort(record.id);
  }

  Future<void> _applyRemoteHeroDelete(
    RemoteHeroRecord record,
    SyncMetadata? metadata,
    HeroSheet? localHero,
  ) async {
    if (localHero == null) {
      await _saveMetadata(
        key: _heroKey(record.id),
        localHash: '',
        remoteHash: '',
        remoteRevision: record.revision,
        isDeleted: true,
      );
      return;
    }

    final localHash = heroContentHash(localHero);
    if (metadata != null && localHash == metadata.localHash) {
      await local.deleteHero(record.id);
      await _saveMetadata(
        key: _heroKey(record.id),
        localHash: '',
        remoteHash: '',
        remoteRevision: record.revision,
        isDeleted: true,
      );
      return;
    }

    await _openHeroConflict(
      localHero: localHero,
      remoteRecord: record,
      localTimestamp: metadata?.updatedAt,
    );
  }

  /// Überträgt den **frisch geladenen** lokalen Helden, wenn das gefahrlos
  /// geht. Nie eine beim Aufruf erfasste Fassung: Bis die Bewertung an der
  /// Reihe ist, kann ein Abgleich den lokalen Stand weitergeführt haben.
  Future<void> _pushHeroIfSafe(String heroId) {
    return _imAbgleich(_heldAbgleich(heroId), () => _uebertrageHeld(heroId));
  }

  Future<void> _uebertrageHeld(String heroId) async {
    await _journalBereit;
    if (_istGesperrt(heroId)) {
      // Lokal gespeichert, aber nicht übertragen: Die Entscheidung zum Helden
      // läuft noch, danach holt der nächste Abgleich es nach.
      return;
    }
    final hero = await local.loadHeroById(heroId);
    if (hero == null) {
      return;
    }
    final key = _heroKey(hero.id);
    final metadata = await metadataStore.load(key);
    final remoteRecord = await remote.loadHero(hero.id);
    final localHash = heroContentHash(hero);

    if (remoteRecord != null &&
        !remoteRecord.isDeleted &&
        _remoteHeroHash(remoteRecord) != localHash) {
      if (metadata == null ||
          remoteRecord.revision != metadata.remoteRevision) {
        await _openHeroConflict(
          localHero: hero,
          remoteRecord: remoteRecord,
          localTimestamp: hero.lastModified ?? metadata?.updatedAt,
        );
        return;
      }
    }

    if (remoteRecord != null &&
        remoteRecord.isDeleted &&
        remoteRecord.revision != metadata?.remoteRevision) {
      await _openHeroConflict(
        localHero: hero,
        remoteRecord: remoteRecord,
        localTimestamp: hero.lastModified ?? metadata?.updatedAt,
      );
      return;
    }

    final RemoteHeroRecord saved;
    try {
      saved = await remote.saveHero(
        hero,
        previousRevision: metadata?.remoteRevision,
      );
    } on SyncPreconditionException {
      // Paralleler Schreiber zwischen Read und Write: frischen Remote-Stand
      // laden und den regulaeren Konfliktdialog oeffnen.
      final fresh = await remote.loadHero(hero.id);
      if (fresh != null) {
        await _openHeroConflict(
          localHero: hero,
          remoteRecord: fresh,
          localTimestamp: hero.lastModified ?? metadata?.updatedAt,
        );
      } else {
        // Abgeglichen laut Metadaten, online aber spurlos verschwunden (kein
        // Tombstone): nie still übergehen, sonst bliebe der Held für immer
        // unübertragen, ohne dass es jemand merkt.
        _melde(
          SyncFailure(
            kind: SyncErrorKind.conflict,
            message:
                'Der Online-Stand von „${hero.name}“ fehlt. Der Held bleibt '
                'lokal erhalten, wird aber nicht übertragen.',
            occurredAt: DateTime.now().toUtc(),
          ),
        );
      }
      return;
    }
    final remoteHash = _remoteHeroHash(saved);
    await _saveMetadata(
      key: key,
      localHash: localHash,
      remoteHash: remoteHash,
      remoteRevision: saved.revision,
      basis: hero.toJson(),
    );
  }

  /// Übernimmt Remote-Zustände einzeln, analog zu [_applyRemoteHeroRecords].
  Future<int> _applyRemoteStateRecords(
    List<RemoteHeroStateRecord> records,
  ) async {
    await _journalBereit;
    final failedIds = <String>[];
    for (final record in records) {
      try {
        await _applyRemoteStateRecord(record);
      } on Object catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'syncing_hero_repository',
            context: ErrorDescription(
              'Remote-Zustand ${record.heroId} konnte nicht übernommen werden',
            ),
          ),
        );
        failedIds.add(record.heroId);
      }
    }
    _reportApplyFailures('Zustands', failedIds);
    return failedIds.length;
  }

  void _meldeEinzelfehler(
    String art,
    String heroId,
    Object error,
    StackTrace stackTrace,
  ) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'syncing_hero_repository',
        context: ErrorDescription(
          '$art $heroId konnte nicht abgeglichen werden',
        ),
      ),
    );
  }

  void _reportApplyFailures(String label, List<String> failedIds) {
    if (failedIds.isEmpty) {
      return;
    }
    final shown = failedIds.take(3).join(', ');
    final suffix = failedIds.length > 3 ? ', …' : '';
    _emitStatus(
      _status.copyWith(
        lastFailure: SyncFailure(
          kind: SyncErrorKind.decode,
          message:
              '${failedIds.length} $label-Datensätze konnten nicht '
              'übernommen werden ($shown$suffix).',
          occurredAt: DateTime.now().toUtc(),
        ),
      ),
    );
  }

  Future<void> _applyRemoteStateRecord(RemoteHeroStateRecord record) {
    return _imAbgleich(
      _zustandAbgleich(record.heroId),
      () => _bewerteRemoteZustand(record),
    );
  }

  Future<void> _bewerteRemoteZustand(RemoteHeroStateRecord record) async {
    if (_istGesperrt(record.heroId)) {
      return;
    }
    if (_zustandsUploads.laeuft(record.heroId)) {
      _zurueckgestellteZustaende[record.heroId] = record;
      return;
    }
    final key = _stateKey(record.heroId);
    final metadata = await metadataStore.load(key);
    if (metadata?.remoteRevision != record.revision &&
        _istUeberholt(key, record.revision)) {
      return;
    }
    final localState = await local.loadHeroState(record.heroId);

    // Echo eines eigenen, inzwischen überholten Uploads: nichts zu übernehmen.
    if (metadata != null &&
        record.revision != metadata.remoteRevision &&
        (_eigeneZustandsRevisionen[record.heroId]?.contains(record.revision) ??
            false)) {
      return;
    }

    if (record.isDeleted) {
      if (localState == null || metadata?.localHash == '') {
        await _saveMetadata(
          key: key,
          localHash: '',
          remoteHash: '',
          remoteRevision: record.revision,
          isDeleted: true,
        );
      } else {
        await _openStateConflict(
          heroId: record.heroId,
          localState: localState,
          remoteRecord: record,
        );
      }
      return;
    }

    final remoteState = record.state;
    if (remoteState == null) {
      return;
    }
    final remoteHash = _remoteStateHash(record);
    if (localState == null) {
      await local.saveHeroState(record.heroId, remoteState);
      await _storeStateMetadata(record.heroId, remoteState, record);
      return;
    }
    final localHash = heroStateContentHash(localState);
    // Wie bei den Helden: gleich der hiesigen Darstellung heisst identisch.
    if (localHash == remoteHash ||
        localHash == heroStateContentHash(remoteState)) {
      // Inhaltlich identisch: der Online-Stand ist massgeblich.
      await _adoptRemoteState(
        record.heroId,
        remoteState,
        record,
        localState: localState,
      );
      return;
    }
    if (metadata != null && localHash == metadata.localHash) {
      await local.saveHeroState(record.heroId, remoteState);
      await _storeStateMetadata(record.heroId, remoteState, record);
      return;
    }
    if (metadata != null && metadata.remoteRevision == record.revision) {
      return;
    }
    await _openStateConflict(
      heroId: record.heroId,
      localState: localState,
      remoteRecord: record,
    );
  }

  /// Wie [_pushHeroIfSafe] für den frisch geladenen Laufzeitzustand.
  Future<void> _pushHeroStateIfSafe(String heroId) {
    return _imAbgleich(
      _zustandAbgleich(heroId),
      () => _uebertrageZustand(heroId),
    );
  }

  Future<void> _uebertrageZustand(String heroId) async {
    final stateGateway = _stateRemote;
    if (stateGateway == null) {
      return;
    }
    await _journalBereit;
    if (_istGesperrt(heroId)) {
      return;
    }
    final state = await local.loadHeroState(heroId);
    if (state == null) {
      return;
    }
    final key = _stateKey(heroId);
    final metadata = await metadataStore.load(key);
    final remoteRecord = await stateGateway.loadHeroState(heroId);
    final localHash = heroStateContentHash(state);

    if (remoteRecord != null &&
        !remoteRecord.isDeleted &&
        _remoteStateHash(remoteRecord) != localHash &&
        (metadata == null ||
            remoteRecord.revision != metadata.remoteRevision)) {
      await _openStateConflict(
        heroId: heroId,
        localState: state,
        remoteRecord: remoteRecord,
      );
      return;
    }

    final RemoteHeroStateRecord saved;
    try {
      saved = await stateGateway.saveHeroState(
        heroId,
        state,
        previousRevision: metadata?.remoteRevision,
      );
    } on SyncPreconditionException {
      final fresh = await stateGateway.loadHeroState(heroId);
      if (fresh != null) {
        await _openStateConflict(
          heroId: heroId,
          localState: state,
          remoteRecord: fresh,
        );
      }
      return;
    }
    await _saveMetadata(
      key: key,
      localHash: localHash,
      remoteHash: _remoteStateHash(saved),
      remoteRevision: saved.revision,
      basis: state.toJson(),
    );
    _merkeEigeneZustandsRevision(heroId, saved.revision);
  }

  // Merkt eine Revision, die dieses Gerät selbst hochgeladen hat. Das Echo
  // einer überholten eigenen Revision darf den lokalen Stand nie zurücksetzen.
  void _merkeEigeneZustandsRevision(String heroId, String revision) {
    final revisionen = _eigeneZustandsRevisionen.putIfAbsent(
      heroId,
      () => <String>[],
    );
    revisionen.add(revision);
    if (revisionen.length > 32) {
      revisionen.removeAt(0);
    }
  }

  Future<void> _openHeroConflict({
    required HeroSheet localHero,
    required RemoteHeroRecord remoteRecord,
    DateTime? localTimestamp,
    String? hinweis,
    bool ohneAutomatik = false,
  }) async {
    final conflictId = _heroConflictId(localHero.id);
    if (_heroConflicts.containsKey(conflictId)) {
      return;
    }
    final remoteHero = remoteRecord.hero;
    // Zu einem angehaltenen Vorgang (`ohneAutomatik`) gehört eine ausdrückliche
    // Nutzerentscheidung: weder Übernahme noch stille Zusammenführung.
    if (!ohneAutomatik &&
        !remoteRecord.isDeleted &&
        remoteHero != null &&
        isSyncContentIdentical(localHero.toJson(), remoteHero.toJson())) {
      // Beide Seiten sind inhaltlich gleich (z.B. nur umsortierte Listen):
      // Online-Version als massgeblich uebernehmen statt den Nutzer eine
      // Scheinentscheidung treffen zu lassen.
      await _adoptRemoteHero(remoteHero, remoteRecord, localHero: localHero);
      return;
    }
    // Hat keine Seite einen Wert der anderen verschieden geaendert, ist es
    // kein echter Konflikt: still zusammenfuehren (ARCH-06).
    if (!ohneAutomatik &&
        await _fuehreHeldStillZusammen(localHero, remoteRecord)) {
      return;
    }
    if (_heroConflicts.containsKey(conflictId)) {
      // Während der Prüfung hat ein anderer Weg den Konflikt gestellt.
      return;
    }
    _absorbStateConflict(localHero.id);
    final conflict = SyncConflict(
      id: conflictId,
      objectType: SyncObjectType.hero,
      objectId: localHero.id,
      title: 'Held: ${localHero.name}',
      localSummary: localHero.name,
      remoteSummary: remoteRecord.isDeleted
          ? 'Online geloescht'
          : (remoteHero?.name ?? 'Online-Version'),
      detectedAt: DateTime.now().toUtc(),
      supportsKeepBoth: !remoteRecord.isDeleted,
      includesHeroState: _stateRemote != null,
      localApTotal: localHero.apTotal,
      localApAvailable: localHero.apAvailable,
      localUpdatedAt: localHero.lastModified ?? localTimestamp,
      remoteApTotal: remoteHero?.apTotal,
      remoteApAvailable: remoteHero?.apAvailable,
      remoteUpdatedAt: remoteRecord.updatedAt,
      hinweis: hinweis,
    );
    _heroConflicts[conflictId] = _HeroConflictDetails(
      conflict: conflict,
      localHero: localHero,
      remoteRecord: remoteRecord,
    );
    _addConflictToStatus(conflict);
  }

  /// Oeffnet einen Konflikt "lokal geloescht vs. online geaendert".
  void _openDeletedHeroConflict({
    required String heroId,
    required RemoteHeroRecord remoteRecord,
  }) {
    final conflictId = _deletedHeroConflictId(heroId);
    if (_deletedHeroConflicts.containsKey(conflictId)) {
      return;
    }
    _absorbStateConflict(heroId);
    final remoteHero = remoteRecord.hero;
    final conflict = SyncConflict(
      id: conflictId,
      objectType: SyncObjectType.hero,
      objectId: heroId,
      title: 'Held: ${remoteHero?.name ?? heroId}',
      localSummary: 'Lokal gelöscht',
      remoteSummary: remoteHero?.name ?? 'Online-Version',
      detectedAt: DateTime.now().toUtc(),
      supportsKeepBoth: false,
      includesHeroState: _stateRemote != null,
      remoteApTotal: remoteHero?.apTotal,
      remoteApAvailable: remoteHero?.apAvailable,
      remoteUpdatedAt: remoteRecord.updatedAt,
    );
    _deletedHeroConflicts[conflictId] = _DeletedHeroConflictDetails(
      conflict: conflict,
      heroId: heroId,
      remoteRecord: remoteRecord,
    );
    _addConflictToStatus(conflict);
  }

  Future<void> _openStateConflict({
    required String heroId,
    required HeroState localState,
    required RemoteHeroStateRecord remoteRecord,
  }) async {
    final conflictId = _stateConflictId(heroId);
    if (_stateConflicts.containsKey(conflictId)) {
      return;
    }
    final remoteState = remoteRecord.state;
    if (!remoteRecord.isDeleted &&
        remoteState != null &&
        isSyncContentIdentical(localState.toJson(), remoteState.toJson())) {
      // Inhaltlich identische Laufzeitwerte: Online-Version uebernehmen.
      await _adoptRemoteState(
        heroId,
        remoteState,
        remoteRecord,
        localState: localState,
      );
      return;
    }
    if (_hasOpenHeroConflict(heroId)) {
      // Der Zustand haengt am Helden: solange dessen Entscheidung offen ist,
      // bekommt er keinen eigenen Eintrag, sondern wird mit aufgeloest.
      _boundStateConflicts[heroId] = _BoundStateConflict(
        localState: localState,
        remoteRecord: remoteRecord,
      );
      return;
    }
    if (await _fuehreZustandStillZusammen(heroId, localState, remoteRecord)) {
      return;
    }
    // Die rohe Helden-ID sagt dem Nutzer nichts; der Name steht im lokalen
    // Heldenblatt. Fehlt es (verwaister Zustand), bleibt die ID als Notnagel.
    final hero = await local.loadHeroById(heroId);
    if (_stateConflicts.containsKey(conflictId)) {
      return;
    }
    final conflict = SyncConflict(
      id: conflictId,
      objectType: SyncObjectType.heroState,
      objectId: heroId,
      title: 'Zustand: ${hero?.name ?? heroId}',
      localSummary: 'Lokale Laufzeitwerte',
      remoteSummary: remoteRecord.isDeleted
          ? 'Online geloescht'
          : 'Online-Laufzeitwerte',
      detectedAt: DateTime.now().toUtc(),
      localUpdatedAt: localState.lastModified,
      remoteUpdatedAt: remoteRecord.updatedAt,
    );
    _stateConflicts[conflictId] = _StateConflictDetails(
      conflict: conflict,
      localState: localState,
      remoteRecord: remoteRecord,
    );
    _addConflictToStatus(conflict);
  }

  /// Übernimmt einen online gelöschten Helden als Entscheidung „Nur Online“.
  ///
  /// Alle übrigen Heldenentscheidungen laufen über den dauerhaften
  /// [SyncKonfliktVorgang] (ARCH-06); der Online-Tombstone gehört bewusst nicht
  /// dazu und behält diesen Weg.
  Future<void> _uebernimmOnlineLoeschung(_HeroConflictDetails details) async {
    final heroId = details.localHero.id;
    // `local.deleteHero` raeumt den Zustand lokal mit weg; remote fehlt
    // dazu noch der Tombstone.
    await local.deleteHero(heroId);
    await _saveMetadata(
      key: _heroKey(heroId),
      localHash: '',
      remoteHash: '',
      remoteRevision: details.remoteRecord.revision,
      isDeleted: true,
    );
    _boundStateConflicts.remove(heroId);
    await _tombstoneStateBestEffort(heroId);
  }

  /// Uebernimmt die Online-Laufzeitwerte zusammen mit dem Online-Helden.
  ///
  /// Ein `HeroState` ohne sein Heldenblatt ergibt keinen Sinn: Wer den Helden
  /// online behaelt, bekommt auch dessen Online-Zustand. Fehlt online ein
  /// Zustandsdokument, bleibt der lokale Stand stehen -- der naechste Sync
  /// legt ihn dann remote an.
  Future<void> _adoptRemoteStateWithHero(String heroId) async {
    final stateGateway = _stateRemote;
    if (stateGateway == null) {
      return;
    }
    final bound = _boundStateConflicts.remove(heroId);
    final record =
        bound?.remoteRecord ?? await stateGateway.loadHeroState(heroId);
    if (record == null) {
      return;
    }
    final remoteState = record.state;
    if (record.isDeleted || remoteState == null) {
      await local.saveHeroState(heroId, const HeroState.empty());
      await _saveMetadata(
        key: _stateKey(heroId),
        localHash: '',
        remoteHash: '',
        remoteRevision: record.revision,
        isDeleted: true,
      );
      return;
    }
    await _adoptRemoteState(
      heroId,
      remoteState,
      record,
      localState: await local.loadHeroState(heroId),
    );
  }

  /// Loest einen Loesch-Konflikt auf.
  ///
  /// `keepLocal` setzt die lokale Loeschung remote durch; `keepRemote`
  /// stellt die Online-Version lokal wieder her. `keepBoth` wird fuer
  /// Loesch-Konflikte nicht angeboten und verhaelt sich wie `keepRemote`.
  Future<void> _resolveDeletedHeroConflict(
    _DeletedHeroConflictDetails details,
    SyncResolutionChoice resolution,
  ) async {
    final remoteRecord = details.remoteRecord;
    switch (resolution) {
      case SyncResolutionChoice.keepLocal:
        final deleted = await remote.deleteHero(
          details.heroId,
          previousRevision: remoteRecord.revision,
        );
        await _saveMetadata(
          key: _heroKey(details.heroId),
          localHash: '',
          remoteHash: '',
          remoteRevision: deleted.revision,
          isDeleted: true,
        );
        _boundStateConflicts.remove(details.heroId);
        await _tombstoneStateBestEffort(details.heroId);
      case SyncResolutionChoice.keepRemote:
      case SyncResolutionChoice.keepBoth:
        final remoteHero = remoteRecord.hero;
        if (remoteHero == null) {
          await _saveMetadata(
            key: _heroKey(details.heroId),
            localHash: '',
            remoteHash: '',
            remoteRevision: remoteRecord.revision,
            isDeleted: true,
          );
          _boundStateConflicts.remove(details.heroId);
          return;
        }
        await local.saveHero(remoteHero);
        await _storeHeroMetadata(remoteHero, remoteRecord);
        // Der wiederhergestellte Held bekommt seine Online-Laufzeitwerte
        // zurueck; lokal wurden sie mit dem Helden geloescht.
        await _adoptRemoteStateWithHero(details.heroId);
    }
  }

  Future<void> _resolveOfflineHeroConflict(
    _OfflineHeroConflictDetails details,
    SyncResolutionChoice resolution,
  ) async {
    switch (resolution) {
      case SyncResolutionChoice.keepRemote:
        // Der Konto-Stand bleibt, wie er ist. Der Offline-Held bleibt
        // unangetastet im Offline-Profil liegen -- bewusst, damit ein
        // spaeterer Offline-Start seine Daten noch findet.
        break;
      case SyncResolutionChoice.keepLocal:
        await saveHero(details.offlineHero);
      case SyncResolutionChoice.keepBoth:
        const uuid = Uuid();
        final copy = details.offlineHero.copyWith(
          id: uuid.v4(),
          name: '${details.offlineHero.name} (Offline-Kopie)',
        );
        await saveHero(copy);
    }
    // Ohne diesen Beschluss wuerde dieselbe Frage bei jedem Start erneut
    // gestellt: die Konfliktliste lebt nur im Speicher und das Offline-Profil
    // bleibt in allen drei Zweigen unveraendert.
    await offlineReviewStore.save(
      OfflineHeroReview(
        heroId: details.offlineHero.id,
        heroName: details.offlineHero.name,
        offlineHash: heroContentHash(details.offlineHero),
        choice: resolution,
        decidedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> _resolveStateConflict(
    _StateConflictDetails details,
    SyncResolutionChoice resolution,
  ) async {
    final stateGateway = _stateRemote;
    if (stateGateway == null) {
      return;
    }
    final remoteRecord = details.remoteRecord;
    final remoteState = remoteRecord.state;
    switch (resolution) {
      case SyncResolutionChoice.keepLocal:
      case SyncResolutionChoice.keepBoth:
        final saved = await stateGateway.saveHeroState(
          remoteRecord.heroId,
          details.localState,
          previousRevision: remoteRecord.revision,
        );
        await _storeStateMetadata(
          remoteRecord.heroId,
          details.localState,
          saved,
        );
      case SyncResolutionChoice.keepRemote:
        if (remoteRecord.isDeleted || remoteState == null) {
          await local.saveHeroState(
            remoteRecord.heroId,
            const HeroState.empty(),
          );
          await _saveMetadata(
            key: _stateKey(remoteRecord.heroId),
            localHash: '',
            remoteHash: '',
            remoteRevision: remoteRecord.revision,
            isDeleted: true,
          );
        } else {
          await local.saveHeroState(remoteRecord.heroId, remoteState);
          await _storeStateMetadata(
            remoteRecord.heroId,
            remoteState,
            remoteRecord,
          );
        }
    }
  }

  /// Uebernimmt den Online-Stand eines Helden als massgeblich.
  ///
  /// Geschrieben wird nur, wenn sich die lokal gespeicherten Daten wirklich
  /// unterscheiden — der Abgleich laeuft bei jedem Remote-Ereignis fuer jeden
  /// Helden und darf keine unnoetigen Schreibzugriffe ausloesen.
  Future<void> _adoptRemoteHero(
    HeroSheet remoteHero,
    RemoteHeroRecord record, {
    HeroSheet? localHero,
  }) async {
    final needsWrite =
        localHero == null ||
        stableContentHash(localHero.toJson()) !=
            stableContentHash(remoteHero.toJson());
    if (needsWrite) {
      await local.saveHero(remoteHero);
    }
    await _storeHeroMetadata(remoteHero, record);
  }

  /// Uebernimmt die Online-Laufzeitwerte eines Helden als massgeblich.
  Future<void> _adoptRemoteState(
    String heroId,
    HeroState remoteState,
    RemoteHeroStateRecord record, {
    HeroState? localState,
  }) async {
    final needsWrite =
        localState == null ||
        heroStateContentHash(localState) != heroStateContentHash(remoteState);
    if (needsWrite) {
      await local.saveHeroState(heroId, remoteState);
    }
    await _storeStateMetadata(heroId, remoteState, record);
  }

  /// Merkt [hero] als abgeglichenen lokalen Stand zu [record].
  ///
  /// `localHash` ist der Hash dessen, was diese App lokal haelt, `remoteHash`
  /// der des Schreibers. Beide weichen ab, wenn diese Version den Online-Stand
  /// nicht verlustfrei darstellen kann (etwa Felder einer neueren Version in
  /// nicht bewahrenden Modellen). **Nie den `remoteHash` als `localHash`
  /// merken:** Die verkuerzte lokale Fassung gaelte dann als lokale Aenderung
  /// und wuerde im selben Abgleich ohne Konflikt hochgeladen (Befund
  /// ARCH-07-B10).
  Future<void> _storeHeroMetadata(
    HeroSheet hero,
    RemoteHeroRecord record,
  ) async {
    await _saveMetadata(
      key: _heroKey(hero.id),
      localHash: heroContentHash(hero),
      remoteHash: _remoteHeroHash(record),
      remoteRevision: record.revision,
      isDeleted: record.isDeleted,
      basis: hero.toJson(),
    );
  }

  /// Wie [_storeHeroMetadata] fuer den Laufzeitzustand.
  Future<void> _storeStateMetadata(
    String heroId,
    HeroState state,
    RemoteHeroStateRecord record,
  ) async {
    await _saveMetadata(
      key: _stateKey(heroId),
      localHash: heroStateContentHash(state),
      remoteHash: _remoteStateHash(record),
      remoteRevision: record.revision,
      isDeleted: record.isDeleted,
      basis: state.toJson(),
    );
  }

  /// Merkt den abgeglichenen Stand; [basis] ist sein Inhalt (ARCH-06).
  ///
  /// Die Basis wird vor den Metadaten geschrieben und traegt die Revision:
  /// Bricht die App dazwischen ab, passt sie nicht zur gemerkten Revision
  /// und wird nicht benutzt. Ohne Inhalt (Loeschungen) entfaellt sie.
  Future<void> _saveMetadata({
    required SyncObjectKey key,
    required String localHash,
    required String remoteHash,
    required String remoteRevision,
    bool isDeleted = false,
    Map<String, dynamic>? basis,
  }) async {
    final vorher = await metadataStore.load(key);
    if (vorher != null && vorher.remoteRevision != remoteRevision) {
      _merkeUeberholt(key, vorher.remoteRevision);
    }
    if (basis != null && !isDeleted) {
      await basisStore.merke(
        key,
        SyncBasis(revision: remoteRevision, inhalt: basis),
      );
    } else {
      await basisStore.vergiss(key);
    }
    await metadataStore.save(
      SyncMetadata(
        key: key,
        localHash: localHash,
        remoteHash: remoteHash,
        remoteRevision: remoteRevision,
        updatedAt: DateTime.now().toUtc(),
        isDeleted: isDeleted,
      ),
    );
  }

  void _addConflictToStatus(SyncConflict conflict) {
    _emitStatus(
      _status.copyWith(
        openConflicts: <SyncConflict>[..._status.openConflicts, conflict],
      ),
    );
  }

  void _removeConflictFromStatus(String conflictId) {
    _emitStatus(
      _status.copyWith(
        openConflicts: _status.openConflicts
            .where((conflict) => conflict.id != conflictId)
            .toList(growable: false),
      ),
    );
  }

  void _emitStatus(SyncStatusSnapshot status) {
    _status = status.copyWith(accountId: accountId, email: accountEmail);
    if (!_statusController.isClosed) {
      _statusController.add(currentStatus);
    }
    _planeWiederholung(_status);
  }

  /// Gleicht sofort ab, wenn der letzte Abgleich scheiterte oder ein Listener
  /// unterbrochen ist; sonst geschieht nichts.
  ///
  /// Für den Moment, in dem die App wieder sichtbar wird: Ein Browser-Tab im
  /// Hintergrund verliert die Verbindung, und die Wartefolge der
  /// automatischen Wiederholung kann dann schon ausgeschöpft sein.
  Future<void> wiederholeNachFehler() async {
    if (_geschlossen || wiederholung == null || _status.isSyncing) return;
    if (_status.lastFailure == null && !_beobachtungUnterbrochen) return;
    _wiederholungAbgeschlossen();
    _beobachtungsVersuch = 0;
    await syncNow();
  }

  void _handleRemoteStreamError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'syncing_hero_repository',
        context: ErrorDescription('Remote-Listener-Fehler'),
      ),
    );
    _emitStatus(
      _status.copyWith(
        lastFailure: SyncFailure.fromError(
          error,
          occurredAt: DateTime.now().toUtc(),
        ),
      ),
    );
  }

  String _remoteHeroHash(RemoteHeroRecord record) {
    if (record.contentHash.isNotEmpty) return record.contentHash;
    final hero = record.hero;
    if (hero == null) return stableContentHash(null);
    return heroContentHash(hero);
  }

  String _remoteStateHash(RemoteHeroStateRecord record) {
    if (record.contentHash.isNotEmpty) {
      return record.contentHash;
    }
    final state = record.state;
    if (state == null) return stableContentHash(null);
    return heroStateContentHash(state);
  }

  SyncObjectKey _heroKey(String heroId) {
    return SyncObjectKey(type: SyncObjectType.hero, id: heroId);
  }

  SyncObjectKey _stateKey(String heroId) {
    return SyncObjectKey(type: SyncObjectType.heroState, id: heroId);
  }

  @override
  Future<void> deleteHero(String heroId) async {
    // Eine offene Konfliktentscheidung stellt den Helden beim Wiederanlauf
    // wieder her; die Loeschung ginge still verloren. Also nichts loeschen.
    await _journalBereit;
    if (_istGesperrt(heroId)) {
      throw HeldInKonfliktentscheidungException(heroId);
    }
    await local.deleteHero(heroId);
    final metadata = await metadataStore.load(_heroKey(heroId));
    if (metadata != null && !metadata.isDeleted) {
      // Loesch-Absicht festhalten: leerer localHash bei unveraenderter
      // Remote-Baseline. Verhindert, dass ein fehlgeschlagener Push den
      // Helden beim naechsten Sync aus der Cloud wiederbelebt; der Sync
      // holt die Loeschung stattdessen nach.
      await _saveMetadata(
        key: _heroKey(heroId),
        localHash: '',
        remoteHash: metadata.remoteHash,
        remoteRevision: metadata.remoteRevision,
      );
    }
    await _pushRemoteBestEffort(
      () => _pushHeroDelete(heroId),
      context:
          'Loeschung von Held $heroId konnte nicht in die Cloud '
          'uebertragen werden',
    );
  }

  Future<void> _pushHeroDelete(String heroId) {
    return _imAbgleich(
      _heldAbgleich(heroId),
      () => _uebertrageLoeschung(heroId),
    );
  }

  Future<void> _uebertrageLoeschung(String heroId) async {
    await _journalBereit;
    if (_istGesperrt(heroId)) {
      return;
    }
    final metadata = await metadataStore.load(_heroKey(heroId));
    final RemoteHeroRecord deleted;
    try {
      deleted = await remote.deleteHero(
        heroId,
        previousRevision: metadata?.remoteRevision,
      );
    } on SyncPreconditionException {
      // Remote wurde parallel geaendert: Loeschung nicht erzwingen, sondern
      // den Loesch-Konflikt mit dem frischen Remote-Stand oeffnen.
      final fresh = await remote.loadHero(heroId);
      if (fresh != null && !fresh.isDeleted) {
        _openDeletedHeroConflict(heroId: heroId, remoteRecord: fresh);
      }
      return;
    }
    await _saveMetadata(
      key: _heroKey(heroId),
      localHash: '',
      remoteHash: '',
      remoteRevision: deleted.revision,
      isDeleted: true,
    );
    await _tombstoneStateBestEffort(heroId);
  }

  /// Loescht das Zustandsdokument eines bereits geloeschten Helden remote.
  ///
  /// Nutzt die frische Remote-Revision, da der Zustand ohne Helden keinen
  /// Wert mehr hat; ein Precondition-Fehler wird still ignoriert und beim
  /// naechsten Sync erneut versucht.
  Future<void> _tombstoneStateBestEffort(String heroId) async {
    final stateGateway = _stateRemote;
    if (stateGateway == null) {
      return;
    }
    final fresh = await stateGateway.loadHeroState(heroId);
    if (fresh == null || fresh.isDeleted) {
      return;
    }
    try {
      final deletedState = await stateGateway.deleteHeroState(
        heroId,
        previousRevision: fresh.revision,
      );
      await _saveMetadata(
        key: _stateKey(heroId),
        localHash: '',
        remoteHash: '',
        remoteRevision: deletedState.revision,
        isDeleted: true,
      );
    } on SyncPreconditionException {
      // Zustandsdokument wurde parallel geaendert; wird beim naechsten
      // Sync bereinigt.
    }
  }

  @override
  Future<List<HeroSheet>> listHeroes() {
    return local.listHeroes();
  }

  @override
  Future<HeroSheet?> loadHeroById(String heroId) {
    return local.loadHeroById(heroId);
  }

  @override
  Future<HeroState?> loadHeroState(String heroId) {
    return local.loadHeroState(heroId);
  }

  /// Speichert den Helden lokal und überträgt ihn im Hintergrund.
  ///
  /// Die Zukunft endet nach dem **lokalen** Speichern, wie bei
  /// [saveHeroState]: Bogenänderungen laufen je Held nacheinander
  /// (`reiheBogenvorgangEin`), und eine Übertragung braucht als Transaktion
  /// den Server. Warten alle darauf, stauen sich Münz- und Mengenschritte am
  /// Spieltisch hinter dem Netz, und eine Änderung im Inventar erscheint erst
  /// Sekunden später, offline gar nicht. Die Übertragung nimmt den neuesten
  /// lokalen Stand ([GebuendelteLaeufe]); Fehler landen im Sync-Status, und
  /// [syncNow] holt den Upload nach. Auf die Übertragung warten:
  /// [warteAufUebertragungen].
  @override
  Future<void> saveHero(HeroSheet hero) async {
    final stamped = hero.copyWith(lastModified: DateTime.now().toUtc());
    await _lokaleReihenfolge.reiheEin<void>(
      speicher: this,
      heroId: hero.id,
      vorgang: () => local.saveHero(stamped),
    );
    unawaited(
      _heldUploads.stosseAn(hero.id, () => _ladeHeldHochImHintergrund(hero.id)),
    );
  }

  // Überträgt den frisch geladenen lokalen Helden ohne Aufrufer: jeder Fehler
  // wird gemeldet und im Sync-Status vermerkt, nie geworfen. Der nächste
  // [syncNow] holt einen gescheiterten Upload nach.
  Future<void> _ladeHeldHochImHintergrund(String heroId) async {
    try {
      await _pushRemoteBestEffort(
        () => _pushHeroIfSafe(heroId),
        context: 'Held $heroId konnte nicht in die Cloud uebertragen werden',
      );
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'syncing_hero_repository',
          context: ErrorDescription(
            'Held $heroId konnte nicht in die Cloud uebertragen werden',
          ),
        ),
      );
      _emitStatus(
        _status.copyWith(
          lastFailure: SyncFailure.fromError(
            error,
            occurredAt: DateTime.now().toUtc(),
          ),
        ),
      );
    }
  }

  /// Speichert den Zustand lokal und überträgt ihn im Hintergrund.
  ///
  /// Die Zukunft endet nach dem **lokalen** Speichern. Laufzeitwerte ändern
  /// sich am Spieltisch in schneller Folge (zehnmal AsP −1); jede Änderung
  /// auf die Cloud warten zu lassen, ließe die Anzeige Sekunden hinterherlaufen.
  /// Die Übertragung läuft je Held gebündelt ([GebuendelteLaeufe]) und nimmt
  /// jeweils den neuesten lokalen Stand. Scheitert sie, bleibt der lokale Stand
  /// gültig; der Fehler landet im Sync-Status und [syncNow] holt den Upload
  /// nach (Befund ARCH-07-B8). Auf die Übertragung warten:
  /// [warteAufUebertragungen].
  @override
  Future<void> saveHeroState(String heroId, HeroState state) async {
    // Frischer Stempel bei jedem Speichern, analog zu [saveHero]. Er bleibt
    // aus [heroStateContentHash] heraus und loest deshalb keinen Konflikt aus.
    final stamped = state.copyWith(lastModified: DateTime.now().toUtc());
    await _lokaleReihenfolge.reiheEin<void>(
      speicher: this,
      heroId: heroId,
      vorgang: () => local.saveHeroState(heroId, stamped),
    );
    unawaited(
      _zustandsUploads.stosseAn(
        heroId,
        () => _ladeZustandHochImHintergrund(heroId),
      ),
    );
  }

  /// Wartet, bis alle angestoßenen Zustands-Uploads übertragen sind.
  ///
  /// Für Abläufe, die danach die Cloud lesen (Tests, Abmelden).
  @override
  Future<void> warteAufUebertragungen() async {
    // Ein Bogen-Upload kann keinen Zustands-Upload anstoßen und umgekehrt;
    // trotzdem so lange, bis beide leer sind.
    while (_heldUploads.laeuftEtwas || _zustandsUploads.laeuftEtwas) {
      await _heldUploads.warteAufAlle();
      await _zustandsUploads.warteAufAlle();
    }
  }

  // Überträgt den neuesten lokalen Zustand; Fehler reicht er weiter.
  Future<void> _ladeZustandHoch(String heroId) {
    return _pushHeroStateIfSafe(heroId);
  }

  // Wie [_ladeZustandHoch], aber ohne Aufrufer: jeder Fehler wird gemeldet
  // und im Sync-Status vermerkt, nie geworfen.
  Future<void> _ladeZustandHochImHintergrund(String heroId) async {
    try {
      await _pushRemoteBestEffort(
        () => _ladeZustandHoch(heroId),
        context:
            'Zustand von Held $heroId konnte nicht in die Cloud '
            'uebertragen werden',
      );
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'syncing_hero_repository',
          context: ErrorDescription(
            'Zustand von Held $heroId konnte nicht in die Cloud '
            'uebertragen werden',
          ),
        ),
      );
      _emitStatus(
        _status.copyWith(
          lastFailure: SyncFailure.fromError(
            error,
            occurredAt: DateTime.now().toUtc(),
          ),
        ),
      );
    }
  }

  // Bewertet den neuesten Online-Stand, der während des Uploads eintraf.
  Future<void> _uebernimmZurueckgestelltenZustand(String heroId) async {
    final record = _zurueckgestellteZustaende.remove(heroId);
    if (record == null) {
      return;
    }
    await _applyRemoteStateRecords(<RemoteHeroStateRecord>[record]);
  }

  /// Fuehrt einen Remote-Push local-first aus.
  ///
  /// Kein Fehler der Übertragung gilt als Fehlschlag des Speicherns: Der
  /// lokale Write ist zu diesem Zeitpunkt erfolgt. Der Fehler landet nur im
  /// Sync-Status und der naechste [syncNow] holt den Push nach (localHash
  /// weicht dann von den Sync-Metadaten ab). Das gilt auch für Fehler ohne
  /// Sync-Typ (aufgebrauchtes Kontingent, unlesbares Online-Dokument): Meldete
  /// das Speichern sie, wiederholte der Nutzer eine bereits gebuchte Änderung.
  Future<void> _pushRemoteBestEffort(
    Future<void> Function() push, {
    required String context,
  }) async {
    try {
      await push();
    } on Object catch (error, stackTrace) {
      if (error is SyncPreconditionException) {
        rethrow;
      }
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'syncing_hero_repository',
          context: ErrorDescription(context),
        ),
      );
      _emitStatus(
        _status.copyWith(
          lastFailure: SyncFailure.fromError(
            error,
            occurredAt: DateTime.now().toUtc(),
          ),
        ),
      );
    }
  }

  @override
  Stream<Map<String, HeroSheet>> watchHeroIndex() {
    return local.watchHeroIndex();
  }

  @override
  List<UnlesbarerHeld> get unlesbareHeldenEintraege {
    if (local case final UnlesbareHeldenQuelle quelle) {
      return quelle.unlesbareHeldenEintraege;
    }
    return const <UnlesbarerHeld>[];
  }

  @override
  Stream<HeroState> watchHeroState(String heroId) {
    return local.watchHeroState(heroId);
  }

  /// Beendet Remote-Subscriptions und Status-Streams.
  Future<void> close() async {
    _beendeWiederholung();
    await _heroSubscription?.cancel();
    await _stateSubscription?.cancel();
    await _statusController.close();
  }
}

class _HeroConflictDetails {
  const _HeroConflictDetails({
    required this.conflict,
    required this.localHero,
    required this.remoteRecord,
  });

  final SyncConflict conflict;
  final HeroSheet localHero;
  final RemoteHeroRecord remoteRecord;
}

class _OfflineHeroConflictDetails {
  const _OfflineHeroConflictDetails({
    required this.conflict,
    required this.offlineHero,
    this.accountHero,
  });

  final SyncConflict conflict;
  final HeroSheet offlineHero;

  /// Bereits im Konto vorhandene Version oder `null`, wenn das Konto den
  /// Helden noch nicht kennt.
  final HeroSheet? accountHero;
}

class _DeletedHeroConflictDetails {
  const _DeletedHeroConflictDetails({
    required this.conflict,
    required this.heroId,
    required this.remoteRecord,
  });

  final SyncConflict conflict;
  final String heroId;
  final RemoteHeroRecord remoteRecord;
}

/// An einen Helden-Konflikt gebundener Zustands-Konflikt.
///
/// Traegt nur die Vergleichsdaten, keinen eigenen [SyncConflict]: der Nutzer
/// entscheidet ueber den Helden, der Zustand folgt dieser Entscheidung.
class _BoundStateConflict {
  const _BoundStateConflict({
    required this.localState,
    required this.remoteRecord,
  });

  final HeroState localState;
  final RemoteHeroStateRecord remoteRecord;
}

class _StateConflictDetails {
  const _StateConflictDetails({
    required this.conflict,
    required this.localState,
    required this.remoteRecord,
  });

  final SyncConflict conflict;
  final HeroState localState;
  final RemoteHeroStateRecord remoteRecord;
}
