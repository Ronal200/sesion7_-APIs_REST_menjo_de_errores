import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/fetch/fetch_cubit.dart';
import 'package:wallet_unsaac/core/fetch/fetch_state.dart';

/// Tarjeta genérica para una fuente externa: inicial, carga, éxito y error.
class FetchCard<T> extends StatelessWidget {
  const FetchCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.prompt,
    required this.actionLabel,
    required this.keyPrefix,
    required this.builder,
    this.footer,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String prompt;
  final String actionLabel;
  final String keyPrefix;
  final Widget Function(BuildContext context, T data) builder;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: BlocBuilder<FetchCubit<T>, FetchState<T>>(
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(icon, color: scheme.onPrimaryContainer),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                switch (state) {
                  FetchInitial<T>() => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(prompt),
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        key: Key('${keyPrefix}_refresh'),
                        onPressed: () => context.read<FetchCubit<T>>().load(),
                        icon: const Icon(Icons.cloud_sync_outlined),
                        label: Text(actionLabel),
                      ),
                    ],
                  ),
                  FetchLoading<T>() => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  FetchSuccess<T>(:final data) => Row(
                    children: [
                      Expanded(child: builder(context, data)),
                      IconButton(
                        key: Key('${keyPrefix}_refresh'),
                        tooltip: 'Actualizar',
                        onPressed: () => context.read<FetchCubit<T>>().load(),
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                  FetchError<T>(:final message) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.cloud_off_rounded, color: scheme.error),
                          const SizedBox(width: 8),
                          Expanded(child: Text(message)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        key: Key('${keyPrefix}_retry'),
                        onPressed: () => context.read<FetchCubit<T>>().load(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                },
                if (footer != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    footer!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
