import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dsa_heldenverwaltung/data/app_storage_paths.dart';
import 'package:dsa_heldenverwaltung/data/hive_settings_repository.dart';
import 'package:dsa_heldenverwaltung/data/storage_directory_picker.dart';
import 'package:dsa_heldenverwaltung/domain/app_settings.dart';
import 'package:dsa_heldenverwaltung/domain/hero_spielansicht.dart';
import 'package:dsa_heldenverwaltung/domain/avatar_config.dart'
    show AvatarApiConfig;
import 'package:dsa_heldenverwaltung/domain/rules_index_remote_config.dart'
    show RulesIndexRemoteConfig;
export 'package:dsa_heldenverwaltung/domain/app_settings.dart'
    show AbenteuerSortierung, Oberflaeche, TabellenAnsicht;
import 'package:dsa_heldenverwaltung/state/async_value_compat.dart';

/// Settings-Repository (wird beim App-Start uebersteuert).
final settingsRepositoryProvider = Provider<HiveSettingsRepository>((ref) {
  throw UnimplementedError(
    'HiveSettingsRepository muss beim App-Start uebersteuert werden.',
  );
});

/// Zentrale Pfadlogik fuer Einstellungen und Heldendaten.
final appStoragePathsProvider = Provider<AppStoragePaths>((ref) {
  return const AppStoragePaths();
});

/// Native Ordnerauswahl fuer den Heldenspeicher.
final storageDirectoryPickerProvider = Provider<StorageDirectoryPicker>((ref) {
  throw UnimplementedError(
    'StorageDirectoryPicker muss beim App-Start uebersteuert werden.',
  );
});

/// Reaktiver Stream der aktuellen App-Einstellungen.
final appSettingsProvider = StreamProvider<AppSettings>((ref) {
  final repo = ref.watch(settingsRepositoryProvider);
  return Stream.value(repo.load()).asyncExpand((initial) async* {
    yield initial;
    yield* repo.watch();
  });
});

/// Liefert nur das Passwort, dessen Änderung den Katalog neu entschlüsselt.
final catalogContentPasswordProvider = Provider<String?>((ref) {
  return ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?.catalogContentPassword,
    ),
  );
});

// Vergleicht Settings-Mengen nach Inhalt, damit ein Repository-Reload mit
// neuen Set-Instanzen keine fachlich unveränderten Abhängigkeiten auslöst.
class _StringSetSelection {
  _StringSetSelection(Set<String> values)
    : values = Set<String>.unmodifiable(values);

  final Set<String> values;

  @override
  bool operator ==(Object other) {
    return other is _StringSetSelection &&
        values.length == other.values.length &&
        values.containsAll(other.values);
  }

  @override
  int get hashCode => Object.hashAllUnordered(values);
}

/// Liefert nur die Paket-Auswahl, deren Änderung den Katalog neu auflöst.
final catalogDisabledHouseRulePackIdsProvider = Provider<Set<String>>((ref) {
  final selection = ref.watch(
    appSettingsProvider.select(
      (settings) => _StringSetSelection(
        settings.valueOrNull?.disabledHouseRulePackIds ?? const <String>{},
      ),
    ),
  );
  return selection.values;
});

// Vergleicht Breiten-Karten nach Inhalt. `AppSettings.tableColumnWidths` wird
// bei jedem Save komplett neu aufgebaut, auch fuer nicht betroffene Tabellen.
class _ColumnWidthSelection {
  _ColumnWidthSelection(Map<String, double> widths)
    : widths = Map<String, double>.unmodifiable(widths);

  final Map<String, double> widths;

  @override
  bool operator ==(Object other) {
    if (other is! _ColumnWidthSelection ||
        other.widths.length != widths.length) {
      return false;
    }
    for (final entry in widths.entries) {
      if (other.widths[entry.key] != entry.value) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAllUnordered(
    widths.entries.map((entry) => Object.hash(entry.key, entry.value)),
  );
}

/// Liefert die gespeicherten Spaltenbreiten genau einer Tabelle.
///
/// Bewusst selektiv: Ohne diesen Zuschnitt baut jede gespeicherte Breite
/// saemtliche Tabellen der App neu auf.
final tableColumnWidthsProvider = Provider.family<Map<String, double>, String>((
  ref,
  tableId,
) {
  final selection = ref.watch(
    appSettingsProvider.select(
      (settings) => _ColumnWidthSelection(
        settings.valueOrNull?.tableColumnWidths[tableId] ??
            const <String, double>{},
      ),
    ),
  );
  return selection.widths;
});

/// Schnellzugriff auf den Debug-Modus-Zustand.
final debugModusProvider = Provider<bool>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.debugModus ?? false;
});

/// Schnellzugriff auf den Dunkelmodus-Zustand.
final dunkelModusProvider = Provider<bool>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.dunkelModus ?? false;
});

/// Schnellzugriff auf die aktive Oberflaeche (bestehend oder Neubau).
final oberflaecheProvider = Provider<Oberflaeche>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.oberflaeche ??
      Oberflaeche.kartograph;
});

