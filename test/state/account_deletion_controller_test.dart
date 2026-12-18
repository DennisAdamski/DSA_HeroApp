import 'package:flutter_test/flutter_test.dart';

import 'package:dsa_heldenverwaltung/data/account_deletion_gateway.dart';
import 'package:dsa_heldenverwaltung/state/account_deletion_controller.dart';

void main() {
  test('loescht nach Reauth Cloud, lokale Daten und meldet ab', () async {
    final calls = <String>[];
    final controller = AccountDeletionController(
      reauthenticate: (password) async => calls.add('reauth:$password'),
      gateway: _FakeGateway(() async => calls.add('cloud')),
      currentUid: () => 'uid-1',
      deleteLocalData: (uid) async => calls.add('local:$uid'),
      signOut: () async => calls.add('signout'),
    );

    final result = await controller.deleteAccount(
      password: 'geheim',
      deleteLocalData: true,
    );

    expect(calls, ['reauth:geheim', 'cloud', 'local:uid-1', 'signout']);
    expect(result.localDataDeleted, isTrue);
    expect(result.localCleanupError, isNull);
    expect(result.signOutError, isNull);
  });

  test('Reauth-Fehler verhindert jede Loeschung', () async {
    var cloudCalled = false;
    var localCalled = false;
    var signOutCalled = false;
    final controller = AccountDeletionController(
      reauthenticate: (_) async => throw StateError('falsches Passwort'),
      gateway: _FakeGateway(() async => cloudCalled = true),
      currentUid: () => 'uid-1',
      deleteLocalData: (_) async => localCalled = true,
      signOut: () async => signOutCalled = true,
    );

    await expectLater(
      controller.deleteAccount(password: 'falsch', deleteLocalData: true),
      throwsStateError,
    );
    expect(cloudCalled, isFalse);
    expect(localCalled, isFalse);
    expect(signOutCalled, isFalse);
  });

  test('Cloud-Fehler behaelt lokale Daten und Sitzung', () async {
    var localCalled = false;
    var signOutCalled = false;
    final controller = AccountDeletionController(
      reauthenticate: (_) async {},
      gateway: _FakeGateway(
        () async => throw const AccountDeletionException('DELETE_FAILED'),
      ),
      currentUid: () => 'uid-1',
      deleteLocalData: (_) async => localCalled = true,
      signOut: () async => signOutCalled = true,
    );

    await expectLater(
      controller.deleteAccount(password: 'geheim', deleteLocalData: true),
      throwsA(isA<AccountDeletionException>()),
    );
    expect(localCalled, isFalse);
    expect(signOutCalled, isFalse);
  });

  test(
    'lokaler Fehler verhindert Abmeldung nach Cloud-Loeschung nicht',
    () async {
      final localError = StateError('Datei gesperrt');
      var signOutCalled = false;
      final controller = AccountDeletionController(
        reauthenticate: (_) async {},
        gateway: _FakeGateway(() async {}),
        currentUid: () => 'uid-1',
        deleteLocalData: (_) async => throw localError,
        signOut: () async => signOutCalled = true,
      );

      final result = await controller.deleteAccount(
        password: 'geheim',
        deleteLocalData: true,
      );

      expect(result.localDataDeleted, isFalse);
      expect(result.localCleanupError, same(localError));
      expect(signOutCalled, isTrue);
    },
  );

  test('ueberspringt lokale Daten ohne ausdrueckliche Auswahl', () async {
    var localCalled = false;
    final controller = AccountDeletionController(
      reauthenticate: (_) async {},
      gateway: _FakeGateway(() async {}),
      currentUid: () => 'uid-1',
      deleteLocalData: (_) async => localCalled = true,
      signOut: () async {},
    );

    final result = await controller.deleteAccount(
      password: 'geheim',
      deleteLocalData: false,
    );

    expect(localCalled, isFalse);
    expect(result.localDataDeleted, isFalse);
    expect(result.localCleanupError, isNull);
  });
}

class _FakeGateway implements AccountDeletionGateway {
  const _FakeGateway(this.callback);

  final Future<void> Function() callback;

  @override
  Future<void> deleteAccount() => callback();
}
