import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/utils/money.dart';

import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'package:wallet_unsaac/features/wallet/presentation/cubits/balance_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/balance_state.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import '../../../../helpers/fake_weather_repository.dart';

import 'package:wallet_unsaac/core/fetch/fetch_cubit.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/account/domain/entities/service_account.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'muestra el saldo y los movimientos cuando BalanceCubit tiene éxito',
    (WidgetTester tester) async {
      // ---------------------------------------------------------
      // CONFIGURACIÓN DE LA PANTALLA DE PRUEBA
      // ---------------------------------------------------------

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(800, 1600);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // ---------------------------------------------------------
      // 1. CONFIGURAR SHAREDPREFERENCES
      // ---------------------------------------------------------

      SharedPreferences.setMockInitialValues({});

      final preferences = await SharedPreferences.getInstance();

      // ---------------------------------------------------------
      // 2. CREAR EL REPOSITORIO EN MEMORIA
      // ---------------------------------------------------------

      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
      );

      // ---------------------------------------------------------
      // 3. CREAR LOS CUBITS Y BLOCS
      // ---------------------------------------------------------

      final balanceCubit = BalanceCubit(repository);

      final movementsBloc = MovementsBloc(
        repository: repository,
      );

      final themeCubit = ThemeCubit(
        initialMode: ThemeMode.light,
        preferences: ThemePreferences(preferences),
      );

      // ---------------------------------------------------------
      // 4. REGISTRAR LA LIBERACIÓN DE RECURSOS
      // ---------------------------------------------------------

      addTearDown(() async {
        await movementsBloc.close();
        await balanceCubit.close();
        await themeCubit.close();
        await repository.dispose();
      });
      // ---------------------------------------------------------
      // 5. CARGAR EL SALDO
      // ---------------------------------------------------------

      await balanceCubit.load();

      expect(
        balanceCubit.state,
        isA<BalanceSuccess>(),
        reason: 'BalanceCubit debe emitir BalanceSuccess.',
      );

      final successState = balanceCubit.state as BalanceSuccess;

      final summary = successState.summary;

      // ---------------------------------------------------------
      // 6. PREPARAR LA ESCUCHA DE MOVIMIENTOS
      // ---------------------------------------------------------

      final movementsReadyFuture = movementsBloc.stream.firstWhere(
        (state) =>
            state is MovementsReady ||
            state is MovementsFailure,
      );

      // ---------------------------------------------------------
      // 7. SOLICITAR LA CARGA DE MOVIMIENTOS
      // ---------------------------------------------------------

      movementsBloc.add(const MovementsStarted());

      final movementsState = await movementsReadyFuture.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException(
            'MovementsBloc no emitió MovementsReady '
            'ni MovementsFailure después de 10 segundos.',
          );
        },
      );

      if (movementsState is MovementsFailure) {
        fail(
          'Error al cargar los movimientos: '
          '${movementsState.message}',
        );
      }

      expect(
        movementsState,
        isA<MovementsReady>(),
        reason: 'MovementsBloc debe emitir MovementsReady.',
      );

      // ---------------------------------------------------------
      // 8. CONSTRUIR LA PANTALLA
      // ---------------------------------------------------------

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<BalanceCubit>.value(
              value: balanceCubit,
            ),
            BlocProvider<MovementsBloc>.value(
              value: movementsBloc,
            ),
            BlocProvider<ThemeCubit>.value(
              value: themeCubit,
            ),
            BlocProvider<WeatherBloc>(
              create: (_) => WeatherBloc(repository: FakeWeatherRepository()),
            ),
            BlocProvider<FetchCubit<ExchangeRate>>(
              create: (_) => FetchCubit<ExchangeRate>(
                loader: () async => throw UnimplementedError(),
              ),
            ),
            BlocProvider<FetchCubit<ServiceAccount>>(
              create: (_) => FetchCubit<ServiceAccount>(
                loader: () async => throw UnimplementedError(),
              ),
            ),
          ],
          child: MaterialApp(
            home: WalletHomePage(
              firebaseStatus: const FirebaseStatus.notConfigured(),
            ),
          ),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // ---------------------------------------------------------
      // 9. COMPROBAR EL SALDO
      // ---------------------------------------------------------

      expect(
        find.text('Saldo disponible'),
        findsOneWidget,
      );

      expect(
        find.text(MoneyFormat.soles(summary.balance)),
        findsOneWidget,
      );

      // ---------------------------------------------------------
      // 10. COMPROBAR EL TÍTULO DE MOVIMIENTOS
      // ---------------------------------------------------------

      expect(
        find.text('Últimos movimientos'),
        findsOneWidget,
      );

      // ---------------------------------------------------------
      // 11. COMPROBAR EL PRIMER MOVIMIENTO
      // ---------------------------------------------------------

      expect(
        find.text('Sueldo de prácticas'),
        findsOneWidget,
      );

      // ---------------------------------------------------------
      // 12. DESPLAZARSE HASTA EL SEGUNDO MOVIMIENTO
      // ---------------------------------------------------------

      await tester.scrollUntilVisible(
        find.text('Beca de comedor'),
        300,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.pump();

      // ---------------------------------------------------------
      // 13. COMPROBAR EL SEGUNDO MOVIMIENTO
      // ---------------------------------------------------------

      expect(
        find.text('Beca de comedor'),
        findsOneWidget,
      );
    },
  );
}
