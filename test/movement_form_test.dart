import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'helpers/fake_auth_repository.dart';

const AuthUser _user = AuthUser(
  uid: 'uid-001',
  email: 'estudiante@unsaac.edu.pe',
  displayName: 'Estudiante UNSAAC',
);

Future<void> _pumpEmptyWallet(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(800, 1600);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final auth = FakeAuthRepository(
    user: _user,
    stream: Stream<AuthUser?>.value(_user),
  );

  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      authRepository: auth,
      walletRepository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: const [],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el estado vacío se muestra con una acción para crear', (
    tester,
  ) async {
    await _pumpEmptyWallet(tester);

    expect(find.byKey(const Key('empty_movements')), findsOneWidget);
    expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
    expect(find.byKey(const Key('add_movement')), findsOneWidget);
  });

  testWidgets('el formulario crea una transacción y actualiza la lista', (
    tester,
  ) async {
    await _pumpEmptyWallet(tester);

    await tester.tap(find.byKey(const Key('add_movement')));
    await tester.pumpAndSettle();
    expect(find.text('Nueva transacción'), findsWidgets);

    await tester.enterText(find.byKey(const Key('movement_title')), 'Almuerzo');
    await tester.enterText(
      find.byKey(const Key('movement_category')),
      'Alimentación',
    );
    await tester.enterText(find.byKey(const Key('movement_amount')), '12.50');
    await tester.ensureVisible(find.byKey(const Key('movement_save')));
    await tester.tap(find.byKey(const Key('movement_save')));
    await tester.pumpAndSettle();

    expect(find.text('Almuerzo'), findsOneWidget);
    expect(find.byKey(const Key('empty_movements')), findsNothing);
    expect(find.text('1 registros'), findsOneWidget);
  });
}
