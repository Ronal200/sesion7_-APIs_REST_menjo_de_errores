import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

/// Traduce el JSON de ExchangeRate-API a [ExchangeRate].
abstract final class ExchangeRateMapper {
  static ExchangeRate fromJson(Map<String, dynamic> json) {
    final rates = json['rates'];
    if (json['result'] != 'success' || rates is! Map<String, dynamic>) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        WeatherMessages.invalidResponse,
      );
    }
    final pen = rates['PEN'];
    if (pen is! num) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        WeatherMessages.invalidResponse,
      );
    }
    final unix = json['time_last_update_unix'];
    final updatedAt = unix is num
        ? DateTime.fromMillisecondsSinceEpoch(
            unix.toInt() * 1000,
            isUtc: true,
          ).toLocal()
        : DateTime.now();
    return ExchangeRate(
      base: 'USD',
      target: 'PEN',
      rate: pen.toDouble(),
      updatedAt: updatedAt,
    );
  }
}
