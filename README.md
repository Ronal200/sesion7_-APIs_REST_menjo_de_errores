# Sesión 7 - APIs REST y manejo de errores

- Aplicativo de finanzas personales desarrollado en Flutter para el curso **Desarrollo de Software II (IF616BIN)**.
- Este documento cierra la **base del entregable D4**: servicio externo integrado (Open-Meteo), estados de carga, éxito y error, reintentos, claves con `--dart-define`, pruebas con `MockClient` y evidencia de servidor apagado.

| Dato | Detalle |
| :--- | :--- |
| Estudiante | Ronal Franklin Choquenaira Garcia |
| Escuela | Ingeniería Informática y de Sistemas — UNSAAC |
| Semestre | 2026-II |
| Docente | Mtro. Ing. Yover Collantes Valer |
| Sesión | 7 — APIs REST y manejo de errores (30/11/2026) |
| Entregable | Base de D4 — servicio externo integrado, errores y evidencias |
| Rama | `sesion-07` |
| Repositorio | _(completar con la URL del repositorio en GitHub)_ |
| Stack | Flutter _3.47.5_ · Dart _3.13.4_ · flutter_bloc 9.1.1 · http 1.6.0 · cloud_firestore 7.2.0 |

---

## 1. Qué se construyó

Una tarjeta de **clima de Cusco** en el panel de Wallet UNSAAC, alimentada por la API REST pública de Open-Meteo. La tarjeta muestra los estados inicial, carga, éxito y error, con botón de reintento. Si el servicio falla, la billetera no se bloquea: el saldo y los movimientos siguen funcionando.

| Archivo | Acción | Propósito |
|---|---|---|
| `pubspec.yaml` | Modificar | Dependencia `http: ^1.6.0`. |
| `lib/core/config/api_config.dart` | Crear | URL base, clave y coordenadas con `String.fromEnvironment`. |
| `lib/features/weather/domain/entities/weather.dart` | Crear | Entidad del clima. |
| `lib/features/weather/domain/failures/weather_failure.dart` | Crear | Motivos de error y mensajes. |
| `lib/features/weather/domain/repositories/weather_repository.dart` | Crear | Contrato del clima. |
| `lib/features/weather/data/open_meteo_mapper.dart` | Crear | JSON → `Weather`. |
| `lib/features/weather/data/repositories/open_meteo_weather_repository.dart` | Crear | HTTP, timeout y reintentos. |
| `lib/features/weather/presentation/blocs/weather/weather_event.dart` | Crear | Eventos. |
| `lib/features/weather/presentation/blocs/weather/weather_state.dart` | Crear | Estados. |
| `lib/features/weather/presentation/blocs/weather/weather_bloc.dart` | Crear | Bloc del clima. |
| `lib/features/weather/presentation/widgets/weather_card.dart` | Crear | Tarjeta de clima. |
| `lib/app.dart` | Modificar | Provider de `WeatherBloc` y repositorio inyectable. |
| `lib/features/wallet/presentation/pages/wallet_home_page.dart` | Modificar | Inserta la tarjeta en el panel. |
| `test/helpers/fake_weather_repository.dart` | Crear | Repositorio falso para pruebas del bloc y la tarjeta. |
| `test/weather_repository_test.dart` | Crear | Pruebas con `MockClient`. |
| `test/weather_bloc_test.dart` | Crear | Pruebas del bloc. |
| `test/weather_card_test.dart` | Crear | Pruebas de la tarjeta. |
| `test/features/wallet/presentation/pages/wallet_home_page_test.dart` | Modificar | Agrega `WeatherBloc` al árbol de la prueba del panel. |

---

## 2. Origen de los datos: Open-Meteo

- Servicio: **Open-Meteo**, API REST pública que no requiere clave. Documentación: <https://open-meteo.com/en/docs>.
- URL base por defecto: `https://api.open-meteo.com`, configurable con `--dart-define` (sección 5).
- Endpoint consultado (GET):

