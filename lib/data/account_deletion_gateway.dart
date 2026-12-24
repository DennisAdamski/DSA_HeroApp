import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Fehler einer serverseitigen Kontolöschung mit stabilem Maschinencode.
class AccountDeletionException implements Exception {
  /// Erstellt einen Löschfehler aus API-Code und optionalem HTTP-Status.
  const AccountDeletionException(this.code, {this.statusCode});

  /// Stabiler Fehlercode der Lösch-API.
  final String code;

  /// Zugehöriger HTTP-Status, sofern eine Antwort empfangen wurde.
  final int? statusCode;

  @override
  String toString() => 'AccountDeletionException($code, $statusCode)';
}

/// Abstrakte Grenze für die endgültige Löschung des Cloud-Kontos.
abstract interface class AccountDeletionGateway {
  /// Löscht alle serverseitigen Kontodaten und anschließend das Auth-Konto.
  Future<void> deleteAccount();
}

/// Ruft die authentifizierte Firebase-Function zur Kontolöschung auf.
class HttpAccountDeletionGateway implements AccountDeletionGateway {
  /// Erstellt das Gateway mit injizierbaren Tokenquellen und HTTP-Client.
  HttpAccountDeletionGateway({
    required this.endpoint,
    required this.idTokenProvider,
    required this.appCheckTokenProvider,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 30),
  }) : _httpClient = httpClient ?? http.Client();

  /// Basis-URL der jeweiligen Test- oder Produktions-Function.
  final Uri endpoint;

  /// Liefert unmittelbar vor der Anfrage ein frisches Firebase-ID-Token.
  final Future<String?> Function() idTokenProvider;

  /// Liefert App Check, sofern die Plattform einen Provider unterstützt.
  final Future<String?> Function() appCheckTokenProvider;

  /// Maximale Wartezeit; ein Timeout wird nie automatisch wiederholt.
  final Duration timeout;

  final http.Client _httpClient;

  @override
  Future<void> deleteAccount() async {
    final idToken = (await idTokenProvider())?.trim();
    if (idToken == null || idToken.isEmpty) {
      throw const AccountDeletionException('AUTH_REQUIRED');
    }

    final headers = <String, String>{
      'authorization': 'Bearer $idToken',
      'content-type': 'application/json',
    };
    final appCheckToken = (await appCheckTokenProvider())?.trim();
    if (appCheckToken != null && appCheckToken.isNotEmpty) {
      headers['x-firebase-appcheck'] = appCheckToken;
    }

    final accountUri = endpoint.replace(
      path: '${endpoint.path.replaceFirst(RegExp(r'/$'), '')}/account',
    );
    try {
      final response = await _httpClient
          .post(accountUri, headers: headers, body: '{}')
          .timeout(timeout);
      if (response.statusCode == 204) {
        return;
      }
      throw AccountDeletionException(
        _readErrorCode(response.body),
        statusCode: response.statusCode,
      );
    } on AccountDeletionException {
      rethrow;
    } on TimeoutException {
      throw const AccountDeletionException('NETWORK_ERROR');
    } on http.ClientException {
      throw const AccountDeletionException('NETWORK_ERROR');
    }
  }

  // API-Details bleiben verborgen; die UI arbeitet nur mit stabilen Codes.
  String _readErrorCode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final code = decoded['code'];
        if (code is String && code.trim().isNotEmpty) {
          return code;
        }
      }
    } on FormatException {
      // Nicht vertrauenswürdige Serverantwort wird auf einen neutralen Code abgebildet.
    }
    return 'DELETE_FAILED';
  }
}
