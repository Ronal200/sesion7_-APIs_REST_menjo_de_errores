import 'package:equatable/equatable.dart';

/// Cuenta asociada a la clave del servicio autenticado.
class ServiceAccount extends Equatable {
  const ServiceAccount({required this.login});

  final String login;

  @override
  List<Object?> get props => [login];
}
