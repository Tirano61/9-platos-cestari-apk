# Conexión de los platos por BLE

## Contexto

Hoy cada plato llega por WiFi: un puerto UDP por plato, y cero y calibración a su IP. Se agrega Bluetooth LE con equipos de **dos canales**: una conexión trae dos celdas, salvo el enganche, que va solo. El operador tiene que seguir viendo las 9 celdas igual que hoy.

Después (fuera de este plan) la cantidad de celdas va a ser seleccionable de 4 a 9, así que lo nuevo no puede depender de que sean 9.

**Decidido con Darío**
- Selector general WiFi / Bluetooth. WiFi queda por defecto y sin cambios.
- Pares por juego: canal 1 = IZQ, canal 2 = DER. Son 5 conexiones.
- El peso del canal 2 llega en `peso2`, dentro del mismo JSON.
- Comandos del canal 2: los mismos con un `2`: `AT+CERO2`, `AT+CELDACFG2?`.
- `main` no se toca hasta que todo funcione.

## Ramas

`conexionBLE` ya es la rama default en GitHub y está al día (igual que `main`). Cada paso: rama nueva desde `conexionBLE` actualizada → commits → Darío hace push, PR y merge **a `conexionBLE`** → pull → paso siguiente. Al final, un PR `conexionBLE` → `main`.

## Diseño

```
PesoController (uno por plato: timer, registro máx/mín, estado Rx)
      │ usa
FuentePeso (interfaz) ──┬── FuenteUdp  (código UDP actual, movido)
                        └── FuenteBle  (plato → equipo + canal)
                                 │ comparten la conexión
                            ServicioBle (una conexión por equipo)
```

- **Pantallas de pesaje, ensayo, alarma, historial y exportación no cambian**: siguen leyendo los 9 `PesoController`.
- **Relación plato ↔ equipo/canal en un solo lugar**, `lib/config/platos.dart`: plato 1 → equipo 1 canal 1; 2/3 → equipo 2 canales 1/2; … 8/9 → equipo 5.
- **Equipos guardados en filas, no en columnas**: con 4 a 9 celdas no hay que cambiar el esquema.
- **Se guarda la dirección (MAC) y el nombre** del equipo. La app vieja usaba solo el nombre, que se puede repetir.
- Se reutiliza lo ya resuelto en la capa BLE vieja (commit `8f99b98^`: `ble_scale_service.dart`, `ble_scale_parser.dart`, `dialog_scan_ble.dart`): permisos, un intento de conexión por vez, límite de escaneos de Android y descarte de intentos viejos. Cambia de "por plato" a "por equipo".

**Reglas a cuidar**
- Si llega `peso` pero no `peso2` (firmware actual), la celda DER queda "Desconectado" y **su timer no debe cortar la conexión** que usa la IZQ. Solo se reconecta si el equipo entero no manda tramas.
- Un `peso` nulo o no numérico se descarta: no se muestra como 0.
- A una celda que no está recibiendo peso no se le manda cero. Así `AT+CERO2` no llega a un firmware de un canal.

## Pasos (un PR cada uno)

### 1. `protocoloBleDosCanales`: documentación
- `docs/protocolo_ble.md` (hoy sin commitear): agregar `peso2`, `AT+CERO2`, `AT+CELDACFG2?` y la tabla equipo/canal/celda, marcando qué está confirmado y qué falta.
- `docs/plan_ble.md`: este plan y las preguntas para firmware.
- `CLAUDE.md`: rama base `conexionBLE` mientras dure el trabajo.

### 2. `fuentePeso`: separar el UDP de `PesoController`
- Nuevos `lib/domain/ports/fuente_peso.dart` y `lib/data/udp/fuente_udp.dart`; se ajusta `lib/Controllers/peso_controller.dart`.
- Refactor sin cambios visibles. Conviene probarlo con las balanzas WiFi antes de seguir.
- Test: `PesoController` con una fuente falsa (recibe, se desconecta a los 5 s, reconecta).

### 3. `configBle`: datos y parser
- `lib/config/platos.dart`: equipo y canal de cada plato.
- Base **v5**: columna `tipo_conexion` en `tconfig` (por defecto `udp`) y tabla `tequipos_ble` (`equipo`, `direccion`, `nombre`). La migración conserva puertos y ensayos.
- `ConfigModel`, `ConfigController`, `ServiceConfig` y su interfaz.
- `lib/data/ble/ble_scale_parser.dart`: un JSON → una lectura por canal presente.
- Tests: relación plato/canal, migración, modelo y parser (con y sin `peso2`, nulos, JSON inválido).

