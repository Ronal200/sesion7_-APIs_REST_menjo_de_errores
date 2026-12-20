import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Reto 3: papelera. Lista los movimientos con `deletedAt` y permite
/// restaurarlos conservando su id.
class TrashPage extends StatefulWidget {
  const TrashPage({super.key, this.repository});

  /// Permite inyectar el repositorio en pruebas. Si es nulo se lee del árbol.
  final WalletRepository? repository;

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  late final WalletRepository _repository;
  late final Stream<List<Movement>> _stream;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? context.read<WalletRepository>();
    // El stream se crea una sola vez para que no se reinicie en cada build.
    _stream = _repository.watchTrash();
  }

  Future<void> _restore(Movement movement) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      await _repository.restoreMovement(movement.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('«${movement.title}» restaurado.')),
        );
    } on Exception {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('No se pudo restaurar el movimiento.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      key: const Key('trash_page'),
      appBar: AppBar(title: const Text('Papelera')),
      body: StreamBuilder<List<Movement>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('No se pudo leer la papelera.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = snapshot.data!;

          if (items.isEmpty) {
            return const Center(
              key: Key('trash_empty'),
              child: Text('La papelera está vacía.'),
            );
          }

          return ListView.builder(
            key: const Key('trash_list'),
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final movement = items[index];
              return Card(
                key: ValueKey('trash_${movement.id}'),
                child: ListTile(
                  title: Text(
                    movement.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${movement.category} · '
                    '${MoneyFormat.soles(movement.amount)}',
                  ),
                  trailing: TextButton.icon(
                    key: Key('restore_${movement.id}'),
                    onPressed: () => _restore(movement),
                    icon: Icon(Icons.restore_rounded, color: scheme.primary),
                    label: const Text('Restaurar'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
