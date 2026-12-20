import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';

void main() {
  testWidgets('restaurar saca el movimiento de la papelera', (tester) async {
    final repository = InMemoryWalletRepository(latency: Duration.zero);
    await repository.softDelete('tx-001');

    await tester.pumpWidget(
      MaterialApp(home: TrashPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sueldo de prácticas'), findsOneWidget);

    await tester.tap(find.byKey(const Key('restore_tx-001')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('trash_empty')), findsOneWidget);

    final summary = await repository.loadSummary();
    expect(summary.movements.any((m) => m.id == 'tx-001'), isTrue);
  });
}
