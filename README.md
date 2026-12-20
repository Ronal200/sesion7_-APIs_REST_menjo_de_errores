# Sesión 7 - APIs REST y manejo de errores

- Aplicativo de finanzas personales desarrollado en Flutter para el curso **Desarrollo de Software II (IF616BIN)**.
- Este documento cierra la **base del entregable D4** (servicio externo, estados de carga, éxito y error, reintentos, claves con `--dart-define`, pruebas con `MockClient` y evidencia de servidor apagado) y los **tres retos de ampliación** de la guía.

| Dato | Detalle |
| :--- | :--- |
| Estudiante | Ronal Franklin Choquenaira Garcia |
| Escuela | Ingeniería Informática y de Sistemas, UNSAAC |
| Semestre | 2026-II |
| Docente | Mtro. Ing. Yover Collantes Valer |
| Sesión | 7: APIs REST y manejo de errores (30/11/2026) |
| Entregable | Base de D4 y retos 1, 2 y 3 |
| Rama | `main` |
| Repositorio | _(completar con la URL del repositorio en GitHub)_ |
| Stack | Flutter 3.47.5 · Dart 3.13.4 · flutter_bloc 9.1.1 · http 1.6.0 · cloud_firestore 7.2.0 |
| Verificación | `flutter analyze` sin observaciones · 157 pruebas aprobadas |

---

## 1. Qué se construyó

> **En palabras simples.** Wallet UNSAAC es una alcancía digital en el celular. En esta sesión le pusimos tres ventanitas que le preguntan cosas a internet: qué tiempo hace en Cusco, cuántos soles vale un dólar y qué cuenta está conectada con una llave. Si internet falla, cada ventanita avisa y la alcancía sigue funcionando.

**Base de D4:** tarjeta del clima de Cusco con datos de Open-Meteo, con los estados inicial, carga, éxito y error, y botón de reintento.

**Retos:**

| Reto | Qué hace |
|---|---|
| 1. Segunda fuente REST | Tarjeta con el tipo de cambio dólar a sol (ExchangeRate-API). |
| 2. Caché de la última respuesta | Si se cae la red, el clima muestra el último dato con la marca «Desactualizado». |
| 3. Servicio autenticado | Consulta a GitHub con una clave enviada en `Authorization: Bearer`, con mensajes distintos para 401 y 403. |

### Archivos de la base

| Archivo | Acción | Propósito |
|---|---|---|
| `pubspec.yaml` | Modificar | Dependencia `http: ^1.6.0`. |
| `lib/core/config/api_config.dart` | Crear | URL base, claves y coordenadas con `String.fromEnvironment`. |
| `lib/features/weather/domain/entities/weather.dart` | Crear | Entidad del clima. |
| `lib/features/weather/domain/failures/weather_failure.dart` | Crear | Motivos de error y mensajes. |
| `lib/features/weather/domain/repositories/weather_repository.dart` | Crear | Contrato del clima. |
| `lib/features/weather/data/open_meteo_mapper.dart` | Crear | JSON a `Weather`. |
| `lib/features/weather/data/repositories/open_meteo_weather_repository.dart` | Crear | HTTP, timeout y reintentos. |
| `lib/features/weather/presentation/blocs/weather/` (3 archivos) | Crear | Eventos, estados y bloc del clima. |
| `lib/features/weather/presentation/widgets/weather_card.dart` | Crear | Tarjeta del clima. |
| `lib/app.dart` | Modificar | Providers y repositorios inyectables. |
| `lib/features/wallet/presentation/pages/wallet_home_page.dart` | Modificar | Inserta las tarjetas en el panel. |
| `test/helpers/fake_weather_repository.dart` | Crear | Repositorio falso para pruebas. |
| `test/weather_repository_test.dart`, `weather_bloc_test.dart`, `weather_card_test.dart` | Crear | Pruebas de la base. |
| `test/features/wallet/presentation/pages/wallet_home_page_test.dart` | Modificar | Agrega los proveedores nuevos al árbol de la prueba del panel. |

### Archivos de los retos

