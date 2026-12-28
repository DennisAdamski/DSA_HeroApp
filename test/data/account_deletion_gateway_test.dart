import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:dsa_heldenverwaltung/data/account_deletion_gateway.dart';

void main() {
  const endpoint = 'https://example.invalid/accountDeletionApi';

  test('sendet ID- und vorhandenen App-Check-Token an /account', () async {
    late http.Request captured;
    final gateway = HttpAccountDeletionGateway(
      endpoint: Uri.parse(endpoint),
      idTokenProvider: () async => 'id-token',
      appCheckTokenProvider: () async => 'app-check-token',
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response('', 204);
      }),
    );

    await gateway.deleteAccount();

    expect(captured.method, 'POST');
    expect(captured.url.toString(), '$endpoint/account');
    expect(captured.headers['authorization'], 'Bearer id-token');
    expect(captured.headers['x-firebase-appcheck'], 'app-check-token');
  });

  test('laesst fehlenden App-Check-Token fuer Windows weg', () async {
    late http.Request captured;
    final gateway = HttpAccountDeletionGateway(
      endpoint: Uri.parse(endpoint),
      idTokenProvider: () async => 'id-token',
      appCheckTokenProvider: () async => null,
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response('', 204);
      }),
    );

    await gateway.deleteAccount();

    expect(captured.headers, isNot(contains('x-firebase-appcheck')));
  });

  test('bricht ohne ID-Token vor dem Netzwerkzugriff ab', () async {
    var requests = 0;
    final gateway = HttpAccountDeletionGateway(
      endpoint: Uri.parse(endpoint),
      idTokenProvider: () async => null,
      appCheckTokenProvider: () async => null,
      httpClient: MockClient((_) async {
        requests += 1;
        return http.Response('', 204);
      }),
    );

    await expectLater(
      gateway.deleteAccount(),
      throwsA(
        isA<AccountDeletionException>().having(
          (error) => error.code,
          'code',
          'AUTH_REQUIRED',
        ),
      ),
    );
    expect(requests, 0);
  });

  test('uebernimmt stabilen Fehlercode der Function', () async {
    final gateway = HttpAccountDeletionGateway(
      endpoint: Uri.parse(endpoint),
      idTokenProvider: () async => 'id-token',
      appCheckTokenProvider: () async => null,
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode(<String, String>{'code': 'REAUTH_REQUIRED'}),
          401,
        ),
      ),
    );

    await expectLater(
      gateway.deleteAccount(),
      throwsA(
        isA<AccountDeletionException>()
            .having((error) => error.code, 'code', 'REAUTH_REQUIRED')
            .having((error) => error.statusCode, 'statusCode', 401),
      ),
    );
  });
}
