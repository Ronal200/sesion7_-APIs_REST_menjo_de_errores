import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/core/privacy/privacy_cubit.dart';
import 'package:wallet_unsaac/core/privacy/privacy_state.dart';

import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/utils/auth_user_labels.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/edit_display_name_dialog.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

import 'package:go_router/go_router.dart';

import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_card.dart';
import 'package:wallet_unsaac/features/account/presentation/widgets/account_card.dart';

/// Colores disponibles para personalizar la aplicación.
class _SeedColorOption {
  const _SeedColorOption({required this.name, required this.color});

  final String name;
  final Color color;
}

/// Pantalla principal de Wallet UNSAAC.
///
/// [user] es el usuario autenticado. Es opcional para poder construir
/// la pantalla de forma aislada en pruebas; AuthGate siempre lo entrega.
class WalletHomePage extends StatelessWidget {
  const WalletHomePage({super.key, required this.firebaseStatus, this.user});

  final FirebaseStatus firebaseStatus;
  final AuthUser? user;

  static const String _defaultGreetingName =
      'Ronal Franklin Choquenaira Garcia';

  static const List<_SeedColorOption> _seedColors = [
    _SeedColorOption(name: 'Granate', color: Color(0xFF7A1F2B)),
    _SeedColorOption(name: 'Azul', color: Color(0xFF1565C0)),
    _SeedColorOption(name: 'Verde', color: Color(0xFF2E7D32)),
    _SeedColorOption(name: 'Morado', color: Color(0xFF7B1FA2)),
    _SeedColorOption(name: 'Turquesa', color: Color(0xFF00897B)),
  ];

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$feature se habilita en la Sesión 2.'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _reload(BuildContext context) {
    context.read<MovementsBloc>().add(const MovementsStarted());
  }

  /// Paso 8: abre el formulario y envía el evento correcto.
  /// Reto 1: el guardado es optimista (con rollback si falla).
  Future<void> _openMovementForm(
    BuildContext context, {
    Movement? movement,
  }) async {
    final result = await showModalBottomSheet<Movement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MovementFormSheet(movement: movement),
    );
    if (result == null || !context.mounted) return;
    final bloc = context.read<MovementsBloc>();
    bloc.add(
      movement == null
          ? MovementAdded(result, optimistic: true)
          : MovementUpdated(result, optimistic: true),
    );
  }

  /// Paso 10 + Reto 3: confirma y mueve el movimiento a la papelera.
  Future<void> _confirmDelete(BuildContext context, Movement movement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('¿Mover a la papelera?'),
          content: Text(
            '«${movement.title}» se moverá a la papelera. '
            'Podrás restaurarlo después.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              key: const Key('delete_confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
    if ((confirmed ?? false) && context.mounted) {
      context.read<MovementsBloc>().add(MovementTrashed(movement.id));
    }
  }

  /// Reto 3: abre la papelera a pantalla completa.
  void _openTrash(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => const TrashPage()),
    );
  }

  /// Muestra un mensaje de error con opción para reintentar.
  void _showFailureSnackBar(BuildContext context, MovementsState state) {
    if (state is! MovementsFailure) return;

    final bloc = context.read<MovementsBloc>();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(state.message),
          action: SnackBarAction(
            label: 'Reintentar',
            onPressed: () {
              bloc.add(const MovementsStarted());
            },
          ),
        ),
      );
  }

  static bool _shouldRebuildContent(
    MovementsState previous,
    MovementsState current,
  ) {
    if (previous is MovementsReady && current is MovementsReady) {
      return previous.summary != current.summary ||
          previous.isSaving != current.isSaving;
    }

    return true;
  }

  Widget _buildContent(
    BuildContext context,
    MovementsReady ready,
    PrivacyState privacyState,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        _reload(context);
      },
      child: _MovementsView(
        greetingName: user?.shownName ?? _defaultGreetingName,
        summary: ready.summary,
        isSaving: ready.isSaving,
        firebaseStatus: firebaseStatus,
        privacyState: privacyState,
        onTogglePrivacy: () {
          context.read<PrivacyCubit>().toggle();
        },
        onComingSoon: (feature) {
          _showComingSoon(context, feature);
        },
        onEdit: (movement) => _openMovementForm(context, movement: movement),
        onDelete: (movement) => _confirmDelete(context, movement),
      ),
    );
  }

  /// Edita el nombre para mostrar.
  Future<void> _editProfile(BuildContext context) async {
    final current = user;

    if (current == null) return;

    final name = await EditDisplayNameDialog.show(
      context,
      initialName: current.displayName ?? '',
    );

    if (!context.mounted) return;
    if (name == null || name == current.displayName) return;

    context.read<AuthBloc>().add(AuthDisplayNameChanged(name));
  }

  /// Confirma y ejecuta el cierre de sesión.
  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.logout_rounded, size: 36),
          title: const Text('Cerrar sesión'),
          content: const Text('¿Estás seguro de que deseas cerrar tu sesión?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );

    if (!context.mounted) return;

    if (confirmed == true) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  /// Confirma y vacía el historial de movimientos.
  Future<void> _confirmClearMovements(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Vaciar historial'),
          content: const Text(
            '¿Estás seguro de que deseas eliminar todos los movimientos? '
            'Esta acción no se puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Vaciar historial'),
            ),
          ],
        );
      },
    );

    if (!context.mounted) return;

    if (confirmed == true) {
      context.read<MovementsBloc>().add(const MovementsCleared());
    }
  }

  /// Selector de colores.
  void _showSeedColorPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Personalizar color',
                  style: Theme.of(
                    sheetContext,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Selecciona un color para la aplicación.',
                  style: Theme.of(sheetContext).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 18,
                  runSpacing: 20,
                  children: _seedColors.map((option) {
                    return SizedBox(
                      width: 82,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BlocSelector<ThemeCubit, ThemeState, bool>(
                            selector: (state) =>
                                state.seedColor == option.color,
                            builder: (context, selected) {
                              return InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  context.read<ThemeCubit>().setSeedColor(
                                    option.color,
                                  );
                                  Navigator.pop(sheetContext);
                                },
                                child: Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: option.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected
                                          ? Theme.of(
                                              context,
                                            ).colorScheme.onSurface
                                          : Colors.transparent,
                                      width: 3,
                                    ),
                                  ),
                                  child: selected
                                      ? const Icon(
                                          Icons.check,
                                          color: Colors.white,
                                          size: 28,
                                        )
                                      : null,
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            option.name,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Título de la barra: avatar con la inicial y nombre del usuario.
  Widget _buildTitle(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final account = user;

    return Row(
      children: [
        if (account != null)
          CircleAvatar(
            key: const Key('account_avatar'),
            radius: 16,
            backgroundColor: scheme.primaryContainer,
            foregroundColor: scheme.onPrimaryContainer,
            child: Text(
              account.initial,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          )
        else
          Icon(Icons.account_balance_wallet_rounded, color: scheme.primary),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Wallet UNSAAC',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
              ),
              if (account != null)
                Text(
                  account.shownName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeCubit>().state.mode;
    final hasUser = user != null;

    IconData themeIcon;
    String themeTooltip;

    switch (themeMode) {
      case ThemeMode.light:
        themeIcon = Icons.light_mode_rounded;
        themeTooltip = 'Tema claro';
        break;
      case ThemeMode.dark:
        themeIcon = Icons.dark_mode_rounded;
        themeTooltip = 'Tema oscuro';
        break;
      case ThemeMode.system:
        themeIcon = Icons.settings_brightness_rounded;
        themeTooltip = 'Tema del sistema';
        break;
    }

    return BlocProvider(
      create: (_) => PrivacyCubit(),
      child: BlocBuilder<PrivacyCubit, PrivacyState>(
        builder: (context, privacyState) {
          return Scaffold(
            appBar: AppBar(
              titleSpacing: 20,
              title: _buildTitle(context),
              actions: [
                IconButton(
                  tooltip: 'Personalizar color',
                  icon: const Icon(Icons.palette_outlined),
                  onPressed: () => _showSeedColorPicker(context),
                ),
                IconButton(
                  tooltip: themeTooltip,
                  icon: Icon(themeIcon),
                  onPressed: () {
                    context.read<ThemeCubit>().toggle();
                  },
                ),
                PopupMenuButton<String>(
                  tooltip: 'Opciones de cuenta y movimientos',
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) {
                    switch (value) {
                      case 'profile':
                        _editProfile(context);
                        break;
                      case 'trash':
                        _openTrash(context);
                        break;
                      case 'clear':
                        _confirmClearMovements(context);
                        break;
                      case 'logout':
                        _confirmLogout(context);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    if (hasUser) ...const [
                      PopupMenuItem<String>(
                        value: 'profile',
                        child: Row(
                          children: [
                            Icon(Icons.person_outline_rounded),
                            SizedBox(width: 12),
                            Flexible(child: Text('Editar perfil')),
                          ],
                        ),
                      ),
                      PopupMenuDivider(),
                    ],
                    const PopupMenuItem<String>(
                      value: 'trash',
                      child: Row(
                        children: [
                          Icon(Icons.restore_from_trash_outlined),
                          SizedBox(width: 12),
                          Flexible(child: Text('Papelera')),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem<String>(
                      value: 'clear',
                      child: Row(
                        children: [
                          Icon(Icons.delete_sweep_outlined, color: Colors.red),
                          SizedBox(width: 12),
                          Flexible(child: Text('Vaciar historial')),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem<String>(
                      value: 'logout',
                      child: Row(
                        children: [
                          Icon(Icons.logout_rounded),
                          SizedBox(width: 12),
                          Flexible(child: Text('Cerrar sesión')),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
              ],
            ),
            body: BlocConsumer<MovementsBloc, MovementsState>(
              listenWhen: (previous, current) =>
                  current is MovementsFailure && previous != current,
              listener: _showFailureSnackBar,
              buildWhen: _shouldRebuildContent,
              builder: (context, state) {
                return switch (state) {
                  MovementsInitial() || MovementsLoading() => const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Cargando saldo...'),
                      ],
                    ),
                  ),
                  MovementsFailure(:final message, :final lastReady) =>
                    lastReady == null
                        ? _ErrorView(
                            message: message,
                            onRetry: () => _reload(context),
                          )
                        : _buildContent(context, lastReady, privacyState),
                  MovementsReady ready => _buildContent(
                    context,
                    ready,
                    privacyState,
                  ),
                };
              },
            ),
            floatingActionButton: FloatingActionButton(
              key: const Key('add_movement'),
              tooltip: 'Nueva transacción',
              onPressed: () => _openMovementForm(context),
              child: const Icon(Icons.add_rounded),
            ),
          );
        },
      ),
    );
  }
}

/// Vista principal de movimientos.
class _MovementsView extends StatelessWidget {
  const _MovementsView({
    required this.greetingName,
    required this.summary,
    required this.isSaving,
    required this.firebaseStatus,
    required this.privacyState,
    required this.onTogglePrivacy,
    required this.onComingSoon,
    required this.onEdit,
    required this.onDelete,
  });

  final String greetingName;
  final WalletSummary summary;
  final bool isSaving;
  final FirebaseStatus firebaseStatus;
  final PrivacyState privacyState;
  final VoidCallback onTogglePrivacy;
  final ValueChanged<String> onComingSoon;
  final ValueChanged<Movement> onEdit;
  final ValueChanged<Movement> onDelete;

  void _addDemoMovement(BuildContext context, MovementType type) {
    final now = DateTime.now();
    final isIncome = type == MovementType.income;

    final movement = Movement(
      id: 'tx-${now.microsecondsSinceEpoch}',
      title: isIncome ? 'Ingreso de demostración' : 'Egreso de demostración',
      category: isIncome ? 'Ingreso extra' : 'Alimentación',
      amount: 150.00,
      type: type,
      date: now,
    );

    context.read<MovementsBloc>().add(MovementAdded(movement));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      children: [
        Text(
          'Hola, $greetingName',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Este es el resumen de tus finanzas en noviembre de 2026.',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        BlocSelector<MovementsBloc, MovementsState, WalletSummary?>(
          selector: (state) => state.lastKnownReady?.summary,
          builder: (context, selected) {
            if (selected == null) return const SizedBox.shrink();
            return BalanceCard(
              summary: selected,
              hideBalance: privacyState.hidden,
              onToggleVisibility: onTogglePrivacy,
            );
          },
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () {
                  _addDemoMovement(context, MovementType.income);
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Ingreso'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  _addDemoMovement(context, MovementType.expense);
                },
                icon: const Icon(Icons.remove_rounded),
                label: const Text('Egreso'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (isSaving) ...[
          const LinearProgressIndicator(
            semanticsLabel: 'Sincronizando movimiento',
          ),
          const SizedBox(height: 6),
          Text(
            'Sincronizando…',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Últimos movimientos',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${summary.movements.length} registros',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                onComingSoon('El historial completo');
              },
              child: const Text('Ver todos'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const _SearchField(),
        const SizedBox(height: 8),
        const _FilterBar(),
        const SizedBox(height: 12),
        _MovementList(
          hideAmount: privacyState.hidden,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
        const SizedBox(height: 16),
        const WeatherCard(),
        const SizedBox(height: 16),
        const ExchangeCard(),
        const SizedBox(height: 16),
        const AccountCard(),
        const SizedBox(height: 16),
        FirebaseStatusCard(status: firebaseStatus),
        const SizedBox(height: 16),
        Center(
          child: Text(
            'Datos de demostración · Wallet UNSAAC 1.0.0',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// Reto 2: búsqueda por título o categoría.
class _SearchField extends StatefulWidget {
  const _SearchField();

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<MovementsBloc>().state.lastKnownReady?.query ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('search_field'),
      controller: _controller,
      textInputAction: TextInputAction.search,
      decoration: const InputDecoration(
        hintText: 'Buscar por título o categoría',
        prefixIcon: Icon(Icons.search_rounded),
      ),
      onChanged: (value) {
        context.read<MovementsBloc>().add(MovementsSearchChanged(value));
      },
    );
  }
}

/// Reto 2: selector de filtro por tipo con ChoiceChip.
class _FilterBar extends StatelessWidget {
  const _FilterBar();

  static const Map<MovementFilter, String> _labels = {
    MovementFilter.all: 'Todos',
    MovementFilter.income: 'Ingresos',
    MovementFilter.expense: 'Egresos',
  };

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MovementsBloc, MovementsState, MovementFilter>(
      selector: (state) => state.lastKnownReady?.filter ?? MovementFilter.all,
      builder: (context, filter) {
        return Wrap(
          spacing: 8,
          children: [
            for (final option in MovementFilter.values)
              ChoiceChip(
                key: Key('filter_${option.name}'),
                label: Text(_labels[option]!),
                selected: filter == option,
                onSelected: (_) {
                  context.read<MovementsBloc>().add(
                    MovementsFilterChanged(option),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

/// Lista de movimientos visibles según el filtro y la búsqueda activos.
class _MovementList extends StatelessWidget {
  const _MovementList({
    required this.hideAmount,
    required this.onEdit,
    required this.onDelete,
  });

  final bool hideAmount;
  final ValueChanged<Movement> onEdit;
  final ValueChanged<Movement> onDelete;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MovementsBloc, MovementsState, MovementsReady?>(
      selector: (state) => state.lastKnownReady?.copyWith(isSaving: false),
      builder: (context, ready) {
        if (ready == null || ready.summary.isEmpty) {
          return const _EmptyMovements(key: Key('empty_movements'));
        }

        final movements = ready.visibleMovements;

        if (movements.isEmpty) {
          return const _EmptyMovements(
            key: Key('empty_filter'),
            message: 'No hay movimientos para este filtro.',
          );
        }

        return ListView.builder(
          key: const Key('movements_list'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: movements.length,
          itemBuilder: (context, index) {
            final movement = movements[index];
            return Padding(
              key: ValueKey('movement_${movement.id}'),
              padding: const EdgeInsets.only(bottom: 10),
              child: MovementTile(
                movement: movement,
                hideAmount: hideAmount,
                onTap: () => context.pushNamed(
                  'movementDetail',
                  pathParameters: {'id': movement.id},
                ),
                onEdit: () => onEdit(movement),
                onDelete: () => onDelete(movement),
              ),
            );
          },
        );
      },
    );
  }
}

/// Vista de error.
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: scheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Revisa la conexión y vuelve a intentarlo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vista cuando no existen movimientos.
class _EmptyMovements extends StatelessWidget {
  const _EmptyMovements({
    super.key,
    this.message = 'Todavía no registraste movimientos.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(message),
          ],
        ),
      ),
    );
  }
}