| Archivo | Reto | Propósito |
|---|---|---|
| `lib/core/network/rest_get.dart` | 1 y 3 | GET con timeout, un reintento y errores traducidos. |
| `lib/core/fetch/fetch_state.dart`, `fetch_cubit.dart`, `fetch_card.dart` | 1 y 3 | Estados, cubit y tarjeta genéricos para una fuente externa. |
| `lib/features/exchange/` (entidad, contrato, mapper, repositorio, tarjeta) | 1 | Tipo de cambio USD a PEN. |
| `lib/features/weather/data/repositories/cached_weather_repository.dart` | 2 | Caché en memoria de la última respuesta. |
| `lib/features/account/` (entidad, contrato, repositorio, tarjeta) | 3 | Servicio autenticado de GitHub. |
| `test/fetch_cubit_test.dart`, `exchange_repository_test.dart`, `weather_cache_test.dart`, `account_repository_test.dart` | 1, 2 y 3 | Pruebas de los retos. |

---

## 2. Origen de los datos: Open-Meteo

- Servicio: **Open-Meteo**, API REST pública que no requiere clave. Documentación: <https://open-meteo.com/en/docs>.
- URL base por defecto: `https://api.open-meteo.com`, configurable con `--dart-define` (sección 5).
- Endpoint consultado (GET):

```text
https://api.open-meteo.com/v1/forecast?latitude=-13.5318&longitude=-71.9675&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code&timezone=America/Lima
```

Antes de escribir el mapper se probó la API con `curl.exe` para confirmar la estructura real de `current` y no inventar campos.

![curl a Open-Meteo](docs/img/s7/captura3.png)

*Figura 3. Respuesta real de Open-Meteo: el objeto `current` trae `time`, `temperature_2m`, `relative_humidity_2m`, `wind_speed_10m` y `weather_code`.*

---

## 3. Arquitectura y flujo de datos

```
WeatherCard ──► WeatherBloc ──► WeatherRepository (contrato) ──► [CachedWeatherRepository] ──► OpenMeteoWeatherRepository ──► Open-Meteo
   (UI)       Loading·Ready·Failure                                (Reto 2)                     http + timeout + reintentos

ExchangeCard ──► FetchCubit<ExchangeRate> ──► ExchangeRateRepository ──► ExchangeRate-API        (Reto 1)
AccountCard  ──► FetchCubit<ServiceAccount> ──► AccountRepository ────► GitHub /user + Bearer    (Reto 3)

MovementsBloc ──► WalletRepository ──► Firestore        (fuente independiente)
```

- El **dominio** no importa `http` ni `dart:convert`: define qué es un dato, qué puede fallar y qué operación ofrece el repositorio.
- El **repositorio** concentra la red, los tiempos de espera, los reintentos y la traducción de errores. El bloc o el cubit solo ven el dato o una `WeatherException`.
- Cada fuente tiene su propio contrato, su propio bloc o cubit y su propia tarjeta. Ninguna mezcla su JSON con `WalletRepository`.

---

## 4. Estados de la tarjeta del clima

| Estado | Qué se ve | Evidencia |
|---|---|---|
| `WeatherInitial` | «Consulta el clima actual de Cusco.» y botón **Consultar clima**. | Figura 5 |
| `WeatherLoading` | Indicador de progreso. | Prueba del bloc (Figura 8) |
| `WeatherReady` | Temperatura, condición y viento, con botón de actualizar. | Figura 6 |
| `WeatherFailure` | Mensaje del error y botón **Reintentar**. | Figura 9 |

El estado de carga dura unos instantes y no se capturó en pantalla; se verifica con la prueba del bloc, que comprueba la secuencia `WeatherLoading` y luego `WeatherReady`. La consulta no se hace al abrir la pantalla: la inicia el usuario con el botón, para que el panel no dependa de la red al construirse.

![Estado inicial](docs/img/s7/captura5.jpg)

*Figura 5. Tarjeta «Clima en Cusco» en estado inicial, entre la lista de movimientos y la tarjeta de Firebase.*

![Clima cargado](docs/img/s7/captura6.jpg)

*Figura 6. Estado de éxito: temperatura, condición (Llovizna) y viento.*

---

## 5. Claves y configuración con `--dart-define`

`lib/core/config/api_config.dart` lee las direcciones y claves con `String.fromEnvironment`, de modo que **nunca se escriben en el código ni en el repositorio**.

