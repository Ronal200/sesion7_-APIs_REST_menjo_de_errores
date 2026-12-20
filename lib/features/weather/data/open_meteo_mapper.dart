import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

/// Traduce el JSON de Open-Meteo a la entidad [Weather].
abstract final class OpenMeteoMapper {
  static Weather fromJson(Map<String, dynamic> json, {String city = 'Cusco'}) {
    final current = json['current'];
    if (current is! Map<String, dynamic>) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        WeatherMessages.invalidResponse,
      );
    }
    final temperature = current['temperature_2m'];
    final wind = current['wind_speed_10m'];
    final code = current['weather_code'];
    final time = current['time'];
    if (temperature is! num ||
        wind is! num ||
        code is! num ||
        time is! String) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        WeatherMessages.invalidResponse,
      );
    }
    final observedAt = DateTime.tryParse(time) ?? DateTime.now();
    return Weather(
      city: city,
      temperatureC: temperature.toDouble(),
      windSpeedKmh: wind.toDouble(),
      weatherCode: code.toInt(),
      condition: describeWeatherCode(code.toInt()),
      observedAt: observedAt,
    );
  }

  static String describeWeatherCode(int code) {
    if (code == 0) return 'Despejado';
    if (code >= 1 && code <= 3) return 'Parcialmente nublado';
    if (code == 45 || code == 48) return 'Niebla';
    if (code >= 51 && code <= 57) return 'Llovizna';
    if (code >= 61 && code <= 67) return 'Lluvia';
    if (code >= 71 && code <= 77) return 'Nieve';
    if (code >= 80 && code <= 82) return 'Chubascos';
    if (code >= 95) return 'Tormenta';
    return 'Variable';
  }
}
