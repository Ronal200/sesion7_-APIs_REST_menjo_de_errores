import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

/// Estados de una consulta externa genérica (inicial, carga, éxito, error).
sealed class FetchState<T> extends Equatable {
  const FetchState();

  @override
  List<Object?> get props => const [];
}

final class FetchInitial<T> extends FetchState<T> {
  const FetchInitial();
}

final class FetchLoading<T> extends FetchState<T> {
  const FetchLoading();
}

final class FetchSuccess<T> extends FetchState<T> {
  const FetchSuccess(this.data);

  final T data;

  @override
  List<Object?> get props => [data];
}

final class FetchError<T> extends FetchState<T> {
  const FetchError(this.message, this.reason);

  final String message;
  final WeatherFailureReason reason;

  @override
  List<Object?> get props => [message, reason];
}
