import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Filtro de la lista por tipo de movimiento.
enum MovementFilter { all, income, expense }

/// Estados que el MovementsBloc puede emitir.
sealed class MovementsState extends Equatable {
  const MovementsState();

  @override
  List<Object?> get props => const [];
}

/// Estado anterior a la primera carga.
final class MovementsInitial extends MovementsState {
  const MovementsInitial();
}

/// Hay una operación de lectura en curso.
final class MovementsLoading extends MovementsState {
  const MovementsLoading();
}

/// El resumen está disponible para pintarse.
final class MovementsReady extends MovementsState {
  const MovementsReady(
    this.summary, {
    this.isSaving = false,
    this.filter = MovementFilter.all,
    this.query = '',
  });

  final WalletSummary summary;

  /// Hay un guardado en curso: la lista sigue visible.
  final bool isSaving;

  /// Filtro activo de la lista. No altera el resumen ni el saldo.
  final MovementFilter filter;

  /// Reto 2: texto de búsqueda. No altera el resumen ni el saldo.
  final String query;

  /// Movimientos que la lista debe mostrar según [filter] y [query].
  List<Movement> get visibleMovements {
    final needle = query.trim().toLowerCase();

    return summary.movements.where((movement) {
      final matchesType = switch (filter) {
        MovementFilter.all => true,
        MovementFilter.income => movement.isIncome,
        MovementFilter.expense => !movement.isIncome,
      };
      final matchesText =
          needle.isEmpty ||
          movement.title.toLowerCase().contains(needle) ||
          movement.category.toLowerCase().contains(needle);
      return matchesType && matchesText;
    }).toList(growable: false);
  }

  MovementsReady copyWith({
    WalletSummary? summary,
    bool? isSaving,
    MovementFilter? filter,
    String? query,
  }) {
    return MovementsReady(
      summary ?? this.summary,
      isSaving: isSaving ?? this.isSaving,
      filter: filter ?? this.filter,
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [summary, isSaving, filter, query];
}

/// La última operación falló; [message] es apto para mostrarse al usuario.
///
/// [lastReady] conserva el último estado listo conocido. Si es null, el fallo
/// ocurrió sin datos previos y la pantalla muestra la vista de error completa.
final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message, {this.lastReady});

  final String message;
  final MovementsReady? lastReady;

  @override
  List<Object?> get props => [message, lastReady];
}

/// Acceso común al último resumen conocido, esté el bloc listo o en error.
extension MovementsStateX on MovementsState {
  MovementsReady? get lastKnownReady => switch (this) {
    MovementsReady ready => ready,
    MovementsFailure(:final lastReady) => lastReady,
    _ => null,
  };
}
