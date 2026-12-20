import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

const _json = {
  'current': {
    'time': '2026-11-30T09:30',
    'temperature_2m': 17.8,
    'wind_speed_10m': 1.4,
    'weather_code': 51,
  },
};

OpenMeteoWeatherRepository _repository(MockClient client, {int retries = 1}) {
  return OpenMeteoWeatherRepository(
    client: client,
    endpoint: Uri.parse('https://example.test/v1/forecast?latitude=-13.5'),
    timeout: const Duration(milliseconds: 120),
    maxRetries: retries,
    retryDelay: Duration.zero,
  );
}

void main() {
  group('OpenMeteoWeatherRepository', () {
    test('decodifica una respuesta correcta', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode(_json), 200),
      );
      final weather = await _repository(client).fetchCurrentWeather();

      expect(weather.city, 'Cusco');
      expect(weather.temperatureC, 17.8);
      expect(weather.windSpeedKmh, 1.4);
      expect(weather.weatherCode, 51);
      expect(weather.condition, 'Llovizna');
    });

    test('reintenta un 500 y luego falla con error de servidor', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('error', 500);
      });

      await expectLater(
        _repository(client).fetchCurrentWeather(),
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

    test('no reintenta un 401', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('no autorizado', 401);
      });

      await expectLater(
        _repository(client).fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>().having(
            (error) => error.reason,
            'reason',
            WeatherFailureReason.unauthorized,
          ),
        ),
      );
      expect(calls, 1);
    });

    test('traduce un JSON inválido', () async {
      final client = MockClient(
        (_) async => http.Response('{"current": {}}', 200),
      );
      await expectLater(
        _repository(client).fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>().having(
            (error) => error.reason,
            'reason',
            WeatherFailureReason.invalidResponse,
          ),
        ),
      );
    });

    test('traduce un tiempo agotado', () async {
      final client = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        return http.Response(jsonEncode(_json), 200);
      });
      await expectLater(
        _repository(client, retries: 0).fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>().having(
            (error) => error.reason,
            'reason',
            WeatherFailureReason.timeout,
          ),
        ),
      );
    });

    test('traduce una falla de red', () async {
      final client = MockClient((_) async {
        throw http.ClientException('sin red');
      });
      await expectLater(
        _repository(client, retries: 0).fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>().having(
            (error) => error.reason,
            'reason',
            WeatherFailureReason.network,
          ),
        ),
      );
    });
  });
}
