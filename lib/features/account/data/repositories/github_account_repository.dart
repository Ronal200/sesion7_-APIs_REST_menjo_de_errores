import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/core/network/rest_get.dart';
import 'package:wallet_unsaac/features/account/domain/entities/service_account.dart';
import 'package:wallet_unsaac/features/account/domain/repositories/account_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

/// Servicio que exige clave: GitHub `GET /user` con `Authorization: Bearer`.
///
/// La clave llega por `--dart-define=GITHUB_TOKEN=...`; nunca está en el código.
class GithubAccountRepository implements AccountRepository {
  GithubAccountRepository({
    http.Client? client,
    Uri? endpoint,
    String? token,
    this.timeout = const Duration(seconds: 8),
    this.maxRetries = 1,
    this.retryDelay = const Duration(milliseconds: 400),
  }) : _client = client ?? http.Client(),
       _endpoint = endpoint ?? Uri.parse('https://api.github.com/user'),
       _token = token ?? ApiConfig.githubToken;

  final http.Client _client;
  final Uri _endpoint;
  final String _token;
  final Duration timeout;
  final int maxRetries;
  final Duration retryDelay;

  @override
  Future<ServiceAccount> fetchAccount() async {
    final json = await restGetJson(
      _client,
      _endpoint,
      headers: {
        'Accept': 'application/vnd.github+json',
        if (_token.isNotEmpty) 'Authorization': 'Bearer $_token',
      },
      timeout: timeout,
      maxRetries: maxRetries,
      retryDelay: retryDelay,
    );
    final login = json['login'];
    if (login is! String) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        WeatherMessages.invalidResponse,
      );
    }
    return ServiceAccount(login: login);
  }
}
