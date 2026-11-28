import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/domain/combat_config.dart';
import 'package:dsa_heldenverwaltung/rules/derived/waffen_rules.dart';

void main() {
  group('MainWeaponSlot.breakFactorKatalog', () {
    test('wird ohne Belegung nicht geschrieben (Hash-Schutz)', () {
      final json = const MainWeaponSlot(
        name: 'Schwert',
        breakFactor: 3,
      ).toJson();
      expect(json.containsKey('breakFactorKatalog'), isFalse);
      expect(MainWeaponSlot.fromJson(json).breakFactorKatalog, isNull);
    });

    test('wird bei Belegung geschrieben und gelesen, auch 0 und negativ', () {
      for (final wert in <int>[0, 3, -2]) {
        final json = MainWeaponSlot(
          name: 'Schwert',
          breakFactor: 3,
          breakFactorKatalog: wert,
        ).toJson();
        expect(json['breakFactorKatalog'], wert);
        expect(MainWeaponSlot.fromJson(json).breakFactorKatalog, wert);
      }
    });

    test('copyWith behält den Wert und löscht ihn nur ausdrücklich', () {
      const slot = MainWeaponSlot(breakFactorKatalog: 4);
      expect(slot.copyWith(name: 'Neu').breakFactorKatalog, 4);
      expect(slot.copyWith(breakFactorKatalog: 5).breakFactorKatalog, 5);
      expect(
        slot.copyWith(ohneBreakFactorKatalog: true).breakFactorKatalog,
        isNull,
      );
    });

    test('ist kein unbekanntes Feld und bleibt beim Roundtrip erhalten', () {
      final json = const MainWeaponSlot(breakFactorKatalog: 2).toJson()
        ..['zukunft'] = 1;
      final geladen = MainWeaponSlot.fromJson(json);
      expect(geladen.unbekannteFelder.keys, <String>['zukunft']);
      expect(geladen.toJson(), json);
    });
  });

  group('computeBruchfaktorAbnutzung', () {
    test('ist null ohne Katalog-BF', () {
      expect(computeBruchfaktorAbnutzung(const MainWeaponSlot()), isNull);
    });

    test('ist der Abstand des Grund-BF zum Katalog, ohne den BF-Mod', () {
      const slot = MainWeaponSlot(
        breakFactor: 5,
        breakFactorMod: -1,
        breakFactorKatalog: 3,
      );
      expect(computeBruchfaktorAbnutzung(slot), 2);
      expect(computeWirksamerBruchfaktor(slot), 4);
    });
  });
}
