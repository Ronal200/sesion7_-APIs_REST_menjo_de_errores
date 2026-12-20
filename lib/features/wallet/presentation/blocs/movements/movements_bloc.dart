
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Bloc que gobierna el resumen de movimientos de Wallet UNSAAC.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({
    required this._repository,
  }) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementsSummaryReceived>(_onSummaryReceived);
    on<MovementsSummaryFailed>(_onSummaryFailed);

    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementTrashed>(_onTrashed);
    on<MovementsCleared>(_onCleared);
    on<MovementsFilterChanged>(_onFilterChanged);
    on<MovementsSearchChanged>(_onSearchChanged);
  }

  final WalletRepository _repository;

  StreamSubscription<WalletSummary>? _movementsSubscription;

  int _generation = 0;

  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';

  static const String addFailureMessage =
      'No se pudo registrar el movimiento.';

  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';

  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';

  static const String trashFailureMessage =
      'No se pudo mover el movimiento a la papelera.';

  static const String clearFailureMessage =
      'No se pudo vaciar el historial.';

  /// Inicia la escucha del repositorio sin mantener abierto
  /// el manejador del evento.

  /// Inicia la escucha del repositorio sin bloquear el evento
  /// mientras se cancela la suscripción anterior.
  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;

    final generation = ++_generation;

    emit(const MovementsLoading());

    // Guardar y liberar la suscripción anterior.
    final previousSubscription = _movementsSubscription;
    _movementsSubscription = null;

    // Solicitar la cancelación sin bloquear el nuevo inicio.
    if (previousSubscription != null) {
      unawaited(previousSubscription.cancel());
    }

    if (emit.isDone || generation != _generation) return;

    // Crear inmediatamente la nueva suscripción.
    _movementsSubscription = _repository.watchSummary().listen(
      (summary) {
        if (!isClosed && generation == _generation) {
          add(MovementsSummaryReceived(summary));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!isClosed && generation == _generation) {
          add(const MovementsSummaryFailed());
        }
      },
    );
  }

  /// Recibe las actualizaciones del repositorio.
  void _onSummaryReceived(
    MovementsSummaryReceived event,
    Emitter<MovementsState> emit,
  ) {
    if (emit.isDone) return;

    final current = state.lastKnownReady;

    emit(
      MovementsReady(
        event.summary,
        filter: current?.filter ?? MovementFilter.all,
        query: current?.query ?? '',
      ),
    );
  }

  /// Gestiona los errores del stream.
  void _onSummaryFailed(
    MovementsSummaryFailed event,
    Emitter<MovementsState> emit,
  ) {
    if (emit.isDone) return;

    emit(
      MovementsFailure(
        loadFailureMessage,
        lastReady: state.lastKnownReady?.copyWith(
          isSaving: false,
        ),
      ),
    );
  }

  /// Registra un movimiento.
  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;

    final current = state.lastKnownReady;

    if (current != null) {
      emit(
        event.optimistic
            ? current.copyWith(
                summary: _appended(current.summary, event.movement),
                isSaving: true,
              )
            : current.copyWith(isSaving: true),
      );
    }

    await _execute(
      emit,
      addFailureMessage,
      () => _repository.addMovement(event.movement),
      rollbackTo: event.optimistic ? current : null,
    );
  }

  /// Actualiza un movimiento.
  Future<void> _onUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;

    final current = state.lastKnownReady;

    if (event.optimistic && current != null) {
      emit(
        current.copyWith(
          summary: _replaced(current.summary, event.movement),
          isSaving: true,
        ),
      );
    }

    await _execute(
      emit,
      updateFailureMessage,
      () => _repository.updateMovement(event.movement),
      rollbackTo: event.optimistic ? current : null,
    );
  }

  /// Elimina definitivamente un movimiento.
  Future<void> _onRemoved(
    MovementRemoved event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(
      emit,
      removeFailureMessage,
      () => _repository.removeMovement(event.movementId),
    );
  }

  /// Mueve un movimiento a la papelera.
  Future<void> _onTrashed(
    MovementTrashed event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(
      emit,
      trashFailureMessage,
      () => _repository.softDelete(event.movementId),
    );
  }

  /// Vacía el historial.
  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(
      emit,
      clearFailureMessage,
      _repository.clearMovements,
    );
  }

  /// Cambia el filtro.
  void _onFilterChanged(
    MovementsFilterChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state.lastKnownReady;

    if (current == null) return;

    emit(current.copyWith(filter: event.filter));
  }

  /// Cambia el texto de búsqueda.
  void _onSearchChanged(
    MovementsSearchChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state.lastKnownReady;

    if (current == null) return;

    emit(current.copyWith(query: event.query));
  }

  /// Agrega un movimiento al resumen.
  WalletSummary _appended(
    WalletSummary summary,
    Movement movement,
  ) {
    return WalletSummary(
      movements: [...summary.movements, movement],
    );
  }

  /// Reemplaza un movimiento existente.
  WalletSummary _replaced(
    WalletSummary summary,
    Movement movement,
  ) {
    return WalletSummary(
      movements: [
        for (final item in summary.movements)
          item.id == movement.id ? movement : item,
      ],
    );
  }

  /// Ejecuta operaciones del repositorio y gestiona errores.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation, {
    MovementsReady? rollbackTo,
  }) async {
    if (emit.isDone) return;

    try {
      final summary = await operation();

      if (emit.isDone) return;

      final current = state.lastKnownReady;

      emit(
        MovementsReady(
          summary,
          filter: current?.filter ?? MovementFilter.all,
          query: current?.query ?? '',
        ),
      );
    } on Exception {
      if (emit.isDone) return;

      emit(
        MovementsFailure(
          failureMessage,
          lastReady: (rollbackTo ?? state.lastKnownReady)?.copyWith(
            isSaving: false,
          ),
        ),
      );
    }
  }

  /// Cierra primero la suscripción y después el Bloc.
  @override
  Future<void> close() async {
    _generation++;

    await _movementsSubscription?.cancel();

    _movementsSubscription = null;

    await super.close();
  }
}
