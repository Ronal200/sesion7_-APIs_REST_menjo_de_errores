# Sesión 6 - CRUD reactivo y estados de interfaz

- Aplicativo de finanzas personales desarrollado en Flutter para el curso **Desarrollo de Software II (IF616BIN)**.
- Este documento cierra el **entregable D3**: CRUD por usuario, reglas verificadas y pruebas.

| Dato | Detalle |
| :--- | :--- |
| Estudiante | Ronal Franklin Choquenaira Garcia |
| Escuela | Ingeniería Informática y de Sistemas — UNSAAC |
| Semestre | 2026-II |
| Docente | Mtro. Ing. Yover Collantes Valer |
| Sesión | 6 — CRUD reactivo y estados de interfaz (25/11/2026) |
| Entregable | Cierre de D3 — CRUD por usuario, reglas verificadas y pruebas |
| Rama | `sesion-06` |
| Repositorio | _https://github.com/Ronal200/D3_Sesion6_Choquenaira_Garcia_Ronal_Franklin.git_ |
| Stack | Flutter _3.47.5_ · Dart _3.13.4_ · flutter_bloc 9.1.1 · cloud_firestore 7.1.0 |


---

## 1. Qué se construyó

Ciclo completo de **alta, lectura, actualización y baja** de transacciones por usuario, con una lista reactiva alimentada por `watchSummary()` y con estados de carga, vacío, datos y error.

| Archivo (`lib/features/wallet/…`) | Cambio |
|---|---|
| `domain/repositories/wallet_repository.dart` | Contrato con `updateMovement`, `watchTrash()` y `restoreMovement()`. |
| `data/repositories/in_memory_wallet_repository.dart` | Actualización por id y emisión del nuevo resumen. |
| `data/repositories/firestore_wallet_repository.dart` | Actualización del documento: envía `updatedAt` y nunca `createdAt` ni `createdBy`. |
| `presentation/blocs/movements/movements_event.dart` | `MovementUpdated`, `MovementTrashed`, `MovementsSearchChanged`, bandera `optimistic`. |
| `presentation/blocs/movements/movements_bloc.dart` | Lectura reactiva por `watchSummary()`, CRUD y rollback. |
| `presentation/blocs/movements/movements_state.dart` | `MovementsReady` con filtro y búsqueda (`visibleMovements`). |
| `presentation/widgets/movement_form_sheet.dart` | **Nuevo.** Formulario de alta y edición validado. |
| `presentation/widgets/movement_tile.dart` | Acciones de editar y eliminar (`onEdit`, `onDelete`). |
| `presentation/pages/wallet_home_page.dart` | `BlocConsumer`, `BlocSelector`, `ListView.builder`, diálogo de confirmación y estados. |
| `presentation/pages/trash_page.dart` | **Nuevo (Reto 3).** Papelera y restauración. |
| `test/movement_form_test.dart` | **Nuevo.** Estado vacío y alta desde el formulario. |
| `firestore.rules` | Aislamiento por usuario y validación de datos. |

`updateMovement` y `MovementUpdated` ya existían desde la sesión 5 y se conservaron.

---

## 2. Flujo de datos

```
UI ── evento ──► MovementsBloc ──► WalletRepository ──► Firestore
 ▲                    │                                     │
 └──── estado ◄───────┴──── watchSummary() (fuente de verdad) ◄┘
```

El **stream funciona como la fuente principal de información**, ya que la lista se actualiza cuando Firestore confirma los cambios. Esto permite mantener los datos sincronizados y evitar diferencias entre lo que muestra la interfaz y lo que está guardado en Firestore.

MovementsBloc mantiene la suscripción de `watchSummary()` y utiliza un contador (_generation) para ignorar eventos de suscripciones anteriores cuando se vuelve a ejecutar MovementsStarted, por ejemplo, al reintentar la carga. Además, la suscripción se cancela en close(), permitiendo que BlocProvider libere los recursos cuando se cierra la pantalla.

---

## 3. Estados de interfaz

Un resultado vacío es `MovementsReady` con cero elementos, no un estado aparte: no es un error ni una carga.

