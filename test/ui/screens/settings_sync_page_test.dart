import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/catalog/house_rule_pack.dart';
import 'package:dsa_heldenverwaltung/data/app_storage_paths.dart';
import 'package:dsa_heldenverwaltung/data/account_deletion_gateway.dart';
import 'package:dsa_heldenverwaltung/data/auth_service.dart';
import 'package:dsa_heldenverwaltung/data/hive_settings_repository.dart';
import 'package:dsa_heldenverwaltung/domain/app_settings.dart';
import 'package:dsa_heldenverwaltung/domain/sync_models.dart';
import 'package:dsa_heldenverwaltung/domain/sync_object_diff.dart';
import 'package:dsa_heldenverwaltung/state/auth_providers.dart';
import 'package:dsa_heldenverwaltung/state/account_deletion_controller.dart';
import 'package:dsa_heldenverwaltung/state/account_deletion_providers.dart';
import 'package:dsa_heldenverwaltung/state/catalog_providers.dart';
import 'package:dsa_heldenverwaltung/state/settings_providers.dart';
import 'package:dsa_heldenverwaltung/state/sync_providers.dart';
import 'package:dsa_heldenverwaltung/ui/screens/settings_screen.dart';

void main() {
  testWidgets('settings expose account sync status and manual sync', (
    tester,
  ) async {
    final settings = _FakeSettingsRepository();
    final sync = _FakeSyncController(
      const SyncStatusSnapshot(
        accountId: 'user-1',
        email: 'alrik@example.test',
        isSyncing: false,
        openConflicts: <SyncConflict>[],
      ),
    );
    addTearDown(settings.close);
    addTearDown(sync.close);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildApp(settings: settings, sync: sync));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('settings-menu-accountSync')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Konto & Sync'), findsWidgets);
    expect(find.text('alrik@example.test'), findsOneWidget);
    expect(find.text('Letzter Sync: Noch nie'), findsOneWidget);

    await tester.tap(find.text('Jetzt synchronisieren'));
    await tester.pumpAndSettle();

    expect(sync.syncCalls, 1);
  });

  testWidgets('settings zeigen Konflikte als Vergleichstabelle', (
    tester,
  ) async {
    final settings = _FakeSettingsRepository();
    final sync = _FakeSyncController(
      SyncStatusSnapshot(
        accountId: 'user-1',
        email: 'alrik@example.test',
        openConflicts: <SyncConflict>[
          SyncConflict(
            id: 'hero-h-1',
            objectType: SyncObjectType.hero,
            objectId: 'h-1',
            title: 'Held: Alrik',
            localSummary: 'Alrik lokal',
            remoteSummary: 'Alrik online',
            detectedAt: DateTime.utc(2026),
            localApTotal: 1100,
            remoteApTotal: 1200,
          ),
        ],
      ),
      diffs: <String, SyncObjectDiff>{
        'hero-h-1': const SyncObjectDiff(
          entries: <SyncDiffEntry>[
            SyncDiffEntry(
              path: <String>['apTotal'],
              kind: SyncDiffKind.changed,
              localValue: 1100,
              remoteValue: 1200,
            ),
          ],
        ),
      },
    );
    addTearDown(settings.close);
    addTearDown(sync.close);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildApp(settings: settings, sync: sync));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('settings-menu-accountSync')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Feld'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Lokal'), findsOneWidget);
    expect(find.text('AP gesamt'), findsOneWidget);
    expect(find.text('Unterschiede anzeigen (1)'), findsOneWidget);

    await tester.ensureVisible(find.text('Unterschiede anzeigen (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unterschiede anzeigen (1)'));
    await tester.pumpAndSettle();

    // "AP gesamt" steht jetzt als Zusammenfassung und als Diff-Zeile da.
    expect(find.text('AP gesamt'), findsNWidgets(2));
    expect(find.text('1200'), findsNWidgets(2));
    expect(find.text('1100'), findsNWidgets(2));
  });

  testWidgets('unbestätigtes Konto kann Verifikationsmail erneut senden', (
    tester,
  ) async {
    final settings = _FakeSettingsRepository();
    final sync = _FakeSyncController(
      const SyncStatusSnapshot(accountId: 'user-1'),
    );
    final auth = _FakeAuthService();
    addTearDown(settings.close);
    addTearDown(sync.close);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildApp(settings: settings, sync: sync, authService: auth),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('settings-menu-accountSync')),
    );
    await tester.pumpAndSettle();

    expect(find.text('E-Mail noch nicht bestätigt'), findsOneWidget);
    await tester.tap(find.text('Bestätigungs-E-Mail erneut senden'));
    await tester.pumpAndSettle();

    expect(auth.verificationCalls, 1);
    expect(
      find.textContaining('Bestätigungs-E-Mail wurde gesendet'),
      findsOneWidget,
    );
  });

  testWidgets('Kontolöschung verlangt Passwort und bestätigt lokale Daten', (
    tester,
  ) async {
    final settings = _FakeSettingsRepository();
    final sync = _FakeSyncController(
      const SyncStatusSnapshot(accountId: 'user-1'),
    );
    final auth = _FakeAuthService();
    final calls = <String>[];
    final controller = AccountDeletionController(
      reauthenticate: (password) async => calls.add('reauth:$password'),
      gateway: _FakeDeletionGateway(() async => calls.add('cloud')),
      currentUid: () => 'user-1',
      deleteLocalData: (uid) async => calls.add('local:$uid'),
      signOut: () async => calls.add('signout'),
    );
    addTearDown(settings.close);
    addTearDown(sync.close);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildApp(
        settings: settings,
        sync: sync,
        authService: auth,
        deletionController: controller,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('settings-menu-accountSync')),
    );
    await tester.pumpAndSettle();
    final deleteButton = find.byKey(
      const ValueKey<String>('account-delete-button'),
    );
    await tester.scrollUntilVisible(
      deleteButton,
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    expect(find.text('Konto endgültig löschen?'), findsOneWidget);
    expect(find.textContaining('GitHub-Feedback'), findsOneWidget);
    final confirm = find.byKey(
      const ValueKey<String>('account-delete-confirm-button'),
    );
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey<String>('account-delete-password')),
      'geheim',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('account-delete-local-data')),
    );
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(calls, ['reauth:geheim', 'cloud', 'local:user-1', 'signout']);
    expect(abgeschlosseneKontoloeschung.value?.localDataDeleted, isTrue);
    abgeschlosseneKontoloeschung.value = null;
  });
}