/// Geraetelokale Freigabe fuer Animationen.
final animationenProvider = Provider<bool>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.animationen ?? true;
});

/// Geraetelokale Freigabe fuer dekorative Licht- und Magieeffekte.
final dekorativeEffekteProvider = Provider<bool>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.dekorativeEffekte ?? true;
});

/// Ob das schwebende Klangpult in der neuen Oberflaeche erscheint.
final klangpultSichtbarProvider = Provider<bool>((ref) {
  return ref.watch(oberflaecheProvider) == Oberflaeche.kartograph &&
      (ref.watch(appSettingsProvider).valueOrNull?.klangpult ?? false);
});

/// Gewuenschte Darstellung breiter Datenlisten (Tabelle oder Karten).
final tabellenAnsichtProvider = Provider<TabellenAnsicht>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.tabellenAnsicht ??
      TabellenAnsicht.automatisch;
});

/// Geraeteweite Reihenfolge von Abenteuernotizen und -personen.
final abenteuerSortierungProvider = Provider<AbenteuerSortierung>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.abenteuerSortierung ??
      AbenteuerSortierung.zuletztBearbeitet;
});

/// Ob die Vor- und Nachteile der Spielansicht aufgeklappt sind (nur dieses Geraet).
final merkmaleAufgeklapptProvider = Provider<bool>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.merkmaleAufgeklappt ??
      false;
});

/// Geraeteweite Vorlage der Spielansicht; `null` ohne Vorlage.
final spielansichtVorlageProvider = Provider<HeroSpielansicht?>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.spielansichtVorlage;
});

/// true wenn ein gueltiges Entschluesselungspasswort gespeichert ist.
/// Damit sind geschuetzte Kataloginhalte dauerhaft freigeschaltet.
final catalogContentVisibleProvider = Provider<bool>((ref) {
  final pw = ref.watch(catalogContentPasswordProvider);
  return pw != null && pw.isNotEmpty;
});

/// Aktuelle Konfiguration des Remote-Bezugs der Regel-Index-DB.
final rulesIndexRemoteConfigProvider = Provider<RulesIndexRemoteConfig>((ref) {
  return ref.watch(appSettingsProvider).valueOrNull?.rulesIndexRemoteConfig ??
      const RulesIndexRemoteConfig();
});

/// Aktuelle Beschreibung des wirksamen Heldenspeicherorts.
final heroStorageLocationProvider = FutureProvider<HeroStorageLocation>((ref) {
  final storagePaths = ref.watch(appStoragePathsProvider);
  // Selektiv: Ein `ref.watch(appSettingsProvider)` wuerde diesen Provider bei
  // jeder gespeicherten Spaltenbreite erneut in den Ladezustand schicken.
  final configuredPath = ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?.heroStoragePath,
    ),
  );
  return storagePaths.describeHeroStorageLocation(
    configuredPath: configuredPath,
  );
});

/// Lokaler Speicherort fuer App-Einstellungen.
final settingsStoragePathProvider = FutureProvider<String>((ref) {
  return ref.watch(appStoragePathsProvider).resolveSettingsStoragePath();
});

/// Schreiboperationen fuer App-Einstellungen.
class SettingsActions {
  SettingsActions(this._repo);

  final HiveSettingsRepository _repo;

  /// Schaltet den Debug-Modus um.
  Future<void> toggleDebugModus() async {
    final current = _repo.load();
    await _repo.save(current.copyWith(debugModus: !current.debugModus));
  }

  /// Schaltet den Dunkelmodus um.
  Future<void> toggleDunkelModus() async {
    final current = _repo.load();
    await _repo.save(current.copyWith(dunkelModus: !current.dunkelModus));
  }

  /// Speichert einen benutzerdefinierten Heldenspeicherpfad.
  Future<void> setHeroStoragePath(String path) async {
    final normalizedPath = path.trim();
    final current = _repo.load();
    await _repo.save(
      current.copyWith(
        heroStoragePath: normalizedPath.isEmpty ? null : normalizedPath,
      ),
    );
  }

  /// Entfernt den benutzerdefinierten Heldenspeicherpfad.
  Future<void> clearHeroStoragePath() async {
    final current = _repo.load();
    await _repo.save(current.copyWith(heroStoragePath: null));
  }

  /// Speichert die Animationswahl ohne andere Einstellungen zu ersetzen.
  Future<void> setAnimationen(bool aktiv) async {
    await _repo.save(_repo.load().copyWith(animationen: aktiv));
  }

  /// Speichert die Dekorationswahl unabhaengig von der Animationswahl.
  Future<void> setDekorativeEffekte(bool aktiv) async {
    await _repo.save(_repo.load().copyWith(dekorativeEffekte: aktiv));
  }

  /// Blendet das Klangpult ein oder aus.
  Future<void> setKlangpult(bool aktiv) async {
    await _repo.save(_repo.load().copyWith(klangpult: aktiv));
  }

