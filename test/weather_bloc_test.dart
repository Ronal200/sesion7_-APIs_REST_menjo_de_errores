import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

import 'helpers/fake_weather_repository.dart';

final Weather _weather = Weather(
  city: 'Cusco',
  temperatureC: 17.8,
  windSpeedKmh: 1.4,
  weatherCode: 51,
  condition: 'Llovizna',
  observedAt: DateTime(2026, 11, 30, 9, 30),
);

void main() {
  group('WeatherBloc', () {
    blocTest<WeatherBloc, WeatherState>(
      'consulta y emite carga y clima',
      build: () =>
          WeatherBloc(repository: FakeWeatherRepository(result: _weather)),
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [const WeatherLoading(), WeatherReady(_weather)],
    );

    blocTest<WeatherBloc, WeatherState>(
      'emite error traducido cuando el servicio falla',
      build: () => WeatherBloc(
        repository: FakeWeatherRepository(
          error: const WeatherException(
            WeatherFailureReason.timeout,
            WeatherMessages.timeout,
          ),
        ),
      ),
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [
        const WeatherLoading(),
        const WeatherFailure(
          WeatherMessages.timeout,
          WeatherFailureReason.timeout,
        ),
      ],
    );
  });
}
