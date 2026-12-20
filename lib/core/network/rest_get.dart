import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

/// GET que devuelve un JSON (objeto) con timeout, un reintento acotado y
/// errores traducidos a [WeatherException]. Lo usan las fuentes de los retos.
Future<Map<String, dynamic>> restGetJson(
  http.Client client,
  Uri uri, {
  Map<String, String> headers = const {},
  Duration timeout = const Duration(seconds: 8),
  int maxRetries = 1,
  Duration retryDelay = const Duration(milliseconds: 400),
}) async {
  for (var attempt = 0; ; attempt++) {
    try {
      return await _getOnce(client, uri, headers, timeout);
    } on WeatherException catch (error) {
      final retriable =
          error.reason == WeatherFailureReason.network ||
          error.reason == WeatherFailureReason.timeout ||
          error.reason == WeatherFailureReason.server;
      if (!retriable || attempt >= maxRetries) rethrow;
      if (retryDelay > Duration.zero) await Future<void>.delayed(retryDelay);
    }
  }
}

Future<Map<String, dynamic>> _getOnce(
  http.Client client,
  Uri uri,
  Map<String, String> headers,
  Duration timeout,
) async {
  try {
    final response = await client
        .get(uri, headers: {'Accept': 'application/json', ...headers})
        .timeout(timeout);

    final status = response.statusCode;
    if (status < 200 || status >= 300) throw _statusError(status);

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        WeatherMessages.invalidResponse,
      );
    }
    return decoded;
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
