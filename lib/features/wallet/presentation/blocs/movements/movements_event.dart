
import 'package:equatable/equatable.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';


/// Intenciones que la interfaz puede enviar al MovementsBloc.
sealed class MovementsEvent extends Equatable {
  const MovementsEvent();

  @override
  List<Object?> get props => const [];
}

/// Pide la carga inicial del resumen.
final class MovementsStarted extends MovementsEvent {
  const MovementsStarted();
}

/// Pide registrar un movimiento nuevo.
///
/// Reto 1: con [optimistic] la lista se actualiza antes de confirmar.
final class MovementAdded extends MovementsEvent {
  const MovementAdded(this.movement, {this.optimistic = false});

  final Movement movement;
  final bool optimistic;

  @override
  List<Object?> get props => [movement, optimistic];
}

/// Pide reemplazar un movimiento existente por su versión editada.
final class MovementUpdated extends MovementsEvent {
  const MovementUpdated(this.movement, {this.optimistic = false});

  final Movement movement;
  final bool optimistic;

  @override
  List<Object?> get props => [movement, optimistic];
}

/// Pide eliminar definitivamente el movimiento con [movementId].
final class MovementRemoved extends MovementsEvent {
  const MovementRemoved(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Reto 3: pide mover el movimiento a la papelera (borrado lógico).
final class MovementTrashed extends MovementsEvent {
  const MovementTrashed(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Pide vaciar el historial de movimientos.
final class MovementsCleared extends MovementsEvent {
  const MovementsCleared();
}

/// Pide cambiar el filtro de la lista por tipo de movimiento.
final class MovementsFilterChanged extends MovementsEvent {
  const MovementsFilterChanged(this.filter);

  final MovementFilter filter;

  @override
  List<Object?> get props => [filter];
}

/// Reto 2: pide cambiar el texto de búsqueda (título o categoría).
final class MovementsSearchChanged extends MovementsEvent {
  const MovementsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Evento interno: informa que el repositorio emitió un nuevo resumen.
final class MovementsSummaryReceived extends MovementsEvent {
  const MovementsSummaryReceived(this.summary);

  final WalletSummary summary;

  @override
  List<Object?> get props => [summary];
}

/// Evento interno: informa que ocurrió un error en el stream.
final class MovementsSummaryFailed extends MovementsEvent {
  const MovementsSummaryFailed();
}