| Estado | Qué se ve | Evidencia |
|---|---|---|
| `MovementsLoading` | Indicador de progreso y «Cargando saldo...». | Figura 1 |
| `MovementsReady` vacío | «Todavía no registraste movimientos.» y botón `+`. | Figura 2 |
| `MovementsReady` con datos | Saldo, filtros, búsqueda y lista. | Figura 5 |
| `MovementsFailure` sin datos | Vista de error con **Reintentar**. | Figura 3 |
| `MovementsFailure` con datos | La lista se conserva y aparece un `SnackBar` con **Reintentar**. | Prueba `wallet_failure_snackbar_test.dart` |

**Estado de carga.** Para capturarlo se sustituyó temporalmente el repositorio por `LoadingWalletRepository` (tarda 15 s en emitir). El cambio se revirtió y no está en el repositorio.

![Estado de carga](docs/img/ev01_carga.jpg)

*Figura 1. Estado de carga.*

**Estado vacío.** Usuario recién registrado, sin movimientos.

![Estado vacío](docs/img/ev02_vacio.jpg)

*Figura 2. Estado vacío con acción para crear.*

**Estado de error.** Se usó temporalmente `FailingWalletRepository`, que emite un error en el stream.

![Estado de error](docs/img/ev03_error.jpg)

*Figura 3. Estado de error con reintento.*

---

## 4. CRUD por usuario

La ruta del modelo es `users/{uid}/transactions/{txId}`. Cada usuario solo ve y modifica su propia colección.

### 4.1. Alta (Create)

El botón + abre una ventana modal (showModalBottomSheet) donde se muestra el formulario para registrar un movimiento. Al guardar, el formulario devuelve un objeto Movement sin comunicarse directamente con el bloc. De esta manera, la pantalla se encarga de decidir si debe enviar MovementAdded o MovementUpdated, según corresponda.

![Formulario de alta](docs/img/ev04_form_alta.jpg)

*Figura 4. Formulario de alta con datos válidos.*

![Lista con datos](docs/img/ev05_lista_datos.jpg)

*Figura 5. Lista reactiva y saldo después del alta.*

![Documento en Firestore](docs/img/ev06_firestore_alta.png)

*Figura 6. Documento creado en `users/{uid}/transactions` (Firebase Console).*

### 4.2. Lectura (Read)

La lista se pinta desde `watchSummary()`. El saldo se calcula en el dominio (`WalletSummary`), no en la interfaz:

```dart
double get income => movements
    .where((movement) => movement.isIncome)
    .fold(0, (total, movement) => total + movement.amount);

double get expenses => movements
    .where((movement) => !movement.isIncome)
    .fold(0, (total, movement) => total + movement.amount);

double get balance => income - expenses;
```

![WalletSummary](docs/img/ev07_codigo_walletsummary.png)

*Figura 7. Saldo calculado en el dominio (`wallet_summary.dart`).*

### 4.3. Actualización (Update)

El botón con el icono de lápiz permite editar cada movimiento utilizando el mismo formulario, pero con sus datos previamente cargados. Al guardar los cambios, se actualiza el campo updatedAt, mientras que createdAt y createdBy se mantienen sin modificaciones.

![Formulario de edición](docs/img/ev08_form_edicion.jpg)

*Figura 8. Formulario de edición con los datos precargados.*

![Firestore tras editar](docs/img/ev09_firestore_edicion.png)

*Figura 9. Documento actualizado: cambia `updatedAt`; `createdAt` y `createdBy` se mantienen.*

### 4.4. Baja (Delete)

Al seleccionar eliminar, se muestra un cuadro de confirmación (AlertDialog) para evitar borrar movimientos por accidente. Si el usuario acepta, se envía MovementTrashed, que registra deletedAt (borrado lógico, Reto 3). De esta manera, el movimiento desaparece de la lista principal, pero puede recuperarse posteriormente desde la papelera.

![Confirmación de eliminación](docs/img/ev10_dialogo_eliminar.jpg)

*Figura 10. Diálogo de confirmación antes de eliminar.*

![Papelera](docs/img/ev11_papelera.jpg)

*Figura 11. Movimiento eliminado visible en la papelera.*

![Documento con deletedAt](docs/img/ev12_firestore_deletedat.png)

*Figura 12. El documento conserva su id y tiene el campo `deletedAt`.*

### 4.5. Aislamiento entre usuarios

![Usuario B sin datos de A](docs/img/ev13_usuario_b.jpg)

*Figura 13. El usuario B inicia sesión y no ve los movimientos del usuario A.*

