import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/fetch/fetch_cubit.dart';
import 'package:wallet_unsaac/core/fetch/fetch_state.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

void main() {
  group('FetchCubit', () {
    blocTest<FetchCubit<int>, FetchState<int>>(
      'emite carga y datos cuando la consulta funciona',
      build: () => FetchCubit<int>(loader: () async => 7),
      act: (cubit) => cubit.load(),
      expect: () => [const FetchLoading<int>(), const FetchSuccess<int>(7)],
    );

    blocTest<FetchCubit<int>, FetchState<int>>(
      'emite el error traducido cuando la consulta falla',
      build: () => FetchCubit<int>(
        loader: () async => throw const WeatherException(
          WeatherFailureReason.timeout,
          WeatherMessages.timeout,
        ),
      ),
      act: (cubit) => cubit.load(),
      expect: () => [
        const FetchLoading<int>(),
        const FetchError<int>(
          WeatherMessages.timeout,
          WeatherFailureReason.timeout,
        ),
      ],
    );
  });
}
