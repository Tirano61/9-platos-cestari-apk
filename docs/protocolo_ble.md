# Protocolo BLE de balanza

Este documento describe el firmware actual, de **un canal**. Lo que cambia con el firmware de dos canales (todavia en
desarrollo) esta en [Equipos de dos canales](#equipos-de-dos-canales).

## UUID de conexion
```dart
final Guid serviceNotifyUuid       = Guid("0000ABF0-0000-1000-8000-00805F9B34FB");
final Guid caracteristicNotifyUuid = Guid("0000ABF1-0000-1000-8000-00805F9B34FB");
final Guid serviceWriteUuid        = Guid("0000ABF6-0000-1000-8000-00805F9B34FB");
final Guid caracteristicWriteUuid  = Guid("0000ABF2-0000-1000-8000-00805F9B34FB");
```

Uso:
- Notify (`ABF1`): recepcion de peso/estado.
- Write (`ABF2`): envio de comandos AT. Tambien tiene Notify: por ahi llega la respuesta de calibracion.

## Formato de entrada
El dispositivo BLE envia un JSON con esta estructura:

```json
{"tara":null,"hold":null,"vbat":null,"peso":35,"estBalanza":0,"humedad":60,"sensorInduc":0}
```

## Campos
- tara: tara reportada por la balanza (puede ser null).
- hold: estado interno de hold (puede ser null).
- vbat: voltaje de bateria (puede ser null).
- peso: peso actual.
- estBalanza: estado de estabilidad de la balanza.
- humedad: humedad reportada por el dispositivo.
- sensorInduc: estado del sensor inductivo.

## Valores de estBalanza
- 0: inestable
- 1: estable
- 2: calculando estabilidad
- 3: holdeado
- 4: en cero
- 5: en pausa

## Comandos BLE
- Enviar cero: `AT+CERO\r\n`
- Enviar lock: `AT+PAUSA\r\n`
- Enviar tara: `AT+TARA\r\n`
- Pedir calibracion: `AT+CELDACFG?\r\n`

## Respuesta de calibracion
La balanza responde por BLE con un texto como:

```text
AT+CELDACFG=4000,6000,2000,0.01,6,200.00,10,2,1000
```

Campos en orden:
1. Capacidad maxima
2. Total de celdas
3. Sensibilidad
4. Divisiones
5. Ventana movil
6. Kg reset filtro movimiento
7. Conversiones
8. Recortes
9. Tiempo de estabilidad

Rangos:
- Capacidad maxima: 1 - 999999
- Total de celdas: 1 - 999999
- Sensibilidad: 500 - 5000
- Divisiones: 0.01 - 999.9
- Ventana movil: 1 - 30
- Kg reset filtro movimiento: 1 - Capacidad maxima
- Conversiones: 1 - 80
- Recortes: 1 - 40
- Tiempo de estabilidad: 100 - 5000

## Equipos de dos canales
Cada equipo BLE lleva dos celdas, una por canal, salvo el del enganche, que lleva una sola. Para el usuario es
transparente: la app sigue mostrando una celda por plato.

| Equipo | Canal 1 | Canal 2 |
|---|---|---|
| 1 | Plato 1, ENGANCHE | - |
| 2 | Plato 2, J1 IZQ | Plato 3, J1 DER |
| 3 | Plato 4, J2 IZQ | Plato 5, J2 DER |
| 4 | Plato 6, J3 IZQ | Plato 7, J3 DER |
| 5 | Plato 8, J4 IZQ | Plato 9, J4 DER |

### Definido
El peso del canal 2 llega en el mismo JSON, en la clave `peso2`:

```json
{"tara":null,"hold":null,"vbat":null,"peso":35,"peso2":40,"estBalanza":0,"humedad":60,"sensorInduc":0}
```

Los comandos del canal 1 no cambian. Los del canal 2 son los mismos con un `2`:

| Accion | Canal 1 | Canal 2 |
|---|---|---|
| Enviar cero | `AT+CERO\r\n` | `AT+CERO2\r\n` |
| Pedir calibracion | `AT+CELDACFG?\r\n` | `AT+CELDACFG2?\r\n` |
| Respuesta de calibracion | `AT+CELDACFG=...` | `AT+CELDACFG2=...` |
| Guardar calibracion | `AT+CELDACFG=...\r\n` | `AT+CELDACFG2=...\r\n` |

La respuesta del canal 2 llega por la misma caracteristica que la del canal 1: `ABF2`, no la del peso.

La calibracion se guarda con la misma trama de la respuesta, con los 9 campos en el mismo orden (definido el 30/12/2026).
Cada canal guarda la suya. Al guardar, el equipo responde `OK\r\n` por `ABF2`, sin decir de que canal, y no se reinicia ni
corta el BLE. La app no usa ese `OK`: vuelve a pedir la calibracion y la compara con la enviada, que ademas comprueba los
valores.

Probado el 30/12/2026 en `StOne-2canales` y `StOne-nuevo Ble`: el `OK` llego en unos 100 a 140 ms y el peso siguio llegando
(43 tramas en 5 s). Cambiar la sensibilidad del canal 2 no toco la del canal 1.

Probado el 29/12/2026 desde la app: en un equipo de dos canales, `AT+CERO2` puso en cero solo la celda del canal 2 y
`AT+CERO` solo la del canal 1; en uno de un canal, `AT+CERO` puso en cero su celda.

### Observado en equipos reales
Capturado el 29/12/2026 con la app, 10 s por equipo. Es lo que mandan estos equipos de prueba; falta que firmware lo
confirme como definitivo.

Dos canales (`StOne-2canales`):

```json
{"peso": -3447.81,"tara": 0.00,"hold": 0.00,"estBalanza": 1,"peso2": 11718.75,"tara2": 0.00,"estBalanza2": 1,"vbat": 0.00,"humedad": null,"sensorInduc": 1,"nombre": "StOne-2canales"}
```

Un canal (`StOne-nuevo Ble`):

```json
{"peso": 1820,"tara": 0,"hold": 0,"estBalanza": 1,"vbat": 4.85,"humedad": null,"sensorInduc": 0}
```

- Cada JSON llega entero en una notificacion, unas 8 por segundo en los dos (83 y 84 en 10 s, con hasta 445 ms entre
  una y otra).
- El canal 2 trae su estabilidad en `estBalanza2`, y tambien `tara2`. La app usa `estBalanza2` para la celda DER.
- `vbat` viene una sola vez: `0.00` en el de dos canales y `4.85` en el otro, fuera del rango 3,0 a 4,2.
- La caracteristica de escritura (`ABF2`) acepta escritura con respuesta y tambien tiene Notify. MTU 512.
- Calibracion: cada pedido se respondio por `ABF2` en menos de 200 ms, entera en una notificacion y terminada en `\r\n`,
  sin cortar las tramas de peso de `ABF1`:

```text
StOne-2canales, canal 1:  AT+CELDACFG=4000,6000,2000,0.01,6,200.00,10,2,1000
StOne-2canales, canal 2:  AT+CELDACFG2=4000,6000,2000,0.01,6,200.00,10,2,1000
StOne-nuevo Ble:          AT+CELDACFG=40000,10000,2040,10.00,15,100.00,10,3,1000
```

  Los dos canales de `StOne-2canales` devolvieron los mismos valores: estan configurados igual, cada uno guarda los suyos.

### Falta definir con firmware
No implementar nada de esta lista por suposicion:

1. Que responde el equipo si la calibracion enviada es invalida (al guardar bien responde `OK`).
2. Estabilidad del canal 2: confirmar que `estBalanza2` (observado) es definitivo y usa los mismos valores.
3. `vbat`: si es una sola para los dos canales, y si esta en voltios entre 3,0 y 4,2 (se observo
   `0.00` y `4.85`).
4. Si `peso2` viene siempre en el equipo de dos canales, y que llega si la celda 2 esta desconectada o falla.
5. Si el equipo del enganche usa el firmware de un canal, o el de dos sin `peso2`.
6. Cada cuantos ms se manda el JSON (se observaron unas 8 por segundo) y si puede ser mas seguido.
7. Si `AT+CERO` y `AT+CERO2` responden algo.

## Compatibilidad con la app actual
La app hoy consume principalmente estos parametros:
- peso
- tara
- estable

Para mantener compatibilidad:
- peso se toma de peso.
- tara se toma de tara; si viene null, usar "0".
- estable se deriva de estBalanza para el flujo actual:
  - "1" cuando estBalanza == 1 (estable)
  - "5" cuando estBalanza == 5 (pausa/lock visual en BLE)
  - "0" cuando estBalanza == 3 (hold sin lock visual)
  - "0" para cualquier otro valor

Adicionalmente, se recomienda conservar el valor original de estBalanza para futuras pantallas/estados BLE.

## Ejemplo de mapeo
Entrada BLE:

```json
{"tara":null,"hold":null,"vbat":null,"peso":35,"estBalanza":0,"humedad":60,"sensorInduc":0}
```

Salida compatible actual:
- peso = "35"
- tara = "0"
- estable = "0"

Ejemplo con estado hold:

Entrada BLE:

```json
{"tara":12,"hold":1,"vbat":3.9,"peso":35,"estBalanza":3,"humedad":60,"sensorInduc":0}
```

Salida compatible actual:
- peso = "35"
- tara = "12"
- estable = "0"

Ejemplo con lock visual BLE:

Entrada BLE:

```json
{"tara":12,"hold":0,"vbat":3.9,"peso":35,"estBalanza":5,"humedad":60,"sensorInduc":0}
```

Salida compatible actual:
- peso = "35"
- tara = "12"
- estable = "5"