![Dos usuarios en Firestore](docs/img/ev14_firestore_dos_usuarios.png)

*Figura 14. Colecciones separadas por UID en Firestore.*

---

## 5. Formulario validado

El mismo formulario sirve para alta y edición, con las mismas validaciones. No se cierra hasta que los datos son válidos.

| Caso | Resultado |
|---|---|
| Título vacío | «Escribe un título.» |
| Título de más de 120 caracteres | «Máximo 120 caracteres.» |
| Categoría vacía | «Escribe una categoría.» |
| Monto vacío o no numérico | «Ingresa un monto mayor que 0.» |
| Monto igual a 0 | «Ingresa un monto mayor que 0.» |
| Monto negativo | «Ingresa un monto mayor que 0.» |

![Validaciones](docs/img/ev15_validacion.jpg)

*Figura 15. Mensajes de validación (título vacío y monto 0 o negativo).*

---

## 6. Widgets de BLoC y lista eficiente

- BlocConsumer<MovementsBloc, MovementsState>: Se encarga de mostrar los diferentes estados de la pantalla y también presenta un SnackBar cuando ocurre un error (MovementsFailure). Con listenWhen se evita que el mismo mensaje de error aparezca varias veces.

- BlocSelector: Permite que el saldo, los filtros y la lista se actualicen únicamente cuando cambia la información que utiliza cada uno, evitando reconstrucciones innecesarias.

- ListView.builder con ValueKey('movement_<id>'): Permite cargar solo los elementos visibles y mantener correctamente su estado al eliminar o reordenar movimientos. Se utiliza el id en lugar del índice porque es único y se mantiene estable.

![BlocConsumer y BlocSelector](docs/img/ev16_codigo_bloc.png)

*Figura 16. `BlocConsumer` y `BlocSelector` en `wallet_home_page.dart`.*

![ListView.builder con claves](docs/img/ev17_codigo_listview.png)

*Figura 17. `ListView.builder` con `ValueKey` por movimiento.*

---

## 7. Reglas de seguridad

Se mantiene la regla de la sesión 5, que incluye la validación pedida en la guía y además los campos de auditoría (`createdAt`, `updatedAt`, `createdBy`, `deletedAt`).

| Caso | Resultado esperado |
|---|---|
| Usuario A crea un movimiento válido | Permitido |
| Usuario B lee la colección de A | `permission-denied` |
| Usuario sin sesión lee | Denegado |
| Monto negativo | Rechazado |
| Tipo desconocido | Rechazado |
| Campos no permitidos | Rechazado |
| Falsificar o cambiar `createdBy` / `createdAt` | Rechazado |
| B borra el movimiento de A | Denegado |

### 7.1. Verificación automatizada (emulador de Firestore)

```bash
cd tool/rules_test
npm install
npm test
```

