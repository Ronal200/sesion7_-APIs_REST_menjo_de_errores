import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/core/network/rest_get.dart';
import 'package:wallet_unsaac/features/exchange/data/exchange_rate_mapper.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_rate_repository.dart';

/// Cliente REST de ExchangeRate-API (acceso abierto, sin clave).
class ErApiExchangeRateRepository implements ExchangeRateRepository {
  ErApiExchangeRateRepository({
    http.Client? client,
    Uri? endpoint,
    this.timeout = const Duration(seconds: 8),
    this.maxRetries = 1,
    this.retryDelay = const Duration(milliseconds: 400),
  }) : _client = client ?? http.Client(),
       _endpoint =
           endpoint ?? Uri.parse('${ApiConfig.exchangeBaseUrl}/v6/latest/USD');

  final http.Client _client;
  final Uri _endpoint;
  final Duration timeout;
  final int maxRetries;
  final Duration retryDelay;

  @override
  Future<ExchangeRate> fetchUsdToPen() async {
    final json = await restGetJson(
      _client,
      _endpoint,
      timeout: timeout,
      maxRetries: maxRetries,
      retryDelay: retryDelay,
    );
    return ExchangeRateMapper.fromJson(json);
  }
}