| Variable | Uso | Valor por defecto |
|---|---|---|
| `OPEN_METEO_BASE_URL` | Dirección de Open-Meteo | `https://api.open-meteo.com` |
| `OPEN_METEO_API_KEY` | Clave opcional de Open-Meteo (se envía como `Bearer` si no está vacía) | vacío |
| `EXCHANGE_BASE_URL` | Dirección del servicio de tipo de cambio (Reto 1) | `https://open.er-api.com` |
| `GITHUB_TOKEN` | Clave del servicio autenticado (Reto 3) | vacío |

```bash
# URL por defecto de Open-Meteo
flutter run --dart-define=OPEN_METEO_BASE_URL=https://api.open-meteo.com

# Host inválido para simular el servidor apagado
flutter run --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example

# Tipo de cambio con dirección inválida (Reto 1)
flutter run --dart-define=EXCHANGE_BASE_URL=https://host-invalido.example

# Servicio autenticado con clave (Reto 3). La clave nunca se escribe en el código ni en este README.
flutter run --dart-define=GITHUB_TOKEN=...
```

---

## 6. Errores y reintentos

### 6.1. Tabla de errores y mensajes

El repositorio revisa el código HTTP **antes** de decodificar el cuerpo y traduce cada fallo a un `WeatherFailureReason`:

| Situación | Motivo | Mensaje en la interfaz | ¿Reintento automático? |
|---|---|---|---|
| Sin red o host inaccesible | `network` | «Sin conexión. Revisa tu red e inténtalo de nuevo.» | Sí |
| Tiempo agotado (8 s) | `timeout` | «El servicio tardó demasiado. Inténtalo de nuevo.» | Sí |
| HTTP 401 | `unauthorized` | «La clave de acceso no es válida o no fue configurada.» | No |
| HTTP 403 | `forbidden` | «La clave no tiene permiso para usar este recurso.» | No |
| HTTP 404 | `notFound` | «No se encontró el recurso solicitado.» | No |
| HTTP 5xx | `server` | «El servicio externo no está disponible en este momento.» | Sí |
| JSON inválido o estructura inesperada | `invalidResponse` | «La respuesta del servicio no tiene el formato esperado.» | No |
| Otro código HTTP | `unknown` | «Ocurrió un error inesperado. (HTTP código)» | No |

En la base de D4 el 401 y el 403 compartían un mensaje; en el Reto 3 se separaron para que cada uno diga algo distinto.

### 6.2. Política de reintentos

- **Un reintento automático** (`maxRetries = 1`) con espera de 400 ms, solo para fallos transitorios: red, tiempo agotado y errores 5xx.
- **No se reintenta** un 401 o 403 (reintentar no corrige la clave), un 404 ni una respuesta con formato inválido.
- Después del reintento automático decide el usuario con el botón **Reintentar**.
- El bloc ignora una nueva solicitud mientras ya está en `WeatherLoading`, para no lanzar consultas duplicadas.

---

## 7. Evidencia de servidor apagado

Procedimiento: se forzó el fallo del servicio (URL inválida o red desconectada), se pulsó **Consultar clima**, se verificó el mensaje y el botón **Reintentar**, se comprobó que el saldo y los movimientos seguían funcionando y finalmente se volvió a la URL correcta para reintentar.

![Error de red](docs/img/s7/captura9.jpg)

*Figura 9. Servicio caído: mensaje «Sin conexión…» y botón **Reintentar**.*

![Saldo y movimientos operativos](docs/img/s7/captura10.jpg)

*Figura 10. En esa misma ejecución, el saldo (S/ 1,500.00) y los movimientos siguen funcionando.*

![Reintento exitoso](docs/img/s7/captura11.jpg)

*Figura 11. Con el servicio disponible de nuevo, el reintento muestra el clima.*

**Por qué la billetera no se bloquea.** `MovementsBloc` lee Firestore y `WeatherBloc` lee Open-Meteo. Cada uno tiene su propio contrato y su propia tarjeta. Un fallo del clima solo cambia el estado de `WeatherBloc` a `WeatherFailure`; no toca a `MovementsBloc` ni a `WalletRepository`. Además, la consulta no se lanza al construir la pantalla, así que el panel nunca espera a la red para dibujarse.

---

## 8. Firestore y servicio externo juntos

![Panel completo](docs/img/s7/captura12.jpg)

*Figura 12. El panel combina movimientos (Firestore), clima (Open-Meteo) y estado de Firebase, sin acoplarlos.*

