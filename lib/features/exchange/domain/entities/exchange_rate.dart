import 'package:equatable/equatable.dart';

/// Tipo de cambio de una moneda base a una moneda destino.
class ExchangeRate extends Equatable {
  const ExchangeRate({
    required this.base,
    required this.target,
    required this.rate,
    required this.updatedAt,
  });

  final String base;
  final String target;
  final double rate;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [base, target, rate, updatedAt];
}
