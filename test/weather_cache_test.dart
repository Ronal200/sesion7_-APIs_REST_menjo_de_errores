import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/cached_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

import 'helpers/fake_weather_repository.dart';

final Weather _weather = Weather(
  city: 'Cusco',
  temperatureC: 17.8,
  windSpeedKmh: 1.4,
  weatherCode: 51,
  condition: 'Llovizna',
  observedAt: DateTime(2026, 11, 30, 9, 30),
);

const _networkError = WeatherException(
  WeatherFailureReason.network,
  WeatherMessages.network,
);

void main() {
  group('CachedWeatherRepository', () {
    test('devuelve el último dato marcado como desactualizado sin red', () async {
      final source = FakeWeatherRepository(result: _weather);
      final repository = CachedWeatherRepository(source: source);

      final fresh = await repository.fetchCurrentWeather();
      expect(fresh.isStale, isFalse);

      source.error = _networkError;
      final stale = await repository.fetchCurrentWeather();
      expect(stale.isStale, isTrue);
      expect(stale.temperatureC, _weather.temperatureC);
    });

    test('sin dato guardado propaga el error de red', () async {
      final source = FakeWeatherRepository(error: _networkError);
      final repository = CachedWeatherRepository(source: source);

      await expectLater(
        repository.fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>().having(
            (error) => error.reason,
            'reason',
            WeatherFailureReason.network,
          ),
        ),
      );
    });

    test('no oculta un error de credencial con el dato guardado', () async {
      final source = FakeWeatherRepository(result: _weather);
      final repository = CachedWeatherRepository(source: source);
      await repository.fetchCurrentWeather();

      source.error = const WeatherException(
        WeatherFailureReason.unauthorized,
        WeatherMessages.unauthorized,
      );
      await expectLater(
        repository.fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>().having(
            (error) => error.reason,
            'reason',
            WeatherFailureReason.unauthorized,
          ),
        ),
      );
    });
  });

  testWidgets('la tarjeta marca el dato como desactualizado', (tester) async {
    final repository = FakeWeatherRepository(result: _weather.asStale());
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<WeatherBloc>(
          create: (_) => WeatherBloc(repository: repository),
          child: const Scaffold(body: WeatherCard()),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('weather_refresh')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('weather_stale_label')), findsOneWidget);
    expect(find.byKey(const Key('weather_stale_retry')), findsOneWidget);
  });
}