```text
https://api.open-meteo.com/v1/forecast?latitude=-13.5318&longitude=-71.9675&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code&timezone=America/Lima
```

Antes de escribir el mapper se probó la API con `curl.exe` para confirmar la estructura real de `current` y no inventar campos:

![curl a Open-Meteo](docs/img/s7/captura3.png)

*Figura 3. Respuesta real de Open-Meteo: el objeto `current` trae `time`, `temperature_2m`, `relative_humidity_2m`, `wind_speed_10m` y `weather_code`.*

---

## 3. Arquitectura y flujo de datos

```
WeatherCard ──► WeatherBloc ──► WeatherRepository (contrato) ──► OpenMeteoWeatherRepository ──► Open-Meteo
   (UI)       Loading·Ready·Failure                              http + timeout + reintentos

MovementsBloc ──► WalletRepository ──► Firestore        (fuente independiente)
```

- El **dominio** no importa `http` ni `dart:convert`: define qué es un clima, qué puede fallar y qué operación ofrece el repositorio.
- El **repositorio** concentra la red, los tiempos de espera, los reintentos y la traducción de errores. El bloc solo ve `Weather` o `WeatherException`.
- El **bloc** emite `WeatherLoading`, llama al repositorio y emite `WeatherReady` o `WeatherFailure`. No conoce HTTP ni JSON.
- Firestore y la API son **fuentes independientes**: el JSON del clima no se mezcla con `WalletRepository`. Cada fuente tiene su contrato y su tarjeta.

---

## 4. Estados de la tarjeta y evidencias de la interfaz

| Estado | Qué se ve | Evidencia |
|---|---|---|
| `WeatherInitial` | «Consulta el clima actual de Cusco.» y botón **Consultar clima**. | Figura 5 |
| `WeatherLoading` | Indicador de progreso. | Prueba `weather_bloc_test.dart` (Figura 8) |
| `WeatherReady` | Temperatura, condición y viento, con botón de actualizar. | Figura 6 |
| `WeatherFailure` | Mensaje del error y botón **Reintentar**. | Figura 9 |

El estado de carga dura unos instantes y no se capturó en pantalla; se verifica con la prueba del bloc, que comprueba la secuencia `WeatherLoading` → `WeatherReady`.

La consulta no se hace al abrir la pantalla: la inicia el usuario con el botón, para que el panel no dependa de la red al construirse.

![Estado inicial](docs/img/s7/captura5.jpg)

*Figura 5. Tarjeta «Clima en Cusco» en estado inicial, entre la lista de movimientos y la tarjeta de Firebase.*

![Clima cargado](docs/img/s7/captura6.jpg)

*Figura 6. Estado de éxito: temperatura, condición (Llovizna) y viento.*

---

## 5. Claves y configuración con `--dart-define`

`lib/core/config/api_config.dart` lee la URL base y la clave con `String.fromEnvironment`, de modo que **nunca se escriben en el código ni en el repositorio**. Open-Meteo no requiere clave; el campo `OPEN_METEO_API_KEY` queda listo para un servicio que sí la necesite (si no está vacío, el repositorio envía `Authorization: Bearer <clave>`). Las coordenadas y el nombre de Cusco viven en `ApiConfig`, no dispersos en la interfaz.

```bash
# URL por defecto (Open-Meteo)
flutter run --dart-define=OPEN_METEO_BASE_URL=https://api.open-meteo.com

# Host inválido para simular el servidor apagado
flutter run --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example

# Clave (nunca se escribe en el código ni en este README)
flutter run --dart-define=OPEN_METEO_API_KEY=...
```

---

## 6. Errores y reintentos

### 6.1. Tabla de errores y mensajes

El repositorio revisa el código HTTP **antes** de decodificar el cuerpo y traduce cada fallo a un `WeatherFailureReason`:

