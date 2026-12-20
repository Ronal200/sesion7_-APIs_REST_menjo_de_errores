import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

import 'helpers/fake_auth_repository.dart';

const AuthUser _user = AuthUser(
  uid: 'uid-001',
  email: 'estudiante@unsaac.edu.pe',
  displayName: 'Estudiante UNSAAC',
);

Future<void> _pump(WidgetTester tester, {List<Movement>? movements}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(800, 1800);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      authRepository: FakeAuthRepository(
        user: _user,
        stream: Stream<AuthUser?>.value(_user),
      ),
      walletRepository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: movements,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('buscar por título deja solo las coincidencias', (tester) async {
    await _pump(tester);

    await tester.enterText(find.byKey(const Key('search_field')), 'comedor');
    await tester.pumpAndSettle();

    expect(find.text('Beca de comedor'), findsOneWidget);
    expect(find.text('Almuerzo en el comedor'), findsOneWidget);
    expect(find.text('Sueldo de prácticas'), findsNothing);
  });

  testWidgets('buscar por categoría funciona', (tester) async {
    await _pump(tester);

    await tester.enterText(find.byKey(const Key('search_field')), 'Transporte');
    await tester.pumpAndSettle();

    expect(find.text('Pasajes al campus'), findsOneWidget);
    expect(find.text('Plan de internet'), findsNothing);
  });

  testWidgets('el chip de ingresos oculta los egresos', (tester) async {
    await _pump(tester);

    await tester.tap(find.byKey(const Key('filter_income')));
    await tester.pumpAndSettle();

    expect(find.text('Sueldo de prácticas'), findsOneWidget);
    expect(find.text('Pensión universitaria'), findsNothing);
  });

  testWidgets('sin coincidencias se ve el aviso del filtro', (tester) async {
    await _pump(tester);

    await tester.enterText(find.byKey(const Key('search_field')), 'zzzz');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('empty_filter')), findsOneWidget);
    expect(find.byKey(const Key('empty_movements')), findsNothing);
  });

  testWidgets('con la billetera vacía se conserva el estado vacío', (
    tester,
  ) async {
    await _pump(tester, movements: const []);

    await tester.enterText(find.byKey(const Key('search_field')), 'abc');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('empty_movements')), findsOneWidget);
  });
}
