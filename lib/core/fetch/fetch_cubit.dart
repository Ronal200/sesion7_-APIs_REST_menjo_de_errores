import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/fetch/fetch_state.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

/// Cubit genérico: ejecuta una consulta externa y emite carga, éxito o error.
class FetchCubit<T> extends Cubit<FetchState<T>> {
  FetchCubit({required Future<T> Function() loader})
    : _loader = loader,
      super(FetchInitial<T>());

  final Future<T> Function() _loader;

  Future<void> load() async {
    if (state is FetchLoading<T>) return;
    emit(FetchLoading<T>());
    try {
      final data = await _loader();
      if (isClosed) return;
      emit(FetchSuccess<T>(data));
    } on WeatherException catch (error) {
      if (isClosed) return;
      emit(FetchError<T>(error.message, error.reason));
    } on Exception {
      if (isClosed) return;
      emit(FetchError<T>(WeatherMessages.unknown, WeatherFailureReason.unknown));
    }
  }
}
