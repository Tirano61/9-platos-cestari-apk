# Manual de usuario · Platos Tester

**Balanzas Hook** · Ensayo de tolva con 3 a 9 balanzas inalámbricas · Versión de la app 1.2.0

---

## Contenido

1. [Qué hace la app](#1-qué-hace-la-app)
2. [Antes de empezar](#2-antes-de-empezar)
   - [2.1 Conexiones según la cantidad de celdas](#21-conexiones-según-la-cantidad-de-celdas)
3. [Pantalla de inicio](#3-pantalla-de-inicio)
4. [Configuración de la conexión](#4-configuración-de-la-conexión)
5. [Calibración de un plato](#5-calibración-de-un-plato)
6. [Iniciar un ensayo](#6-iniciar-un-ensayo)
7. [Pantalla de pesaje](#7-pantalla-de-pesaje)
8. [Estático y maniobras](#8-estático-y-maniobras)
9. [Cómo leer los resultados](#9-cómo-leer-los-resultados)
10. [Salir del ensayo](#10-salir-del-ensayo)
11. [Historial de ensayos](#11-historial-de-ensayos)
12. [Exportar a Excel](#12-exportar-a-excel)
13. [Problemas frecuentes](#13-problemas-frecuentes)

---

## 1. Qué hace la app

La app mide, en una tablet Android, el peso de cada una de las **celdas de carga** de una tolva. Se puede usar con **3 a 9
celdas**, según la tolva. Cada celda es un **plato** en la app. El peso llega por **WiFi** o por **Bluetooth**, según el
equipo de la tolva.

Con 9 celdas, la disposición es esta:

```
            [1 ENGANCHE]
   [2 J1 IZQ]  JUEGO 1  [3 J1 DER]
   [4 J2 IZQ]  JUEGO 2  [5 J2 DER]
   [6 J3 IZQ]  JUEGO 3  [7 J3 DER]
   [8 J4 IZQ]  JUEGO 4  [9 J4 DER]
     LADO IZQ             LADO DER
```

- **Plato 1 · ENGANCHE**: la celda de la lanza.
- **Platos 2 a 9**: cuatro **juegos** de celdas, cada uno con una celda izquierda y una derecha (J1 = platos 2 y 3,
  J2 = 4 y 5, J3 = 6 y 7, J4 = 8 y 9).

Las cantidades impares llevan una celda sola en el enganche; el resto va de a pares. La app muestra solo las celdas de la
cantidad elegida. En el [punto 2.1](#21-conexiones-según-la-cantidad-de-celdas) está el esquema de cada cantidad.

Con la app se hace un **ensayo**: se identifica la tolva, se carga la capacidad nominal de cada celda, se toma el peso
en reposo (**estático**) y después se registran **maniobras** (marcha, giro, badén, pendiente, frenada…). En cada
maniobra la app guarda el peso **máximo** y **mínimo** que vio cada celda y avisa si alguna se acerca a su capacidad o
la supera. Los ensayos quedan guardados en la tablet y se pueden exportar a Excel.

---

## 2. Antes de empezar

La app se llama **Platos Tester** (así figura el ícono en la tablet). En la barra superior dice *Balanzas Hook*.

En la configuración (ver el punto 4) se eligen la **cantidad de celdas** de la tolva y el tipo de conexión, que es el mismo
para todos los platos. De fábrica viene con 9 celdas y en WiFi.

**Si los equipos son WiFi**

1. Encender la tablet y activar su **punto de acceso WiFi** (hotspot). Los platos se conectan a esa red.
2. Encender los platos. Cada uno manda su peso a un **puerto** propio: de fábrica, el plato 1 usa el 8001, el plato 2
   el 8002, y así hasta el plato 9 con el 8009.
3. Abrir la app.

**Si los equipos son Bluetooth**

1. Encender la tablet y activar el **Bluetooth**.
2. Encender los equipos: uno para el enganche, si la tolva lo lleva, y uno para cada juego, que trae sus dos celdas. En
   el punto 2.1 está cuántos son.
3. Abrir la app. La primera vez, Android pide permiso para usar los dispositivos cercanos (en versiones viejas, la
   ubicación): hay que **aceptarlo**.
4. La primera vez, vincular cada equipo a su lugar (ver el punto 4). Después la app se conecta sola.

### 2.1 Conexiones según la cantidad de celdas

La cantidad de equipos depende de la cantidad de celdas y del tipo de conexión:

- **WiFi**: un equipo **por celda**. Cada uno manda su peso a su propio puerto.
- **Bluetooth**: un equipo **por juego**, que trae las dos celdas (canal 1 = izquierda, canal 2 = derecha), y uno solo para
  el enganche.

| Celdas | Enganche | Juegos | Equipos WiFi | Equipos Bluetooth |
|---|---|---|---|---|
| **3** | sí | J1 | 3 | 2 |
| **4** | no | J1 y J2 | 4 | 2 |
| **5** | sí | J1 y J2 | 5 | 3 |
| **6** | no | J1 a J3 | 6 | 3 |
| **7** | sí | J1 a J3 | 7 | 4 |
| **8** | no | J1 a J4 | 8 | 4 |
| **9** | sí | J1 a J4 | 9 | 5 |

En los esquemas, la lanza está arriba. Los puertos son los de fábrica y se pueden cambiar en la configuración (punto 4.1).
Sin enganche, el puerto 8001 no se usa: J1 IZQ sigue en el 8002.

#### 3 celdas: enganche y 1 juego

<p align="center"><img src="manual/img/conexion-3-celdas.png" width="700" alt="Conexiones con 3 celdas"></p>

#### 4 celdas: 2 juegos

<p align="center"><img src="manual/img/conexion-4-celdas.png" width="700" alt="Conexiones con 4 celdas"></p>

#### 5 celdas: enganche y 2 juegos

<p align="center"><img src="manual/img/conexion-5-celdas.png" width="700" alt="Conexiones con 5 celdas"></p>

#### 6 celdas: 3 juegos

<p align="center"><img src="manual/img/conexion-6-celdas.png" width="700" alt="Conexiones con 6 celdas"></p>

#### 7 celdas: enganche y 3 juegos

<p align="center"><img src="manual/img/conexion-7-celdas.png" width="700" alt="Conexiones con 7 celdas"></p>

#### 8 celdas: 4 juegos

<p align="center"><img src="manual/img/conexion-8-celdas.png" width="700" alt="Conexiones con 8 celdas"></p>

#### 9 celdas: enganche y 4 juegos

<p align="center"><img src="manual/img/conexion-9-celdas.png" width="700" alt="Conexiones con 9 celdas"></p>

---

## 3. Pantalla de inicio

<p align="center">
  <img src="manual/img/01-inicio.png" width="300" alt="Pantalla de inicio por WiFi">
  &nbsp;
  <img src="manual/img/01b-inicio-bluetooth.png" width="300" alt="Pantalla de inicio por Bluetooth">
</p>

La tarjeta muestra cada plato con su estado. Por WiFi (izquierda) figura el **puerto** de cada plato; por Bluetooth
(derecha), el **equipo** vinculado o *Sin vincular*.

- **Conectado** (verde): el plato está mandando datos.
- **Desconectado** (rojo): no llegó ningún dato en los últimos 5 segundos. La app sigue intentando y lo muestra
  conectado apenas vuelve a transmitir.

Botones:

| Botón | Qué hace |
|---|---|
| ⚙ (arriba a la derecha) | Abre la configuración de la conexión y la calibración de cada plato. |
| **Iniciar ensayo** | Pasa a la pantalla de inicio de ensayo. |
| 🔍 (abajo a la izquierda) | Abre el historial de ensayos. |
| Compartir (abajo a la derecha) | Genera el archivo Excel con todos los ensayos y lo comparte. |

---

## 4. Configuración de la conexión

Se abre con el engranaje ⚙ de la pantalla de inicio.

- **Cantidad de celdas**: de 3 a 9. Arriba de los números dice qué incluye, por ejemplo *enganche y 2 juegos*. Abajo quedan solo los
  platos de esa cantidad.
- **WiFi** o **Bluetooth**: la conexión de todos los platos.

**OK** guarda los cambios y reconecta los platos. **Cancel** cierra sin guardar. Los puertos y los equipos vinculados se
conservan los dos: se puede pasar de WiFi a Bluetooth y volver sin cargarlos de nuevo. Lo mismo pasa con las
celdas que no se usan: si se vuelve a una cantidad mayor, aparecen con el puerto y el equipo que tenían.

### 4.1 Por WiFi

<p align="center"><img src="manual/img/02-configuracion.png" width="320" alt="Configuración de conexión"></p>

- Hay un campo por plato con su puerto. **El puerto de cada plato tiene que coincidir con el que tiene configurado la
  antena de ese plato.**
- El botón que está a la derecha de cada puerto abre la **calibración** de ese plato (ver el punto 5). Al volver de la
  calibración, la configuración sigue abierta con los cambios que se hayan hecho.

### 4.2 Por Bluetooth

<p align="center">
  <img src="manual/img/02b-configuracion-bluetooth.png" width="300" alt="Configuración por Bluetooth">
  &nbsp;
  <img src="manual/img/02c-buscar-equipo.png" width="300" alt="Elegir equipo Bluetooth">
</p>

Hay una fila para el enganche, si se usa, y una para cada juego. Para **vincular** un equipo:

1. Encender el equipo y tocar el botón de **buscar** (ícono de Bluetooth) de la fila que corresponda.
2. En *Elegir equipo Bluetooth*, tocar el equipo. Los que ya están vinculados a otro lugar de la lista figuran en gris y no
   se pueden elegir. Uno que estaba en un lugar que no se usa con esta cantidad sí se puede: pasa al lugar nuevo.
3. Repetir con los demás y tocar **OK**. Hasta tocar OK no se guarda nada.

- El equipo de un juego trae **las dos celdas**: el canal 1 es la izquierda (IZQ) y el canal 2, la derecha (DER).
- El botón del **eslabón cortado** desvincula el equipo.
- Los botones **Calibración …** abren la calibración de cada celda (ver el punto 5).

> Para calibrar, la conexión tiene que estar guardada. Si se cambió algo, la app avisa *"Guardá con OK para poder
> calibrar"*.

---

## 5. Calibración de un plato

Permite leer y cambiar los parámetros de un plato. Se abre desde la configuración, con el botón de calibrar de cada
plato, que tiene que estar **conectado**.

> ⚠ Cambiar la calibración modifica cómo pesa el plato. Hacerlo solo si se sabe qué valores corresponden, y anotar antes
> los que tenía.

En los dos casos:

- Al abrir, la app **lee** la calibración del plato y la muestra.
- Los valores enteros aceptan solo dígitos; los decimales aceptan coma o punto. Si un campo es inválido se marca en
  rojo y no se envía nada.
- **Enviar calibración** pide confirmación, guarda los valores en el plato, avisa si salió bien y vuelve a leer.
- **Leer de nuevo** descarta lo editado y vuelve a pedir los valores al plato.

### 5.1 Por WiFi

<p align="center">
  <img src="manual/img/03-calibracion.png" width="300" alt="Calibración leída">
  &nbsp;
  <img src="manual/img/04-calibracion-confirmar.png" width="300" alt="Confirmar envío">
</p>

- Arriba se ven la **IP** del plato y el **tipo de firmware** (clásico o ESP32). La app lo detecta sola.
- Se pueden cambiar total de celdas, sensibilidad, división, conversiones, recortes, ventana móvil, kg filtro,
  corrección, tiempo estable y kg reset hold. La **capacidad máxima** se muestra pero no se puede cambiar.
- Al enviar, el indicador **se reinicia**: el plato se desconecta unos segundos.

<p align="center"><img src="manual/img/05-calibracion-sin-ip.png" width="300" alt="Plato sin IP"></p>

Si el plato **todavía no mandó datos**, la app no conoce su IP y muestra *"El plato todavía no mandó datos: no se conoce
su IP."* Encender el plato, esperar a que figure *Conectado* y tocar **Reintentar**.

### 5.2 Por Bluetooth

<p align="center"><img src="manual/img/04b-calibracion-bluetooth.png" width="300" alt="Calibración por Bluetooth"></p>

- Cada celda tiene **su propia calibración**: cambiar la de J1 DER no toca la de J1 IZQ, aunque usen el mismo equipo.
- El equipo **no se reinicia** al guardar.
- Después de enviar, la app vuelve a leer y compara. *"Calibración guardada en …"* quiere decir que el equipo tiene los
  valores enviados.
- Se pueden cambiar los 9 campos, dentro de estos límites:

| Campo | Desde | Hasta |
|---|---|---|
| Capacidad máxima | 1 | 999999 |
| Total de celdas | 1 | 999999 |
| Sensibilidad | 500 | 5000 |
| División | 0,01 | 999,9 |
| Ventana móvil | 1 | 30 |
| Kg filtro | 1 | la capacidad máxima |
| Conversiones | 1 | 80 |
| Recortes | 1 | 40 |
| Tiempo estable | 100 | 5000 |

---

## 6. Iniciar un ensayo

Desde la pantalla de inicio, **Iniciar ensayo**.

<p align="center">
  <img src="manual/img/07-inicio-ensayo.png" width="300" alt="Inicio de ensayo completo">
  &nbsp;
  <img src="manual/img/06-inicio-ensayo-obligatorio.png" width="300" alt="Falta la identificación">
</p>

1. **Identificación de la tolva** (obligatoria): por ejemplo, el número de serie o de chasis. Si queda vacía, la app
   avisa *"Ingresá la identificación de la tolva."*
2. **Capacidad nominal de cada celda (kg)**: sobre el dibujo de la tolva (vista desde arriba, con la lanza adelante)
   hay un campo junto a cada celda. En el ejemplo se cargaron **20000 kg** en las 9. El dibujo y los
   campos cambian con la cantidad de celdas. Una celda **vacía no tiene alarma**;
   la app avisa cuáles quedaron sin capacidad y deja seguir.
3. **Umbral de alarma (%)**: porcentaje de la capacidad a partir del cual una celda se marca **AL LÍMITE**. Tiene que
   ser mayor que 0 y hasta 100. Por defecto, 90 %.
4. **Comenzar ensayo**.

<p align="center"><img src="manual/img/07b-inicio-ensayo-3-celdas.png" width="300" alt="Inicio de ensayo con 3 celdas"></p>

*Inicio de ensayo de una tolva de 3 celdas: el enganche y un juego.*

Las capacidades y el umbral **quedan guardados en la tablet** y aparecen cargados la próxima vez; se pueden cambiar en
cada ensayo.

---

## 7. Pantalla de pesaje

<p align="center"><img src="manual/img/08-pesaje.png" width="340" alt="Pantalla de pesaje"></p>

En la barra superior figura la tolva del ensayo. Debajo:

- **Barra de acciones**: *Cero general*, *Tomar estático* y *Registrar maniobra* (ver el punto 8).
- **Total**: suma de los platos que se usan, en kg.
- **Un recuadro por plato**, ubicado como en la tolva: el enganche arriba (si la tolva lo lleva) y los juegos de a
  pares, izquierda y derecha.
- **Recuadro JUEGO N** entre cada par: suma de las dos celdas del juego y su % del total.

Con menos celdas la pantalla es la misma, solo con los platos que se usan. Por ejemplo, con 3 celdas y una maniobra en
curso:

<p align="center"><img src="manual/img/08b-maniobra-3-celdas.png" width="300" alt="Pesaje con 3 celdas"></p>

### Recuadro de cada plato

| Elemento | Significado |
|---|---|
| Título (J1 IZQ, …) e ícono de WiFi o Bluetooth | Nombre de la celda y estado de conexión (rojo = desconectado). |
| Número grande | Peso actual en kg. |
| % debajo del peso | Porcentaje del total que soporta esa celda. |
| Batería | Carga de la batería del plato. Por Bluetooth, las dos celdas de un juego muestran la del mismo equipo. |
| ▼ mín (izquierda) / ▲ máx (derecha) | Mínimo y máximo de la maniobra en curso o de la última; `-` si todavía no hubo maniobras. |
| Línea de color al pie | Estabilidad del peso: **verde** estable, **rojo** en movimiento. |
| **E: …** (debajo del botón) | Peso estático tomado para esa celda. |
| Borde y título **ámbar** / **rojo** | Alarma: la celda está al límite o excede su capacidad (ver el punto 9). |

### Cero

- **`> 0 <`** debajo de cada plato: pone a cero ese plato. Avisa *"Cero enviado a … Volvé a tomar el estático."*
- **Cero general**: manda el cero a todos los platos que se usan, uno por uno, y avisa cuáles fallaron, si alguno falla.
- **Cualquier cero borra el estático**, porque deja de valer: hay que volver a tomarlo.
- Durante una maniobra los ceros están deshabilitados.

---

## 8. Estático y maniobras

El flujo de trabajo es siempre: **tomar estático → registrar maniobra → terminar maniobra**, y repetir las maniobras las
veces que haga falta.

### 8.1 Tomar estático

Con la tolva **parada**, tocar **Tomar estático**. La app guarda el peso actual de cada celda como referencia (la línea
**E:** debajo de cada plato) y avisa *"Estático tomado."* El estático vale para todas las maniobras siguientes, hasta que
se vuelva a tomar o se haga un cero.

<p align="center">
  <img src="manual/img/09-estatico-desconectados.png" width="300" alt="Platos desconectados">
  &nbsp;
  <img src="manual/img/10-estatico-tomado.png" width="300" alt="Estático tomado">
</p>

Si hay platos desconectados, la app lo avisa antes: su estático va a ser el último peso recibido (0 si nunca se
conectaron). **Tomar igual** sigue; **Cancelar** permite revisar la conexión primero.

### 8.2 Registrar una maniobra

**Registrar maniobra** se habilita solo con el estático tomado. Al tocarlo:

- la barra muestra **Maniobra N** y el cronómetro, y el botón pasa a **Terminar maniobra** (rojo);
- cada plato muestra en vivo su **▼ mínimo** y **▲ máximo**: la app compara **todos** los pesos que llegan, no solo los
  que se ven en pantalla;
- *Cero general*, *Tomar estático* y los `> 0 <` quedan deshabilitados;
- la pantalla de la tablet **no se apaga** mientras dura la maniobra.

<p align="center"><img src="manual/img/11-maniobra-en-curso.png" width="340" alt="Maniobra en curso"></p>

### 8.3 Terminar la maniobra

**Terminar maniobra** guarda la maniobra (avisa *"Maniobra N guardada."*) y muestra la tabla de resultados:

<p align="center"><img src="manual/img/12-resultado-maniobra.png" width="340" alt="Resultado de la maniobra"></p>

En la cabecera figuran la hora de inicio y fin, la duración y el umbral usado. Las maniobras se numeran solas dentro del
ensayo (1, 2, 3…). Después de cerrar la tabla se puede registrar la siguiente maniobra con el mismo estático.

---

## 9. Cómo leer los resultados

Cada fila de la tabla es una celda:

| Columna | Qué es |
|---|---|
| **Estático** | Peso en reposo tomado antes de la maniobra. |
| **Máx / Mín** | Mayor y menor peso que llegó durante la maniobra. |
| **FC** (factor de cresta) | Máx ÷ estático. Cuántas veces se multiplicó la carga. `-` si el estático es 0 o negativo. |
| **% cap** | Máx × 100 ÷ capacidad nominal. `-` si la celda no tiene capacidad. |
| **Estado** | Ver la tabla siguiente. |

| Estado | Cuándo |
|---|---|
| **NORMAL** (verde) | % cap por debajo del umbral. |
| **AL LÍMITE** (ámbar) | % cap igual o mayor que el umbral, hasta 100 %. |
| **EXCEDE** (rojo) | % cap mayor que 100 %. |
| `-` | La celda no tiene capacidad cargada o no recibió datos. |

**Ejemplo:** una celda con estático 2410 kg, máximo 5980 kg y capacidad 5000 kg da FC 2,48, 119,6 % y **EXCEDE**.

### Alarma en vivo

Durante el ensayo, el recuadro de cada plato cambia de color con el mismo criterio: **ámbar** si está al límite y
**rojo** si excede. Mientras corre una maniobra se compara el **máximo** de la maniobra; fuera de ella, el peso actual.

En este ejemplo (ensayo *DEMO 002*) se cargaron capacidades chicas a propósito: el enganche (2400 kg) y J1 DER
(1200 kg) quedan al límite y J1 IZQ (2000 kg) excede.

<p align="center">
  <img src="manual/img/13-alarma.png" width="300" alt="Alarma en vivo">
  &nbsp;
  <img src="manual/img/13b-resultado-alarma.png" width="300" alt="Resultado con alarma">
</p>

---

## 10. Salir del ensayo

La flecha atrás (o el botón atrás de la tablet) **siempre pide confirmación**. El mensaje explica qué pasa en cada caso:

<p align="center"><img src="manual/img/14-salir.png" width="320" alt="Salir del ensayo"></p>

- Las maniobras **terminadas** quedan guardadas en el historial.
- Si **no se registró ninguna maniobra**, el ensayo no se guarda.
- Si hay una **maniobra en curso**, se descarta (botón *Descartar y salir*).
- El estático tomado se pierde: para seguir midiendo hay que iniciar un ensayo nuevo.

**Seguir** vuelve a la pantalla de pesaje sin perder nada.

---

## 11. Historial de ensayos

Desde la pantalla de inicio, el botón 🔍 de abajo a la izquierda.

<p align="center">
  <img src="manual/img/15-historial.png" width="300" alt="Lista de ensayos">
  &nbsp;
  <img src="manual/img/15b-historial-expandido.png" width="300" alt="Ensayo expandido">
</p>

- Cada tarjeta muestra la tolva, la fecha y la cantidad de maniobras. Los más nuevos están arriba.
- Tocar una tarjeta la **expande** y muestra la tabla de cada maniobra, igual que al terminarla.

### Borrar

<p align="center">
  <img src="manual/img/16-borrar-ensayo.png" width="300" alt="Deslizar para borrar">
  &nbsp;
  <img src="manual/img/17-borrar-todo.png" width="300" alt="Borrar todos">
</p>

- **Un ensayo**: deslizar la tarjeta hacia la derecha. Aparece el aviso *"Se eliminara el ensayo …"* con **OK** y
  **cancel**. **cancel** lo recupera; **OK**, o dejar pasar **5 segundos**, lo borra definitivamente.
- **Todos**: el botón de la papelera de abajo pide confirmación (*"Desea eliminar todos los ensayos guardados?"*).

> ⚠ Lo borrado no se puede recuperar. Si hace falta conservarlo, exportarlo antes (punto 12).

---

## 12. Exportar a Excel

El botón **compartir** (abajo a la derecha de la pantalla de inicio) genera el archivo **ensayos.xlsx** con **todos**
los ensayos guardados y abre el menú de Android para mandarlo (correo, Drive, WhatsApp, Bluetooth, etc.).

<p align="center"><img src="manual/img/18-compartir.png" width="320" alt="Compartir ensayos.xlsx"></p>

El archivo tiene una hoja **maniobras** con **una fila por maniobra y por celda usada**, de los ensayos más viejos a los más
nuevos. Columnas:

| Columna | Contenido |
|---|---|
| `ensayo_id`, `tolva`, `fecha` | Identificación del ensayo. |
| `maniobra`, `hora_inicio`, `hora_fin`, `duracion_s` | Número y horario de la maniobra (duración en segundos). |
| `plato`, `nombre` | Número de plato (1 a 9) y nombre de la celda. Sin enganche, el primero es el 2 (J1 IZQ). |
| `capacidad` | Capacidad nominal usada. |
| `estatico`, `maximo`, `minimo` | Pesos en kg. |
| `lecturas` | Cantidad de pesos que llegaron del plato durante la maniobra. |
| `factor_cresta`, `por_cap`, `estado` | Los mismos cálculos de la tabla (punto 9). |

Si no hay maniobras guardadas, la app avisa *"No hay maniobras guardadas para exportar."* y no comparte nada.

---

## 13. Problemas frecuentes

| Problema | Qué revisar |
|---|---|
| **Faltan o sobran platos** en la pantalla | Elegir en la configuración la cantidad de celdas de la tolva (punto 4). |
| Un plato figura **Desconectado** (WiFi) | Que esté encendido y con batería, que esté conectado al WiFi de la tablet y que su puerto en la configuración coincida con el de su antena. |
| Un plato figura **Desconectado** (Bluetooth) | Que el equipo esté encendido, cerca y vinculado a ese lugar, y que el Bluetooth de la tablet esté activado. |
| De un juego Bluetooth anda **solo la celda izquierda** | El equipo no está mandando el peso del canal 2. Revisar que sea de dos canales y la conexión de esa celda. |
| Al buscar **no aparece el equipo** | Encenderlo, acercarlo y tocar **Buscar de nuevo**. Si está conectado a otra tablet o teléfono, desconectarlo ahí. |
| Dice que **faltan los permisos de Bluetooth** o que están bloqueados | Aceptarlos cuando Android los pide. Si ya no los pide, habilitarlos en los ajustes de Android, en los permisos de Platos Tester. |
| La calibración dice que **no se conoce la IP** | El plato todavía no mandó datos. Esperar a que figure *Conectado* y tocar **Reintentar**. |
| **No se pudo leer la calibración** | Que el plato siga conectado; tocar **Leer de nuevo**. |
| **El equipo no guardó los valores enviados** o **no se pudo comprobar** | Tocar **Leer de nuevo**, revisar qué valores quedaron y volver a enviar si hace falta. |
| **No se pudo enviar cero a …** | El plato no respondió (apagado, fuera de alcance o sin datos recientes). Revisar la conexión y repetir. |
| **Registrar maniobra** está gris | Falta tomar el estático (o se borró por un cero). |
| **Tomar estático** avisa platos desconectados | Revisar esos platos; si igual se toma, su estático queda en el último peso recibido. |
| Los máximos parecen bajos | La app solo ve los pesos que le llegan. Comparar `lecturas` con la duración en el Excel: pocas lecturas por segundo pueden perder picos cortos. |
| Se borró el estático | Cualquier cero lo borra. Volver a tomarlo con la tolva quieta. |
