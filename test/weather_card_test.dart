import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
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

Future<void> _pumpCard(WidgetTester tester, FakeWeatherRepository repository) {
  return tester.pumpWidget(
    MaterialApp(
      home: BlocProvider<WeatherBloc>(
        create: (_) => WeatherBloc(repository: repository),
        child: const Scaffold(body: WeatherCard()),
      ),
    ),
  );
}

void main() {
  testWidgets('muestra el clima y permite actualizar', (tester) async {
    final repository = FakeWeatherRepository(result: _weather);
    await _pumpCard(tester, repository);

    expect(find.text('Clima en Cusco'), findsOneWidget);
    await tester.tap(find.byKey(const Key('weather_refresh')));
    await tester.pumpAndSettle();

    expect(find.text('17.8 °C'), findsOneWidget);
    expect(find.textContaining('Llovizna'), findsOneWidget);
  });

  testWidgets('muestra error y reintenta', (tester) async {
    final repository = FakeWeatherRepository(
      error: const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      ),
    );
    await _pumpCard(tester, repository);

    await tester.tap(find.byKey(const Key('weather_refresh')));
    await tester.pumpAndSettle();
    expect(find.text(WeatherMessages.network), findsOneWidget);

    repository.error = null;
    repository.result = _weather;
    await tester.tap(find.byKey(const Key('weather_retry')));
    await tester.pumpAndSettle();
    expect(find.text('17.8 °C'), findsOneWidget);
    expect(repository.calls, 2);
  });
}