| Situación | Motivo (`WeatherFailureReason`) | Mensaje en la interfaz | ¿Reintento automático? |
|---|---|---|---|
| Sin red / host inaccesible | `network` | «Sin conexión. Revisa tu red e inténtalo de nuevo.» | Sí |
| Tiempo agotado (8 s) | `timeout` | «El servicio tardó demasiado. Inténtalo de nuevo.» | Sí |
| HTTP 401 o 403 | `unauthorized` | «El servicio rechazó la credencial de acceso.» | No |
| HTTP 404 | `notFound` | «No se encontró el recurso solicitado.» | No |
| HTTP 5xx | `server` | «El servicio externo no está disponible en este momento.» | Sí |
| JSON inválido o estructura inesperada | `invalidResponse` | «La respuesta del servicio no tiene el formato esperado.» | No |
| Otro código HTTP | `unknown` | «Ocurrió un error inesperado. (HTTP <código>)» | No |

### 6.2. Política de reintentos

- **Un reintento automático** (`maxRetries = 1`) con espera de 400 ms, solo para fallos transitorios: red, tiempo agotado y errores 5xx.
- **No se reintenta** un 401/403 (la credencial no se corrige reintentando), un 404 ni una respuesta con formato inválido.
- Después del reintento automático, **decide el usuario** con el botón **Reintentar** (evento `WeatherRetryRequested`).
- El bloc ignora una nueva solicitud mientras ya está en `WeatherLoading`, para no lanzar consultas duplicadas.

---

## 7. Evidencia de servidor apagado

Procedimiento: se forzó el fallo del servicio (URL inválida o red desconectada), se pulsó **Consultar clima**, se verificó el mensaje de error y el botón **Reintentar**, se comprobó que el saldo y los movimientos seguían funcionando y finalmente se volvió a la URL correcta para reintentar.

![Error de red](docs/img/s7/captura9.jpg)

*Figura 9. Servicio caído: mensaje «Sin conexión…» y botón **Reintentar**.*

![Saldo y movimientos operativos](docs/img/s7/captura10.jpg)

*Figura 10. En esa misma ejecución, el saldo (S/ 1,500.00) y los movimientos siguen funcionando.*

![Reintento exitoso](docs/img/s7/captura11.jpg)

*Figura 11. Con el servicio disponible de nuevo, el reintento muestra el clima.*

**Por qué la billetera no se bloquea.** El panel tiene dos fuentes independientes: `MovementsBloc` lee Firestore y `WeatherBloc` lee Open-Meteo. Cada una tiene su propio bloc, su contrato y su tarjeta. Un fallo del clima solo cambia el estado de `WeatherBloc` a `WeatherFailure`; no toca a `MovementsBloc` ni a `WalletRepository`. Además, la consulta no se lanza al construir la pantalla, así que el panel nunca espera a la red para dibujarse.

---

## 8. Firestore y servicio externo juntos

![Panel completo](docs/img/s7/captura12.jpg)

*Figura 12. El panel combina movimientos (Firestore), clima (Open-Meteo) y estado de Firebase, sin acoplarlos.*

---

## 9. Retos de ampliación

Pendientes. Esta sección se actualizará al completarlos.

| Reto | Estado |
|---|---|
| Reto 1 — Segunda fuente REST (intermedio) | Pendiente |
| Reto 2 — Caché de la última respuesta (intermedio) | Pendiente |
| Reto 3 — Servicio autenticado (avanzado) | Pendiente |

---

## 10. Pruebas

```bash
flutter analyze
flutter test
```

| Tipo | Archivo | Pruebas |
|---|---|---|
| Repositorio con `MockClient`: 200 con JSON válido, 500 con reintento, 401 sin reintento, JSON inválido, tiempo agotado y falla de red | `test/weather_repository_test.dart` | 6 |
| Bloc: consulta con éxito (carga y clima) y error traducido | `test/weather_bloc_test.dart` | 2 |
| Tarjeta: muestra el clima y permite actualizar; muestra error y reintenta | `test/weather_card_test.dart` | 2 |

`MockClient` evita la red real y hace deterministas los errores. El bloc se prueba con un repositorio falso (`FakeWeatherRepository`); la tarjeta, con un `WeatherBloc` y el mismo falso, verificando el mensaje de error y que el reintento vuelva a llamar al repositorio.