### 4. `servicioBle`: conexión y recepción
- Dependencias `flutter_blue_plus: ^1.36.8` y `device_info_plus: ^9.1.2`, las líneas que ya usó la app. Instalarlas ya está aprobado. No conviene `flutter_blue_plus` 2.x: cambió de licencia BSD a una propia, con condiciones distintas para empresas.
- Permisos Bluetooth en `AndroidManifest.xml`, los mismos que se habían quitado.
- `lib/data/ble/servicio_ble.dart` y `fuente_ble.dart`. `PesoController` elige la fuente según la configuración.
- Test: dos platos comparten una conexión, y la falta de `peso2` no la corta (con conexión falsa).

### 5. `pantallaConfigBle`: elegir y vincular equipos
- `dialog_config.dart`: selector WiFi / Bluetooth. En Bluetooth, 5 filas ("Enganche", "Juego 1: J1 IZQ y J1 DER"…) con botón de buscar. No permite asignar el mismo equipo dos veces.
- `dialog_scan_ble.dart`, recuperado de la versión vieja.
- `homePage.dart`: en Bluetooth muestra el equipo en lugar del puerto, siempre por celda.
- El botón de calibrar se oculta en Bluetooth hasta el paso 7.
- **Primera prueba real completa**, con un equipo de un canal.

### 6. `ceroBle`
- `lib/helpers/comandos_plato.dart`: según la conexión, TCP como hoy, o `AT+CERO\r\n` / `AT+CERO2\r\n` por BLE. El cero general y el borrado del estático quedan iguales.
- Test: comando correcto por plato y ningún envío si la celda no recibe datos.

### 7a. `leerCalibracionBle`
- Lectura con `AT+CELDACFG?` / `AT+CELDACFG2?`. `CalibracionPage` muestra la calibración de cada celda, solo lectura.
- BLE trae 9 campos: no tiene "Corrección" ni "Kg reset hold", y suma la capacidad máxima. El formulario muestra los que correspondan.

### 7b. `enviarCalibracionBle`
- Envío con la misma trama de la respuesta. Los 9 campos son editables por BLE, con los rangos del protocolo.
- Después de enviar, la app relee la calibración y la compara: no depende de que el equipo confirme.

### 8. `manualBle`: cierre
- Manual de usuario con las capturas nuevas, versión de la app, y prueba completa antes del PR a `main`.

## Después: 4 a 9 celdas

Va en un plan propio. Antes hay que definir qué celdas existen en cada cantidad (por ejemplo, si con 4 u 8 hay enganche). Ya se sabe que habrá que tocar `cantidadPlatos` y los nombres fijos en `platos.dart`, y los 4 juegos fijos en `nueve_platos_page.dart:99`.

## Preguntas para el equipo de firmware

La lista está en [protocolo_ble.md](protocolo_ble.md#falta-definir-con-firmware). Ninguna bloquea un paso: se ajusta
al responder. La estabilidad de la celda DER sale de `estBalanza2`, observado en un equipo real.

## Riesgos

- **Máximo y mínimo por BLE**: si manda menos tramas por segundo que por WiFi, se pueden perder picos. Medido el 30/12/2026 en una maniobra de 39 s con dos equipos: unas 8 lecturas por segundo en cada celda.
- **5 conexiones BLE simultáneas**: hay que probarlas en la tablet real.
- **Migración de la base**: se prueba actualizando sobre una instalación con ensayos guardados.

## Verificación

En cada paso: `flutter analyze` (sin avisos nuevos, hoy 2 `info`) y los tests relacionados. En el paso 4, además, `flutter build apk --release`, por las dependencias nuevas.

Pruebas de Darío con equipos:
- Paso 2: WiFi igual que antes: peso, desconexión, reconexión y cero.
- Paso 5: vincular, ver el peso en la celda IZQ con la DER desconectada y sin cortes, apagar y prender el equipo, cambiar a WiFi y volver.
- Paso 6: cero individual y general por BLE.
- Con el firmware de dos canales: ambas celdas, `AT+CERO2` solo afecta la DER, y una maniobra completa con las 5 conexiones.

### Falta antes del PR a `main`

Hecho en la tablet con dos equipos (3 celdas) y la app en debug: vincular, peso, cero, calibración, maniobra completa,
historial, y pasar a WiFi y volver.

Hecho el 30/12/2026 en una segunda tablet (SKY PAD10MAX, Android 14) con el **APK release**, firmado con la clave de debug
para conservar los datos: actualización desde la 1.0.1 con un ensayo guardado, permisos, vincular, reconexión al reabrir la
app, leer la calibración y una maniobra de 1:08.

Falta:

- [ ] Los **5 equipos a la vez**, con una maniobra completa y peso real.
- [ ] Apagar y prender un equipo: se reconecta solo y conserva la calibración.
- [ ] Uso prolongado (una jornada de ensayo).
- [ ] Balanzas **WiFi** reales: peso, desconexión, reconexión, cero y calibración.
