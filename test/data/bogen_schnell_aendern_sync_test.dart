import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/data/sync/remote_hero_sync_gateway.dart';
import 'package:dsa_heldenverwaltung/data/syncing_hero_repository.dart';
import 'package:dsa_heldenverwaltung/domain/attributes.dart';
import 'package:dsa_heldenverwaltung/domain/hero_sheet.dart';
import 'package:dsa_heldenverwaltung/rules/derived/currency_rules.dart';
import 'package:dsa_heldenverwaltung/rules/derived/inventar_aenderung_rules.dart';
import 'package:dsa_heldenverwaltung/state/hero_providers.dart';

import '../test_support/fake_remote_hero_sync_gateway.dart';
import '../test_support/fake_repository.dart';
import '../test_support/in_memory_sync_metadata_store.dart';

// Münzschritte am Spieltisch und Änderungen im Inventar mit Konto-Sync. Ein
// Bogen-Upload läuft als Transaktion und braucht den Server. Früher wartete
// jedes Speichern darauf, und weil Bogenänderungen eines Helden nacheinander
// laufen, staute sich jeder weitere Klick hinter dem Netz: Die zweite
// Änderung kam erst Sekunden später an, offline gar nicht.

/// Cloud, deren Bogen-Uploads hängen, bis [freigeben] aufgerufen wird.
class _HaengendeCloud extends FakeRemoteHeroSyncGateway {
  Completer<void>? _sperre;
  int schreibvorgaenge = 0;

  void sperren() => _sperre = Completer<void>();

  void freigeben() => _sperre?.complete();

  @override
  Future<RemoteHeroRecord> saveHero(
    HeroSheet hero, {
    required String? previousRevision,
  }) async {
    final sperre = _sperre;
    if (sperre != null) {
      await sperre.future;
    }
    schreibvorgaenge++;
    return super.saveHero(hero, previousRevision: previousRevision);
  }
}

const String _id = 'held';

void main() {
  late _HaengendeCloud cloud;
  late FakeRepository lokal;
  late SyncingHeroRepository repo;
  late ProviderContainer container;

  setUp(() async {
    cloud = _HaengendeCloud();
    lokal = FakeRepository(
      heroes: [
        const HeroSheet(
          id: _id,
          name: 'Praiodan',
          level: 1,
          dukaten: '10',
          attributes: Attributes(
            mu: 12,
            kl: 12,
            inn: 12,
            ch: 12,
            ff: 12,
            ge: 12,
            ko: 12,
            kk: 12,
          ),
        ),
      ],
    );
    repo = SyncingHeroRepository(
      local: lokal,
      remote: cloud,
      metadataStore: InMemorySyncMetadataStore(),
      accountId: 'konto',
      startRemoteListener: false,
    );
    addTearDown(repo.close);
    await repo.syncNow();
    // Der erste Abgleich lädt den Helden hoch; gezählt wird erst danach.
    cloud.schreibvorgaenge = 0;
    container = ProviderContainer(
      overrides: [heroRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  // Ein Münzschritt über den Schreibweg der App (frisch laden, ändern,
  // normalisiert speichern).
  Future<HeroSheet> muenzschritt(int kreuzer) => container
      .read(heroActionsProvider)
      .updateHero(_id, (held) => mitDukatenSchritt(held, kreuzer));

  test('jeder Schritt endet nach dem lokalen Speichern', () async {
    cloud.sperren();
    const kurz = Duration(seconds: 2);

    await muenzschritt(dsaKreuzerPerDukat).timeout(kurz);
    await muenzschritt(dsaKreuzerPerDukat).timeout(kurz);
    // Eine Änderung aus dem Inventar reiht sich nicht hinter die Cloud.
    await container
        .read(heroActionsProvider)
        .updateHero(_id, (held) => mitDukaten(held, '20'))
        .timeout(kurz);
    await muenzschritt(-dsaKreuzerPerSilber).timeout(kurz);

    expect((await lokal.loadHeroById(_id))!.dukaten, '19,9');
    expect(cloud.schreibvorgaenge, 0);

    cloud.freigeben();
    await repo.warteAufUebertragungen();

    // Gebündelt: höchstens der hängende und ein Folge-Upload, und online
    // liegt der neueste lokale Stand ohne Konflikt mit sich selbst.
    expect(cloud.schreibvorgaenge, lessThanOrEqualTo(2));
    expect((await cloud.loadHero(_id))!.hero!.dukaten, '19,9');
    expect(repo.currentStatus.openConflicts, isEmpty);
    expect(repo.currentStatus.lastFailure, isNull);
  });

  test('der nächste Abgleich überträgt nichts doppelt', () async {
    cloud.sperren();
    await muenzschritt(dsaKreuzerPerDukat);
    final abgleich = repo.syncNow();
    cloud.freigeben();
    await abgleich;
    await repo.warteAufUebertragungen();

    expect(cloud.schreibvorgaenge, 1);
    expect((await cloud.loadHero(_id))!.hero!.dukaten, '11');
    expect(repo.currentStatus.openConflicts, isEmpty);
  });
}
