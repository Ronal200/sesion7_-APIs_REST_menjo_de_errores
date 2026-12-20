/// Configuración de servicios externos leída en tiempo de compilación.
///
/// Los valores se inyectan con `--dart-define`; nunca se escriben en el
/// repositorio. Open-Meteo no requiere clave, pero el mecanismo queda listo
/// para un servicio que sí la necesite.
abstract final class ApiConfig {
  static const String openMeteoBaseUrl = String.fromEnvironment(
    'OPEN_METEO_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );

  static const String openMeteoApiKey = String.fromEnvironment(
    'OPEN_METEO_API_KEY',
    defaultValue: '',
  );

  /// Reto 1: tipo de cambio (ExchangeRate-API, acceso abierto sin clave).
  static const String exchangeBaseUrl = String.fromEnvironment(
    'EXCHANGE_BASE_URL',
    defaultValue: 'https://open.er-api.com',
  );

  /// Reto 3: clave del servicio autenticado (GitHub). Nunca va en el código.
  static const String githubToken = String.fromEnvironment(
    'GITHUB_TOKEN',
    defaultValue: '',
  );

  static const double cuscoLatitude = -13.5318;
  static const double cuscoLongitude = -71.9675;
  static const String cuscoName = 'Cusco';
}