```text
PS C:\Users\LANGUI01\Desktop\Se-2026-II\DesarroloSoftware\sesion6_unidad2\entregables\wallet_unsaac\tool\rules_test>  npm test

> test
> firebase emulators:exec --only firestore --project wallet-unsaac "node --test rules.test.js"

i  emulators: Starting emulators: firestore
i  firestore: Firestore Emulator logging to firestore-debug.log
+  firestore: Firestore Emulator was started in standard edition.
+  firestore: Firestore Emulator UI websocket is running on 9150.
i  Running script: node --test rules.test.js
▶ aislamiento por usuario
  ✔ A lee su colección (987.7928ms)
  ✔ B no lee la colección de A (108.3062ms)
  ✔ A no lee la colección de B (92.713ms)
  ✔ un usuario sin sesión no lee nada (77.5703ms)
[2026-12-08T02:55:22.561Z]  @firebase/firestore: Firestore (11.10.0): GrpcConnection RPC 'Write' stream 0x5a08d6da error. Code: 7 Message: 7 PERMISSION_DENIED: 
false for 'create' @ L49, false for 'update' @ L57
  ✔ B no escribe en la colección de A (62.5101ms)
✔ aislamiento por usuario (3012.2002ms)
▶ validación de datos
  ✔ acepta un documento válido (128.5566ms)
[2026-12-08T02:55:22.745Z]  @firebase/firestore: Firestore (11.10.0): GrpcConnection RPC 'Write' stream 0x5a08d6dc error. Code: 7 Message: 7 PERMISSION_DENIED: 
false for 'create' @ L49, false for 'update' @ L57
  ✔ rechaza monto negativo (54.3462ms)
[2026-12-08T02:55:22.783Z]  @firebase/firestore: Firestore (11.10.0): GrpcConnection RPC 'Write' stream 0x5a08d6dd error. Code: 7 Message: 7 PERMISSION_DENIED: 
false for 'create' @ L49, false for 'update' @ L57
  ✔ rechaza tipo inválido (37.4887ms)
[2026-12-08T02:55:22.830Z]  @firebase/firestore: Firestore (11.10.0): GrpcConnection RPC 'Write' stream 0x5a08d6de error. Code: 7 Message: 7 PERMISSION_DENIED: 
false for 'create' @ L49, false for 'update' @ L57
  ✔ rechaza campos extra (47.477ms)
[2026-12-08T02:55:22.891Z]  @firebase/firestore: Firestore (11.10.0): GrpcConnection RPC 'Write' stream 0x5a08d6df error. Code: 7 Message: 7 PERMISSION_DENIED: 
false for 'create' @ L49, evaluation error at L57:26 for 'update' @ L57, false for 'create' @ L49
  ✔ rechaza createdBy falsificado (61.1552ms)
✔ validación de datos (330.3174ms)
[2026-12-08T02:55:22.983Z]  @firebase/firestore: Firestore (11.10.0): GrpcConnection RPC 'Write' stream 0x5a08d6e1 error. Code: 7 Message: 7 PERMISSION_DENIED: 
evaluation error at L57:26 for 'update' @ L57, false for 'update' @ L57
▶ auditoría y borrado
  ✔ no permite cambiar createdBy (90.7876ms)
[2026-12-08T02:55:23.065Z]  @firebase/firestore: Firestore (11.10.0): GrpcConnection RPC 'Write' stream 0x5a08d6e3 error. Code: 7 Message: 7 PERMISSION_DENIED: 
evaluation error at L57:26 for 'update' @ L57, false for 'update' @ L57
  ✔ no permite cambiar createdAt (80.9963ms)
  ✔ A elimina su movimiento (82.5861ms)
[2026-12-08T02:55:23.222Z]  @firebase/firestore: Firestore (11.10.0): GrpcConnection RPC 'Write' stream 0x5a08d6e7 error. Code: 7 Message: 7 PERMISSION_DENIED: 
false for 'delete' @ L45
  ✔ B no elimina el movimiento de A (76.1338ms)
✔ auditoría y borrado (331.4473ms)
ℹ tests 14
ℹ suites 3
ℹ pass 14
ℹ fail 0
ℹ cancelled 0
ℹ skipped 0
ℹ todo 0
ℹ duration_ms 4258.7858
+  Script exited successfully (code 0)
i  emulators: Shutting down emulators.
i  firestore: Stopping Firestore Emulator
!  Firestore Emulator has exited upon receiving signal: SIGINT
i  hub: Stopping emulator hub
i  logging: Stopping Logging Emulator
```

![npm test de reglas](docs/img/ev18_reglas_npm.png)

*Figura 18. Pruebas de reglas en verde (`tool/rules_test/rules.test.js`).*

### 7.2. Monitor de solicitudes del emulador

![Requests del emulador](docs/img/ev19_reglas_emulador.png)

*Figura 19. Solicitudes permitidas y denegadas en el Emulator UI.*

### 7.3. Simulador de reglas (Firebase Console)

![Rules Playground — lectura denegada](docs/img/ev20_reglas_playground.png)

*Figura 20. Usuario B intentando leer la colección del usuario A: denegado.*

---

## 8. Retos de ampliación

**Reto 1 - Actualización optimista:** Al utilizar optimistic: true, la lista se actualiza inmediatamente sin esperar la confirmación. Si ocurre un error en el repositorio, se recuperan los datos anteriores mediante rollbackTo. Además, se muestra el mensaje «Sincronizando…» usando isSaving. El funcionamiento del rollback se comprueba en movements_bloc_test.dart.

**Reto 2 - Búsqueda y filtro:** Se agregó un buscador por título o categoría y filtros para mostrar todos los movimientos, ingresos o egresos mediante ChoiceChip. El filtrado se realiza en memoria con visibleMovements, sin necesidad de agregar consultas ni índices a Firestore. También se diferenciaron los estados «sin datos» y «sin coincidencias» para evitar confusiones cuando no hay resultados.

