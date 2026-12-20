import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

/// Guarda en memoria la última respuesta válida. Si la red falla, devuelve ese
/// dato marcado como desactualizado. Solo se guarda el clima: nunca la clave.
class CachedWeatherRepository implements WeatherRepository {
  CachedWeatherRepository({required this._source});

  final WeatherRepository _source;
  Weather? _last;

  @override
  Future<Weather> fetchCurrentWeather() async {
    try {
      final weather = await _source.fetchCurrentWeather();
      _last = weather;
      return weather;
    } on WeatherException catch (error) {
      final last = _last;
      final transient =
          error.reason == WeatherFailureReason.network ||
          error.reason == WeatherFailureReason.timeout ||
          error.reason == WeatherFailureReason.server;
      if (last != null && transient) return last.asStale();
      rethrow;
    }
  }
}