![Base verde de la sesión 6](docs/img/s7/captura1.png)

*Figura 1. Punto de partida: `flutter analyze` sin observaciones y 134 pruebas aprobadas.*

![flutter pub get](docs/img/s7/captura2.png)

*Figura 2. `flutter pub get` con `http 1.6.0` resuelto.*

![flutter analyze tras los pasos 3 a 6](docs/img/s7/captura4.png)

*Figura 4. `flutter analyze` sin observaciones tras crear configuración, dominio, mapper y repositorio.*

![Pruebas del repositorio](docs/img/s7/captura7.png)

*Figura 7. Pruebas del repositorio con `MockClient`: +6 aprobadas.*

![Pruebas del bloc y la tarjeta](docs/img/s7/captura8.png)

*Figura 8. Pruebas del bloc y de la tarjeta: +4 aprobadas.*

![Análisis y pruebas finales](docs/img/s7/captura13.png)

*Figura 13. `flutter analyze` sin observaciones y `flutter test` con 144 pruebas aprobadas.*

```text
Analyzing wallet_unsaac...
No issues found! (ran in 44.5s)

00:33 +144: All tests passed!
```

![git log](docs/img/s7/captura14.png)

*Figura 14. Historial de git.*

---

## 11. Lista de verificación de D4

- [✓] Servicio externo integrado (Figuras 5, 6 y 12).
- [✓] JSON transformado a dominio (`OpenMeteoMapper`; Figuras 3, 6 y 7).
- [✓] Estados de carga, éxito y error (Figuras 5, 6 y 9; la carga se verifica con la prueba de la Figura 8).
- [✓] Reintento manual y automático acotado (Figuras 9 y 11; prueba de 500 con reintento, Figura 7).
- [✓] Claves con `--dart-define` (sección 5, `ApiConfig`).
- [✓] Servidor apagado documentado (Figuras 9, 10 y 11).
- [✓] Firestore y API desacoplados (Figura 12).
- [✓] Pruebas de repositorio, bloc y tarjeta (Figuras 7, 8 y 13).
- [✓] `flutter analyze` y `flutter test` en verde (Figuras 4 y 13).
- [✓] README y evidencias.

---

## 12. Decisiones de diseño y diferencias con la guía

- **`http` en lugar de `dart:io`:** `HttpClient` de `dart:io` es más verboso; `http` es multiplataforma y permite sustituir el cliente por `MockClient` en las pruebas.
- **Consulta iniciada por el usuario:** el botón **Consultar clima** evita que el panel dependa de la red al construirse. La consulta automática queda para una sesión posterior.
- **No se reintenta un 401:** la credencial no es válida y reintentar no la corrige.
- **Clima fuera de Firestore:** es un dato externo y perecedero, no la fuente de verdad financiera.
- **Repositorio falso de pruebas:** la guía importa `helpers/fake_weather_repository.dart` sin mostrar su código; se escribió como un repositorio con `result`, `error` y contador `calls`.
- **Prueba del panel ajustada:** `wallet_home_page_test.dart` monta `WalletHomePage` sin la app, por lo que se le agregó un `WeatherBloc` con el repositorio falso para que la nueva tarjeta tenga su proveedor.
- **Cantidad de pruebas:** la guía indica 61 pruebas en la base y 71 al final. El proyecto conserva las pruebas de sesiones anteriores y retos (134), por lo que el total pasa a **144** (134 + 10 nuevas). Se muestra en la Figura 13.

---

## 13. Cómo ejecutar

```bash
git switch sesion-07
flutter pub get
flutter analyze
flutter test
flutter run
```

Con una URL distinta (por ejemplo, para simular el servidor apagado):

```bash
flutter run --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example
```


## 14. Declaración de uso de IA

Declaro que utilicé Claude para consulta de revisión de errores. Las decisiones de diseño, las pruebas y la explicación son propias.
