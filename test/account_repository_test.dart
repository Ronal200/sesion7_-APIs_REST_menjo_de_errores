import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/account/data/repositories/github_account_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

GithubAccountRepository _repository(MockClient client) {
  return GithubAccountRepository(
    client: client,
    endpoint: Uri.parse('https://example.test/user'),
    token: 'clave-de-prueba',
    timeout: const Duration(milliseconds: 120),
    maxRetries: 1,
    retryDelay: Duration.zero,
  );
}

Matcher _failsWith(WeatherFailureReason reason) => throwsA(
  isA<WeatherException>().having((error) => error.reason, 'reason', reason),
);

void main() {
  group('GithubAccountRepository', () {
    test('envía Authorization: Bearer y decodifica la cuenta', () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer clave-de-prueba');
        return http.Response(jsonEncode({'login': 'ronal'}), 200);
      });
      final account = await _repository(client).fetchAccount();
      expect(account.login, 'ronal');
    });

    test('401 da un mensaje específico y no se reintenta', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('{"message":"Bad credentials"}', 401);
      });
      await expectLater(
        _repository(client).fetchAccount(),
        _failsWith(WeatherFailureReason.unauthorized),
      );
      expect(calls, 1);
    });

    test('403 da un mensaje específico distinto del 401', () async {
      final client = MockClient((_) async => http.Response('prohibido', 403));
      await expectLater(
        _repository(client).fetchAccount(),
        _failsWith(WeatherFailureReason.forbidden),
      );
      expect(WeatherMessages.forbidden, isNot(WeatherMessages.unauthorized));
    });

    test('traduce un JSON sin el campo login', () async {
      final client = MockClient((_) async => http.Response('{}', 200));
      await expectLater(
        _repository(client).fetchAccount(),
        _failsWith(WeatherFailureReason.invalidResponse),
      );
    });
  });
}
