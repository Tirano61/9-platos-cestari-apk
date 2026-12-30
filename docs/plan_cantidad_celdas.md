# Cantidad de celdas: de 3 a 9

La cantidad se elige en la configuración, arriba del selector WiFi/Bluetooth, y vale 9 por defecto. Va ahí y no en el
inicio del ensayo porque los puertos, los equipos y la calibración ya están ahí, y los platos se conectan antes del ensayo.

## Decidido con Darío

Las cantidades impares llevan una celda sola en la lanza; el resto va de a pares.

| Celdas | Lanza | Juegos | Platos | Equipos Bluetooth |
|---|---|---|---|---|
| 3 | sí | J1 | 1 a 3 | 2 |
| 4 | – | J1 y J2 | 2 a 5 | 2 |
| 5 | sí | J1 y J2 | 1 a 5 | 3 |
| 6 | – | J1 a J3 | 2 a 7 | 3 |
| 7 | sí | J1 a J3 | 1 a 7 | 4 |
| 8 | – | J1 a J4 | 2 a 9 | 4 |
| 9 | sí | J1 a J4 | 1 a 9 | 5 |

- **Cada plato conserva su número**: sin lanza, J1 IZQ sigue siendo el plato 2. Así no se mezclan puertos, equipos,
  capacidades ni historial.
- **Las celdas que no se usan se ocultan**: no se conectan, no suman al total, no reciben cero y no se guardan en la
  maniobra. Su configuración se conserva por si se vuelve a una cantidad mayor.
- **Equipo Bluetooth vinculado a un lugar oculto**: si se elige para otro lugar, se mueve ahí.
- **Dibujo**: con 8 y 9 celdas, el actual. Para 2 y 3 juegos, dos nuevos del mismo estilo y sin ruedas.
  Para 1 juego (3 celdas: enganche y un eje, pedido el 30/12/2026), uno con un par de ruedas.

## Pasos (un PR cada uno, sobre `conexionBLE`)

1. **`celdasActivas`** (hecho): `platosDeCantidad` en `config/platos.dart`, base v6 (`tconfig.cantidad_celdas`),
   `ConfigController.platosActivos` y conexión solo de los activos. Sin cambios visibles.
2. **`ensayoCeldasActivas`** (hecho): Home, inicio de ensayo, pesaje, total, estático, maniobra, cero general, preferencias y Excel
   usan solo los platos activos. Con 9 se ve igual.
3. **`selectorCantidadCeldas`** (hecho): selector en `DialogConfig` y dibujos nuevos. Va después del 2 para que cada merge deje la
   app usable.
4. **`manualCantidadCeldas`** (hecho): opción de 3 celdas, manual, capturas, `CLAUDE.md` y versión `1.2.0+3`.

## Riesgos

- **Migración**: no debe perder puertos, equipos ni ensayos. Probada en la tablet el 30/12/2026, de v5 a v6 con 2 ensayos y
  2 equipos: solo se agregó `cantidad_celdas = 9`.
- **Pesos viejos**: una celda oculta no puede dejar su último peso en el total ni seguir intentando conectarse
  (`PesoController.dejarDeRecibir`).

## Verificación final

- [x] Pasar de 9 a 5, a 4 y volver a 9 sin perder la configuración, con una maniobra en 5, en 4 y en 3. Hecho en la tablet el
  30/12/2026, con dos equipos Bluetooth (3 celdas con peso).
- [ ] Antes del PR a `main`, además, lo pendiente de [plan_ble.md](plan_ble.md#falta-antes-del-pr-a-main).
