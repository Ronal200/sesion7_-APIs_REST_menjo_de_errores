import 'package:equatable/equatable.dart';

/// Clima actual de una ciudad, ya normalizado para el dominio.
class Weather extends Equatable {
  const Weather({
    required this.city,
    required this.temperatureC,
    required this.windSpeedKmh,
    required this.weatherCode,
    required this.condition,
    required this.observedAt,
    this.isStale = false,
  });

  final String city;
  final double temperatureC;
  final double windSpeedKmh;
  final int weatherCode;
  final String condition;
  final DateTime observedAt;

  /// `true` cuando es el último dato guardado y no uno recién consultado.
  final bool isStale;

  /// Copia de este clima marcada como «desactualizada».
  Weather asStale() => Weather(
    city: city,
    temperatureC: temperatureC,
    windSpeedKmh: windSpeedKmh,
    weatherCode: weatherCode,
    condition: condition,
    observedAt: observedAt,
    isStale: true,
  );

  @override
  List<Object?> get props => [
    city,
    temperatureC,
    windSpeedKmh,
    weatherCode,
    condition,
    observedAt,
    isStale,
  ];
}