  /// Setzt die aktive Oberflaeche.
  Future<void> setOberflaeche(Oberflaeche oberflaeche) async {
    final current = _repo.load();
    await _repo.save(current.copyWith(oberflaeche: oberflaeche));
  }

  /// Setzt die Darstellung breiter Datenlisten.
  Future<void> setTabellenAnsicht(TabellenAnsicht ansicht) async {
    final current = _repo.load();
    await _repo.save(current.copyWith(tabellenAnsicht: ansicht));
  }

  /// Setzt die Reihenfolge von Abenteuernotizen und -personen.
  Future<void> setAbenteuerSortierung(AbenteuerSortierung sortierung) async {
    final current = _repo.load();
    await _repo.save(current.copyWith(abenteuerSortierung: sortierung));
  }

  /// Speichert die Avatar-API-Konfiguration.
  Future<void> saveAvatarApiConfig(AvatarApiConfig config) async {
    final current = _repo.load();
    await _repo.save(current.copyWith(avatarApiConfig: config));
  }

  /// Setzt oder entfernt das Katalog-Inhaltspasswort.
  Future<void> setCatalogContentPassword(String? password) async {
    final current = _repo.load();
    final trimmed = password?.trim();
    await _repo.save(
      current.copyWith(
        catalogContentPassword: (trimmed == null || trimmed.isEmpty)
            ? null
            : trimmed,
      ),
    );
  }

  /// Speichert die Remote-Bezugs-Konfiguration der Regel-Index-DB.
  Future<void> saveRulesIndexRemoteConfig(RulesIndexRemoteConfig config) async {
    final current = _repo.load();
    await _repo.save(current.copyWith(rulesIndexRemoteConfig: config));
  }

  /// Klappt die Vor- und Nachteile der Spielansicht auf oder zu.
  Future<void> setMerkmaleAufgeklappt(bool aufgeklappt) async {
    final current = _repo.load();
    if (current.merkmaleAufgeklappt == aufgeklappt) return;
    await _repo.save(current.copyWith(merkmaleAufgeklappt: aufgeklappt));
  }

  /// Speichert die Vorlage der Spielansicht; `null` entfernt sie.
  Future<void> setSpielansichtVorlage(HeroSpielansicht? vorlage) async {
    final current = _repo.load();
    if (current.spielansichtVorlage == vorlage) return;
    await _repo.save(current.copyWith(spielansichtVorlage: vorlage));
  }

  /// Speichert eine einzelne Spaltenbreite, ohne andere Tabellen anzutasten.
  Future<void> setTableColumnWidth(
    String tableId,
    String columnId,
    double width,
  ) async {
    if (tableId.trim().isEmpty ||
        columnId.trim().isEmpty ||
        !width.isFinite ||
        width <= 0) {
      return;
    }
    final current = _repo.load();
    final tables = _copyTableColumnWidths(current.tableColumnWidths);
    final columns = tables.putIfAbsent(tableId, () => <String, double>{});
    columns[columnId] = width;
    await _repo.save(
      current.copyWith(tableColumnWidths: _freezeTableColumnWidths(tables)),
    );
  }

  /// Entfernt alle gespeicherten Spaltenbreiten einer Tabelle.
  Future<void> resetTableColumnWidths(String tableId) async {
    final current = _repo.load();
    final tables = _copyTableColumnWidths(current.tableColumnWidths);
    if (tables.remove(tableId) == null) {
      return;
    }
    await _repo.save(
      current.copyWith(tableColumnWidths: _freezeTableColumnWidths(tables)),
    );
  }

  /// Aktiviert oder deaktiviert ein Hausregel-Paket per Pack-ID.
  ///
  /// Semantik: Die persistierte Menge ist Opt-out (leer = alles aktiv).
  /// `enabled = true` entfernt die ID, `false` fuegt sie hinzu.
  Future<void> setHouseRuleEnabled(String packId, bool enabled) async {
    final current = _repo.load();
    final next = Set<String>.of(current.disabledHouseRulePackIds);
    if (enabled) {
      if (!next.remove(packId)) return;
    } else {
      if (!next.add(packId)) return;
    }
    await _repo.save(
      current.copyWith(
        disabledHouseRulePackIds: Set<String>.unmodifiable(next),
      ),
    );
  }
}

Map<String, Map<String, double>> _copyTableColumnWidths(
  Map<String, Map<String, double>> source,
) {
  return <String, Map<String, double>>{
    for (final entry in source.entries)
      entry.key: Map<String, double>.from(entry.value),
  };
}

Map<String, Map<String, double>> _freezeTableColumnWidths(
  Map<String, Map<String, double>> source,
) {
  final frozen = <String, Map<String, double>>{
    for (final entry in source.entries)
      entry.key: Map<String, double>.unmodifiable(entry.value),
  };
  return Map<String, Map<String, double>>.unmodifiable(frozen);
}

/// Provider fuer Einstellungs-Schreiboperationen.
final settingsActionsProvider = Provider<SettingsActions>((ref) {
  return SettingsActions(ref.watch(settingsRepositoryProvider));
});
