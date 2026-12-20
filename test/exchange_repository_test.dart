import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/exchange/data/repositories/er_api_exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

const _json = {
  'result': 'success',
  'base_code': 'USD',
  'time_last_update_unix': 1766188800,
  'rates': {'USD': 1, 'PEN': 3.37},
};

ErApiExchangeRateRepository _repository(MockClient client) {
  return ErApiExchangeRateRepository(
    client: client,
    endpoint: Uri.parse('https://example.test/v6/latest/USD'),
    timeout: const Duration(milliseconds: 120),
    maxRetries: 1,
    retryDelay: Duration.zero,
  );
}

void main() {
  group('ErApiExchangeRateRepository', () {
    test('decodifica una respuesta correcta', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode(_json), 200),
      );
      final rate = await _repository(client).fetchUsdToPen();

      expect(rate.base, 'USD');
      expect(rate.target, 'PEN');
      expect(rate.rate, 3.37);
    });

    test('traduce un JSON sin la moneda PEN', () async {
      final client = MockClient(
        (_) async => http.Response('{"result":"success","rates":{}}', 200),
      );
      await expectLater(
        _repository(client).fetchUsdToPen(),
        throwsA(
          isA<WeatherException>().having(
            (error) => error.reason,
            'reason',
            WeatherFailureReason.invalidResponse,
          ),
        ),
      );
    });

    test('reintenta un 500 y luego falla con error de servidor', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('error', 500);
      });
      await expectLater(
        _repository(client).fetchUsdToPen(),
        throwsA(
          isA<WeatherException>().having(
            (error) => error.reason,
            'reason',
            WeatherFailureReason.server,
          ),
        ),
      );
      expect(calls, 2);
    });
  });
}