---

## 9. Retos de ampliación

Antes de empezar los retos se creó una base compartida: el motivo de error `forbidden`, la función `restGetJson` (GET con timeout, un reintento y errores traducidos) y un cubit con tarjeta genéricos (`FetchCubit` y `FetchCard`). Con eso, cada fuente nueva necesita solo su entidad, su repositorio y su tarjeta.

![Prueba del cubit genérico](docs/img/s7/captura15.png)

*Figura 15. Pruebas del cubit genérico: +2 aprobadas.*

### 9.1. Reto 1: segunda fuente REST (tipo de cambio)

> **En palabras simples.** Es como preguntar en una casa de cambio cuántos soles dan por un dólar. La app le pregunta a un servicio de internet y muestra la respuesta en una tarjeta nueva.

**Qué se hizo:** entidad `ExchangeRate`, contrato `ExchangeRateRepository`, mapper del JSON, repositorio `ErApiExchangeRateRepository`, tarjeta `ExchangeCard` y pruebas con `MockClient`. El cubit y la tarjeta genéricos muestran los estados inicial, carga, éxito y error.

**Origen y licencia:**

| Dato | Detalle |
|---|---|
| Servicio | ExchangeRate-API, acceso abierto (Open Access) |
| Dirección | `https://open.er-api.com/v6/latest/USD` |
| Clave | No requiere |
| Frecuencia | Una vez al día, con límite de uso contra abusos |
| Condiciones | Uso gratuito con atribución obligatoria a exchangerate-api.com; la tarjeta muestra esa atribución |
| Documentación y términos | <https://www.exchangerate-api.com/docs/free> y <https://www.exchangerate-api.com/terms> |
| Datos usados | `rates.PEN` y `time_last_update_unix` |

![Pruebas del tipo de cambio](docs/img/s7/captura16.png)

*Figura 16. Pruebas del repositorio con `MockClient`: +3 aprobadas (respuesta correcta, JSON sin PEN y 500 con reintento).*

![Tipo de cambio](docs/img/s7/captura17.jpg)

*Figura 17. Tarjeta «Tipo de cambio» con US$ 1 = S/ 3.473, la fecha de actualización y la atribución de la fuente.*

![Tipo de cambio con error](docs/img/s7/captura18.jpg)

*Figura 18. Con la dirección del tipo de cambio inválida, solo esa tarjeta muestra su error y su botón **Reintentar**.*

![Saldo y movimientos](docs/img/s7/captura19.jpg)

*Figura 19. En esa misma ejecución, el saldo y los movimientos siguen funcionando.*

**Criterio del reto:** la segunda fuente no rompe la primera ni el CRUD. Su falla queda dentro de su tarjeta (Figura 18), la tarjeta del clima conserva su botón y el saldo y los movimientos siguen operativos (Figura 19).

### 9.2. Reto 2: caché de la última respuesta

> **En palabras simples.** Es como anotar en un cuaderno el último clima que supimos. Si se corta internet, leemos el cuaderno y avisamos que la nota puede estar vieja.

**Qué se hizo:**

- `CachedWeatherRepository` envuelve al repositorio de Open-Meteo y guarda **en memoria** la última respuesta válida.
- Si la consulta falla por red, tiempo agotado o error del servidor y hay un dato guardado, devuelve ese dato marcado con `isStale = true`.
- Si el error es de credencial u otro motivo, no lo oculta con el dato viejo.
- La tarjeta muestra el aviso «Desactualizado: sin conexión, se muestra el último dato guardado.» y un botón **Reintentar**.

**Por qué no se guarda la API key.** El caché guarda solo el objeto `Weather` (ciudad, temperatura, viento, condición y hora), nunca las cabeceras ni la configuración. La clave se lee de `ApiConfig` en el momento de enviar la petición y no forma parte de ningún objeto guardado. Además, el caché vive solo en memoria y se borra al cerrar la app.

![Pruebas del caché](docs/img/s7/captura20.png)

*Figura 20. `flutter analyze` sin observaciones y pruebas del caché y de la tarjeta: +6 aprobadas (incluye el caso sin red).*

![Dato desactualizado](docs/img/s7/captura21.jpg)

*Figura 21. Sin red (modo avión): se muestra el último clima, el aviso «Desactualizado» y el botón **Reintentar**.*

