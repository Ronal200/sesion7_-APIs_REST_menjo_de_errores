import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/features/weather/data/open_meteo_mapper.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

/// Cliente REST de Open-Meteo para el clima actual de Cusco.
///
/// El repositorio concentra la red, los tiempos de espera, los reintentos y la
/// traducción de errores; el bloc solo ve `Weather` o `WeatherException`.
class OpenMeteoWeatherRepository implements WeatherRepository {
  OpenMeteoWeatherRepository({
    http.Client? client,
    Uri? endpoint,
    this.timeout = const Duration(seconds: 8),
    this.maxRetries = 1,
    this.retryDelay = const Duration(milliseconds: 400),
  }) : _client = client ?? http.Client(),
       _endpoint = endpoint ?? _defaultEndpoint();

  final http.Client _client;
  final Uri _endpoint;
  final Duration timeout;
  final int maxRetries;
  final Duration retryDelay;

  static Uri _defaultEndpoint() {
    final base = Uri.parse(ApiConfig.openMeteoBaseUrl);
    return base.replace(
      path: '${base.path}/v1/forecast',
      queryParameters: {
        'latitude': ApiConfig.cuscoLatitude.toString(),
        'longitude': ApiConfig.cuscoLongitude.toString(),
        'current':
            'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
        'timezone': 'America/Lima',
      },
    );
  }

  @override
  Future<Weather> fetchCurrentWeather() async {
    Object? lastError;
    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await _fetchOnce();
      } on WeatherException catch (error) {
        lastError = error;
        final retriable =
            error.reason == WeatherFailureReason.network ||
            error.reason == WeatherFailureReason.timeout ||
            error.reason == WeatherFailureReason.server;
        if (!retriable || attempt == maxRetries) rethrow;
        if (retryDelay > Duration.zero) await Future<void>.delayed(retryDelay);
      }
    }
    throw lastError!;
  }

  Future<Weather> _fetchOnce() async {
    try {
      final response = await _client
          .get(
            _endpoint,
            headers: {
              'Accept': 'application/json',
              if (ApiConfig.openMeteoApiKey.isNotEmpty)
                'Authorization': 'Bearer ${ApiConfig.openMeteoApiKey}',
            },
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _statusError(response.statusCode);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const WeatherException(
          WeatherFailureReason.invalidResponse,
          WeatherMessages.invalidResponse,
        );
      }
      return OpenMeteoMapper.fromJson(decoded, city: ApiConfig.cuscoName);
    } on WeatherException {
      rethrow;
    } on TimeoutException {
      throw const WeatherException(
        WeatherFailureReason.timeout,
        WeatherMessages.timeout,
      );
    } on SocketException {
      throw const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );
    } on http.ClientException {
      throw const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );
    } on FormatException {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        WeatherMessages.invalidResponse,
      );
    }
  }

  WeatherException _statusError(int status) {
    if (status == 401) {
      return const WeatherException(
        WeatherFailureReason.unauthorized,
        WeatherMessages.unauthorized,
      );
    }
    if (status == 403) {
      return const WeatherException(
        WeatherFailureReason.forbidden,
        WeatherMessages.forbidden,
      );
    }
    if (status == 404) {
      return const WeatherException(
        WeatherFailureReason.notFound,
        WeatherMessages.notFound,
      );
    }
    if (status >= 500) {
      return const WeatherException(
        WeatherFailureReason.server,
        WeatherMessages.server,
      );
    }
    return WeatherException(
      WeatherFailureReason.unknown,
      '${WeatherMessages.unknown} (HTTP $status)',
    );
  }
}
