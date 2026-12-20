import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';

/// Contrato del servicio de tipo de cambio.
abstract interface class ExchangeRateRepository {
  Future<ExchangeRate> fetchUsdToPen();
}
