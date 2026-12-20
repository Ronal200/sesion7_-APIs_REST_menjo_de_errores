import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/fetch/fetch_card.dart';
import 'package:wallet_unsaac/features/account/domain/entities/service_account.dart';

/// Tarjeta del servicio autenticado (la clave nunca se muestra).
class AccountCard extends StatelessWidget {
  const AccountCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FetchCard<ServiceAccount>(
      title: 'Servicio autenticado',
      subtitle: 'GitHub · Authorization: Bearer',
      icon: Icons.vpn_key_outlined,
      prompt: 'Consulta la cuenta asociada a tu clave.',
      actionLabel: 'Consultar cuenta',
      keyPrefix: 'account',
      builder: (context, account) => Text(
        'Cuenta conectada: @${account.login}',
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