Widget _buildApp({
  required _FakeSettingsRepository settings,
  required _FakeSyncController sync,
  AuthService? authService,
  AccountDeletionController? deletionController,
}) {
  return ProviderScope(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(settings),
      syncControllerProvider.overrideWithValue(sync),
      authServiceProvider.overrideWithValue(authService),
      if (deletionController != null)
        accountDeletionControllerProvider.overrideWithValue(deletionController),
      authUserProvider.overrideWith(
        (ref) => authService == null
            ? const Stream.empty()
            : Stream.value(authService.currentUser),
      ),
      heroStorageLocationProvider.overrideWith(
        (ref) async => const HeroStorageLocation(
          defaultPath: '/default',
          effectivePath: '/heroes',
          customPathSupported: true,
          usesCustomPath: false,
        ),
      ),
      settingsStoragePathProvider.overrideWith((ref) async => '/settings'),
      houseRulePackCatalogProvider.overrideWith(
        (ref) async => const HouseRulePackCatalog(),
      ),
      houseRuleIssueSnapshotProvider.overrideWith(
        (ref) async => const <HouseRulePackIssue>[],
      ),
    ],
    child: const MaterialApp(home: SettingsScreen()),
  );
}

class _FakeDeletionGateway implements AccountDeletionGateway {
  const _FakeDeletionGateway(this.callback);

  final Future<void> Function() callback;

  @override
  Future<void> deleteAccount() => callback();
}

class _FakeAuthService implements AuthService {
  int verificationCalls = 0;

  @override
  AuthUser? get currentUser =>
      const AuthUser(uid: 'user-1', email: 'alrik@example.test');

  @override
  Future<void> sendEmailVerification() async {
    verificationCalls++;
  }

  @override
  Future<AuthUser?> reloadCurrentUser() async => currentUser;

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> reauthenticateWithPassword(String password) async {}

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<void> signOut() async {}

  @override
  Stream<AuthUser?> watchUser() => Stream.value(currentUser);
}

class _FakeSyncController extends AppSyncController {
  _FakeSyncController(
    SyncStatusSnapshot initial, {
    this._diffs = const <String, SyncObjectDiff>{},
  }) : _current = initial;

  final StreamController<SyncStatusSnapshot> _controller =
      StreamController<SyncStatusSnapshot>.broadcast();
  final Map<String, SyncObjectDiff> _diffs;
  SyncStatusSnapshot _current;
  int syncCalls = 0;

  @override
  SyncStatusSnapshot get currentStatus => _current;

  @override
  Stream<SyncStatusSnapshot> watchStatus() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<void> syncNow() async {
    syncCalls++;
    _current = _current.copyWith(lastSuccessfulSync: DateTime.utc(2026));
    _controller.add(_current);
  }

  @override
  Future<void> resolveConflict(
    String conflictId,
    SyncResolutionChoice resolution,
  ) async {}

  @override
  SyncObjectDiff? conflictDiff(String conflictId) => _diffs[conflictId];

  Future<void> close() => _controller.close();
}

class _FakeSettingsRepository implements HiveSettingsRepository {
  _FakeSettingsRepository() : _settings = const AppSettings();

  final StreamController<AppSettings> _controller =
      StreamController<AppSettings>.broadcast();
  AppSettings _settings;

  @override
  Future<void> close() async {
    await _controller.close();
  }

  @override
  AppSettings load() {
    return _settings;
  }

  @override
  Future<void> save(AppSettings settings) async {
    _settings = settings;
    _controller.add(settings);
  }

  @override
  Stream<AppSettings> watch() {
    return _controller.stream;
  }

  @override
  Future<void> attachUser(String uid, {Object? remote, Object? cipher}) async {}

  @override
  Future<void> detachUser() async {}

  @override
  bool get isAttached => false;

  @override
  String? get attachedUid => null;
}