![Dato actualizado](docs/img/s7/captura22.jpg)

*Figura 22. Con la red de vuelta, **Reintentar** trae el dato nuevo y el aviso desaparece.*

**Criterio del reto:** el usuario distingue dato actual de dato en caché. Comparar las Figuras 21 y 22 lo muestra.

### 9.3. Reto 3: servicio autenticado

> **En palabras simples.** Algunas puertas de internet piden una llave. Si la llave no sirve o no la mostramos, la puerta responde 401. Si la llave es buena pero no abre esa puerta, responde 403. La llave se guarda fuera del programa, como se guardan las llaves de casa: no se pegan en la puerta.

**Qué se hizo:**

- Servicio elegido: **GitHub**, consulta `GET https://api.github.com/user`, gratuita y con autenticación por clave.
- La clave se inyecta con `--dart-define=GITHUB_TOKEN=...` y se envía como `Authorization: Bearer`. Si la clave está vacía, no se envía la cabecera y GitHub responde 401.
- 401 y 403 tienen motivos y mensajes distintos (sección 6.1). Ninguno de los dos se reintenta.
- La tarjeta «Servicio autenticado» muestra la cuenta conectada, nunca la clave.

**Cómo restringir y rotar la clave:**

1. Crear un token de acceso personal **de permisos mínimos** (en GitHub: *Settings, Developer settings, Personal access tokens, Fine-grained tokens*), sin permisos extra.
2. Ponerle una **fecha de expiración corta**.
3. Para rotarla: crear una clave nueva, ejecutar la app con la nueva en `--dart-define`, y **eliminar la anterior** en GitHub. Si una clave se filtra, se elimina de inmediato.
4. Nunca escribir la clave en el código, en el README ni en capturas.
5. Límite conocido: un valor de `--dart-define` queda dentro de la app compilada. Para una app publicada, la clave debe vivir en un servidor propio y no en el celular.

![Pruebas del servicio autenticado](docs/img/s7/captura23.png)

*Figura 23. `flutter analyze` sin observaciones y pruebas del repositorio autenticado: +4 aprobadas (cabecera Bearer, 401, 403 y JSON inválido). El 403 se verifica con esta prueba.*

![Error de credencial](docs/img/s7/captura24.jpg)

*Figura 24. Sin clave configurada, GitHub responde 401 y la tarjeta muestra un mensaje claro con el botón **Reintentar**.*

![Cuenta conectada](docs/img/s7/captura25.jpg)

*Figura 25. Con una clave válida, la tarjeta muestra la cuenta conectada.*

![La clave no está en el repositorio](docs/img/s7/captura26.png)

*Figura 26. `git grep` buscando patrones de claves de GitHub: sin resultados.*

**Criterio del reto:** la clave no aparece en el repositorio (Figura 26) y el error de credencial es claro (Figura 24). La clave usada en la Figura 25 se eliminó después de la captura.

---

## 10. Pruebas

```bash
flutter analyze
flutter test
```

| Parte | Archivo | Pruebas |
|---|---|---|
| Base | `test/weather_repository_test.dart` (200, 500 con reintento, 401 sin reintento, JSON inválido, tiempo agotado, falla de red) | 6 |
| Base | `test/weather_bloc_test.dart` (éxito y error traducido) | 2 |
| Base | `test/weather_card_test.dart` (muestra el clima; muestra error y reintenta) | 2 |
| Reto 1 y 3 | `test/fetch_cubit_test.dart` (éxito y error del cubit genérico) | 2 |
| Reto 1 | `test/exchange_repository_test.dart` (200, JSON sin PEN, 500 con reintento) | 3 |
| Reto 2 | `test/weather_cache_test.dart` (3 de caché y 1 de tarjeta) | 4 |
| Reto 3 | `test/account_repository_test.dart` (Bearer, 401, 403, JSON inválido) | 4 |

El proyecto ya tenía 134 pruebas de sesiones anteriores. Sumadas las 10 de la base y las 13 de los retos, el total es **157**. La guía indica 61 y 71 porque parte de un proyecto con menos pruebas.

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

![Análisis y pruebas de la base](docs/img/s7/captura13.png)

*Figura 13. Al terminar la base: `flutter analyze` sin observaciones y 144 pruebas aprobadas.*

![Historial antes de los retos](docs/img/s7/captura14.png)

