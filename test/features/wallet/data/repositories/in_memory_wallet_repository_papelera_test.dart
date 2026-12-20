import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

void main() {
  group('Papelera (Reto 3 de S6)', () {
    test('eliminar y restaurar conserva el id', () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      final total = (await repository.loadSummary()).movements.length;

      await repository.softDelete('tx-001');

      final active = await repository.loadSummary();
      expect(active.movements.any((m) => m.id == 'tx-001'), isFalse);

      final trash = await repository.watchTrash().first;
      expect(trash.map((m) => m.id), ['tx-001']);

      final restored = await repository.restoreMovement('tx-001');
      expect(restored.movements.length, total);
      expect(restored.movements.any((m) => m.id == 'tx-001'), isTrue);
      expect(await repository.watchTrash().first, isEmpty);
    });

    test('restaurar un id que no está en la papelera no falla', () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      final before = await repository.loadSummary();

      final after = await repository.restoreMovement('tx-001');

      expect(after.movements.length, before.movements.length);
    });
  });
}
