import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/data/hive_settings_repository.dart';
import 'package:dsa_heldenverwaltung/data/konto_profil_bereinigung.dart';
import 'package:dsa_heldenverwaltung/state/account_deletion_providers.dart';
import 'package:dsa_heldenverwaltung/state/settings_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('lokale Löschung merkt das Konto und leert die Geheimnisse', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final root = await Directory.systemTemp.createTemp('account_deletion_');
    final settings = await HiveSettingsRepository.create(
      storagePath: root.path,
    );
    addTearDown(() async {
      BestaetigteAbmeldung.vergiss();
      await settings.close();
      await root.delete(recursive: true);
    });
    final current = settings.load();
    await settings.save(
      current.copyWith(
        avatarApiConfig: current.avatarApiConfig.copyWith(apiKey: 'key'),
        catalogContentPassword: 'geheim',
      ),
    );
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);

    await container.read(accountLocalDataDeletionProvider)('user-1');

    expect(settings.load().avatarApiConfig.apiKey, isEmpty);
    expect(settings.load().catalogContentPassword, isNull);
    expect(BestaetigteAbmeldung.loese('user-1'), isTrue);
  });
}