*Figura 14. Historial de git antes de los commits de los retos.*

![Análisis y pruebas finales](docs/img/s7/captura27.png)

*Figura 27. Al terminar los retos: `flutter analyze` sin observaciones y 157 pruebas aprobadas.*

![Commits de los retos](docs/img/s7/captura28.png)

*Figura 28. Historial de git con un commit por reto.*

```text
Analyzing wallet_unsaac...
No issues found! (ran in 10.7s)

00:41 +157: All tests passed!
```

---

## 11. Lista de verificación de D4 y retos

| N.º | Verificación | Evidencia | Cumple |
|---|---|---|---|
| 1 | Servicio externo integrado | Figuras 5, 6 y 12 | Sí |
| 2 | JSON transformado a dominio | `OpenMeteoMapper`; Figuras 3, 6 y 7 | Sí |
| 3 | Estados de carga, éxito y error | Figuras 5, 6 y 9; carga verificada con la prueba de la Figura 8 | Sí |
| 4 | Reintento manual y automático acotado | Figuras 9 y 11; prueba del 500 con reintento (Figura 7) | Sí |
| 5 | Claves con `--dart-define` | Sección 5 y `ApiConfig` | Sí |
| 6 | Servidor apagado documentado | Figuras 9, 10 y 11 | Sí |
| 7 | Firestore y API desacoplados | Figura 12 | Sí |
| 8 | Pruebas de repositorio, bloc y tarjeta | Figuras 7, 8 y 13 | Sí |
| 9 | `flutter analyze` y pruebas en verde | Figuras 4, 13 y 27 | Sí |
| 10 | README y evidencias | Este documento | Sí |
| 11 | Reto 1: segunda fuente, origen y licencia documentados | Sección 9.1; Figuras 16 a 19 | Sí |
| 12 | Reto 2: último dato con marca de desactualizado y reintento | Sección 9.2; Figuras 20 a 22 | Sí |
| 13 | Reto 3: clave fuera del repositorio, 401 y 403 con mensaje propio | Sección 9.3; Figuras 23 a 26 | Sí |

---

## 12. Decisiones de diseño y diferencias con la guía

- **`http` en lugar de `dart:io`:** `HttpClient` de `dart:io` es más verboso; `http` es multiplataforma y permite sustituir el cliente por `MockClient` en las pruebas.
- **Consulta iniciada por el usuario:** el botón **Consultar clima** evita que el panel dependa de la red al construirse.
- **No se reintenta un 401 ni un 403:** la clave no se corrige reintentando.
- **Clima fuera de Firestore:** es un dato externo y perecedero, no la fuente de verdad financiera.
- **Repositorio falso de pruebas:** la guía importa `helpers/fake_weather_repository.dart` sin mostrar su código; se escribió con `result`, `error` y un contador `calls`.
- **Prueba del panel ajustada:** `wallet_home_page_test.dart` monta `WalletHomePage` sin la app, por lo que se le agregaron los proveedores del clima, del tipo de cambio y del servicio autenticado.
- **Cubit y tarjeta genéricos en los retos:** el Reto 1 y el Reto 3 repiten el mismo patrón (pedir, esperar, mostrar o fallar), así que se resolvió una sola vez en `FetchCubit` y `FetchCard`. La base de D4 mantiene el bloc y la tarjeta propios que pide la guía.
- **Caché en memoria:** la guía permite memoria o `SharedPreferences`; se eligió memoria porque no guarda nada en el disco y es suficiente para demostrar el caso sin red.
- **Cantidad de pruebas:** 157 en lugar de las 71 de la guía, por las pruebas que el proyecto ya tenía.

---

## 13. Cómo ejecutar

```bash
git pull
flutter pub get
flutter analyze
flutter test
flutter run
```

Para simular fallos de cada fuente:

```bash
flutter run --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example
flutter run --dart-define=EXCHANGE_BASE_URL=https://host-invalido.example
```


## 14. Declaración de uso de IA

Declaro que utilicé Claude  para poder realizar la revisión de errores y generación de ejemplos de código de los retos de la sesion7. Tambien me ayude para poder tener los coamandos  necesarios para realizar la pruebas correspondiantes de cada avance que se realizo y por ultimo tambien se utilizo para poder solucionar errores que surgieron durante la aplicacion de la sesion7.
