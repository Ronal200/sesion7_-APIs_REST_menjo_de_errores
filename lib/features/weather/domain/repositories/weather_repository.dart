import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

/// Contrato del servicio de clima.
abstract interface class WeatherRepository {
  Future<Weather> fetchCurrentWeather();
}

