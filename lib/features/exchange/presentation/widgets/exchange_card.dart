import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/fetch/fetch_card.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';

/// Tarjeta del tipo de cambio USD → PEN.
class ExchangeCard extends StatelessWidget {
  const ExchangeCard({super.key});

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FetchCard<ExchangeRate>(
      title: 'Tipo de cambio',
      subtitle: 'ExchangeRate-API · USD → PEN',
      icon: Icons.currency_exchange_rounded,
      prompt: 'Consulta cuántos soles vale un dólar.',
      actionLabel: 'Consultar tipo de cambio',
      keyPrefix: 'exchange',
      footer: 'Datos de exchangerate-api.com (se actualizan una vez al día).',
      builder: (context, rate) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'US\$ 1 = S/ ${rate.rate.toStringAsFixed(3)}',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text('Actualizado: ${_date(rate.updatedAt)}'),
        ],
      ),
    );
  }
}