![Búsqueda y filtro](docs/img/ev21_busqueda.jpg)

*Figura 21. Búsqueda y filtro por tipo.*

**Reto 3 — Papelera y restauración.** `deletedAt` marca el borrado lógico y la lista activa lo oculta. `TrashPage` muestra los eliminados y `restoreMovement` borra `deletedAt` conservando el id. La papelera se lee con la misma consulta ordenada y se filtra en el cliente, sin índice compuesto nuevo.

![Restauración](docs/img/ev22_restaurar.jpg)

*Figura 22. Movimiento restaurado (vuelve a la lista con el mismo id).*

---

## 9. Pruebas

```bash
flutter analyze
flutter test
```

| Tipo | Archivo |
|---|---|
| Bloc (CRUD, errores, rollback, búsqueda, papelera) | `test/features/wallet/presentation/blocs/movements/movements_bloc_test.dart` |
| Widget: estado vacío y alta desde el formulario | `test/movement_form_test.dart` |
| Widget: búsqueda y filtro | `test/search_filter_test.dart` |
| Widget: papelera | `test/features/wallet/presentation/pages/trash_page_test.dart` |
| Widget: error con `SnackBar` | `test/features/wallet/presentation/pages/wallet_failure_snackbar_test.dart` |
| Repositorio: ciclo eliminar–restaurar | `test/features/wallet/data/repositories/in_memory_wallet_repository_papelera_test.dart` |
| Reglas de Firestore | `tool/rules_test/rules.test.js` |

```text
Analyzing wallet_unsaac...                                              
No issues found! (ran in 13.0s)
```

![flutter analyze](docs/img/ev23_analyze.png)

*Figura 23. `flutter analyze` sin observaciones.*


![flutter test](docs/img/ev24_test_total.png)

*Figura 24. Todas las pruebas aprobadas.*
```text
00:54 +134: All tests passed! 
```

![Pruebas del bloc](docs/img/ev25_test_bloc.png)

*Figura 25. Pruebas del bloc.*

![Pruebas de widget](docs/img/ev26_test_widget.png)

*Figura 26. Pruebas de widget (estado vacío y alta desde el formulario).*

---

## 10. Lista de verificación de D3

- [✓] CRUD por usuario (Figuras 4–14).
- [✓] Reglas verificadas con dos usuarios (Figuras 13, 14 y 18–20).
- [✓] Estados de carga, vacío y error (Figuras 1–3).
- [✓] Formulario validado: título vacío, monto 0 y monto negativo (Figura 15).
- [✓] Eliminación con confirmación (Figura 10).
- [✓] Saldo calculado en dominio, `WalletSummary` (Figura 7).
- [✓] Lista con `ListView.builder` y claves (Figura 17).
- [✓] Pruebas de bloc y de widget (Figuras 24–26).
- [✓] `flutter analyze` y `flutter test` en verde (Figuras 23 y 24).
- [✓] README y evidencias.

---

## 11. Decisiones de diseño y diferencias con la guía

- Suscripción al stream: Se utilizó StreamSubscription en MovementsBloc en lugar de emit.forEach, controlando las lecturas y cancelándolas en close() para evitar suscripciones anteriores.

- Eliminación lógica: El botón eliminar envía el movimiento a la papelera (MovementTrashed, deletedAt), permitiendo restaurarlo. Para eliminarlo definitivamente se mantiene MovementRemoved.

- Pesimista y optimista: La lectura espera la confirmación del stream (pesimista), mientras que el registro y la edición utilizan optimistic: true (Reto 1), revirtiendo los cambios si ocurre un error.

- Cantidad de pruebas: La guía indica 61 pruebas como referencia, pero el proyecto incluye pruebas adicionales de sesiones anteriores y retos. El total se muestra en la Figura 24.

---

## 12. Cómo ejecutar

```bash
flutter pub get
flutter run
```

---

## 13. Declaración de uso de IA

Declaro que utilicé la inteligencia artificial Claude como herramienta de apoyo para comprender cómo y dónde implementar correctamente cada código. Tambien para generar algunos fragmentos de código, crear ejemplos para resolver los retos, realizar pruebas y corregir errores de compatibilidad. Sin embargo, también desarrollé pruebas por cuenta propia para comprobar el funcionamiento de las implementaciones y asegurarme de que todo trabajara correctamente.

---


