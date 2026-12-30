# CLAUDE.md — Platos Cestari (Balanzas Hook)

Referencia rápida del proyecto para trabajar con Claude Code. Código, comentarios, commits y esta guía están en español.

## Qué es la app

App Flutter (Android es el único target real) para pesar una tolva de 3 ejes de Cestari con **9 balanzas inalámbricas** ("platos", una por celda) de Balanzas Hook. La cantidad se elige en la configuración, de 3 a 9 celdas (9 por defecto): las impares llevan enganche; el resto va de a pares ([docs/plan_cantidad_celdas.md](docs/plan_cantidad_celdas.md)).

```
            [1 ENGANCHE]
   [2 J1 IZQ]  JUEGO 1  [3 J1 DER]
   [4 J2 IZQ]  JUEGO 2  [5 J2 DER]
   [6 J3 IZQ]  JUEGO 3  [7 J3 DER]
   [8 J4 IZQ]  JUEGO 4  [9 J4 DER]
     LADO IZQ             LADO DER
```

- Plato 1: enganche. Platos 2..9: 4 **juegos** de celdas izq/der (J1 = 2/3 … J4 = 8/9). En la tolva de 9 celdas, que tiene 3 ejes, los juegos no corresponden a ejes; con 1 a 3 juegos, cada uno es un eje.
- Cálculos: peso y % de cada plato, subtotal y % de cada juego, lado izq (2+4+6+8) y lado der (3+5+7+9) con su % (`CalculosController`; la pantalla de pesaje ya no los muestra), y total. El enganche no suma a ningún lado.
- Conexión por **WiFi UDP** (por defecto) o Bluetooth LE, a elegir en la configuración para todos los platos. Por WiFi cada plato emite datagramas a su puerto (8001..8009 por defecto). El cero se manda por TCP a la IP del plato. No hay reset hold. Por BLE hay un equipo por juego (dos celdas) y uno para el enganche: peso, cero y calibración ([docs/plan_ble.md](docs/plan_ble.md)).

Identidad:

- package Dart `nueve_platos_cestari`;
- `applicationId` / namespace `com.dramirez.nueveplatoscestari` (se instala junto a la app vieja "Platos" sin pisarla);
- label Android (`android:label` del AndroidManifest): "Platos Tester"; el manual de usuario usa ese nombre;
- versión en `pubspec.yaml`: `1.2.0+3`.

La app no va al Play Store. Nació como copia de "Cuatro Platos" y se reformó en 10 PRs ([docs/plan_9_platos.md](docs/plan_9_platos.md), todos hechos).

## Ramas y flujo de trabajo

- Mientras dure el trabajo de BLE, la rama default en GitHub y la base de todos los PRs es `conexionBLE` (`origin/conexionBLE`). `main` no se toca hasta que el BLE esté terminado y probado.
- Flujo: rama feature corta con nombre camelCase que sale de `conexionBLE` → PR → merge a `conexionBLE`. Commits en español, una línea.
- Remotos:
  - `origin` = Balanzas-Hook/9-platos-cestari-apk;
  - `gittirano` = Tirano61/9-platos-cestari-apk (espejo).

## Toolchain y comandos

- Flutter fijado con FVM: `3.41.6` (`.fvmrc`). Dart SDK `>=3.0.0`. VS Code usa `.fvm/flutter_sdk`.
- `fvm` es un `.bat` (Pub cache): funciona desde PowerShell/cmd, no desde Git Bash. Desde Git Bash usar `.fvm/flutter_sdk/bin/flutter.bat`.
- Android: AGP 8.11.1, Kotlin 2.2.20, `minifyEnabled true` en release, firma con `android/key.properties`. Permisos: `INTERNET`, `READ/WRITE_EXTERNAL_STORAGE` (exportación) y Bluetooth (`BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT`; hasta Android 11, ubicación).
- `android/key.properties` y `local.properties` están versionados en git (el primero con credenciales del keystore). No los toques ni los muestres salvo que se pida.
- Dependencias principales: `get`, `udp`, `http`, `sqflite`, `shared_preferences`, `wakelock_plus`, `excel`, `share_plus`, `path_provider`, `permission_handler`, `flutter_blue_plus` (1.x, la 2.x cambió de licencia), `device_info_plus`, `intl`, `flutter_native_splash`.

```powershell
fvm flutter pub get
fvm flutter analyze
fvm flutter test
fvm flutter run                      # dispositivo Android conectado
fvm flutter build apk --debug
fvm flutter build apk --release      # usa android/key.properties
fvm dart run flutter_native_splash:create   # regenerar splash (assets/splash*.png, color #153a65)
fvm dart run flutter_launcher_icons         # regenerar icono (assets/icon.png)
```

Para probar la conexión real hacen falta las balanzas físicas: UDP no se puede simular desde el emulador sin las antenas.

Estado de `flutter analyze` al 06/10/2026: 0 errores, 0 warnings, 2 `info` preexistentes (`file_names` en `homePage.dart` y `SizeScreen.dart`). No introducir nuevos; no hace falta corregir estos salvo que se pida. `flutter test`: 212 tests en verde (30/12/2026).

## Mapa del código (`lib/`)

Las carpetas viejas usan mayúscula inicial (`Controllers`, `Pages`, `BaseDeDatos`, `Providers`, `Widgets`, `Theme`); las nuevas usan minúscula (`data`, `domain`, `models`, `helpers`, `config`). Mantener el estilo de la carpeta donde se toca.

```
lib/main.dart                      Bootstrap: Get.put(ConfigController), un PesoController por plato
                                   (tag 'plato1'..'plato9'), carga la config de la DB (o inserta los
                                   puertos por defecto), conecta los de la cantidad elegida (HelpersConfig.conectarPlatos), rutas.
lib/config/
  platos.dart                      cantidadPlatos = 9 (el maximo), minimoCeldas = 3, platosDeCantidad(c)
                                   (impares: la lanza, plato 1, mas pares; pares: sin plato 1; cada plato
                                   conserva su numero) y nombrePlato(n): 'ENGANCHE', 'J1 IZQ' .. 'J4 DER'.
                                   Dibujo de la tolva: DibujoTolva.para(platos) segun los juegos (tolva.png con
                                   4; tolva_1_juego.png, tolva_2_juegos.png y
                                   tolva_3_juegos.png, con un eje por juego): imagen, proporcion y
                                   posicion(n) (fracciones x/y del campo de cada celda). esLadoDerecho(n).
                                   BLE: equipoBle(n) y canalBle(n) (que equipo y canal traen al plato) y
                                   equiposDe(platos), platosDelEquipo(e) y nombreEquipoBle(e) ('Enganche',
                                   'Juego 1'...). Es el unico lugar con esa relacion.
  SizeScreen.dart                  Singleton SizeScreen.sc(): screenWidth e isMinWidth (>= 420 px,
                                   se usa como "tablet vs telefono").
  theme.dart                       ThemeApp (colores y estilos de la app).
lib/Theme/theme.dart               ThemePlatos.cn (errorColor / positiveColor de los SnackBar).
lib/Controllers/
  config_controller.dart           Lista de RxString con los puertos: puerto(n) / setPuerto(n, v) /
                                   setPuertos(lista), cantidadPlatos. Rx tipoConexion, equiposBle y
                                   cantidadCeldas (platosActivos: los que se conectan);
                                   setConfig(ConfigModel) copia todo. vinculadoBle(equipo): EquipoBleModel o null.
  peso_controller.dart             PesoController(plato: n), uno por plato. Recibe de una FuentePeso
                                   (por defecto FuenteConfigurada; los tests inyectan fuente), actualiza
                                   pesoModel (RecibirPesoModel), timer de 1 s que marca desconexion a
                                   los 5 s sin datos y reabre el socket si hace falta. Registro de
                                   max/min: iniciarRegistro() / detenerRegistro() (devuelve el
                                   RegistroMaxMin; el Rx queda con los ultimos valores), limpiarRegistro()
                                   (maniobra descartada: vacia el Rx) y Rx maximo / minimo / lecturas para la UI.
  calculos_controllers.dart        Singleton CalculosController.cn: total (setPesoTotalByList /
                                   pesoTotal) y porcentajes en vivo de platos, juegos y lados.
  ensayo_controller.dart           EnsayoController (Get.put en main.dart): tolva, capacidades (9 String,
                                   '' = sin alarma) y umbral del ensayo en curso; celdas (los platos que usa, de
                                   platosActivos: solo esos registran, llevan estatico y se guardan; las demas
                                   listas siguen teniendo 9 lugares); iniciarEnsayo(...) (borra
                                   el estatico, descarta la maniobra y reinicia la numeracion). Estatico:
                                   estaticos (RxList, vacia = sin estatico), estado (EstadoEnsayo
                                   sinEstatico / listo / registrando), tomarEstatico() (lee los
                                   PesoController; los tests inyectan leerPesos) y borrarEstatico() (devuelve
                                   si habia uno). alarma(n, peso:, maximo:): EstadoCelda del plato (el max
                                   durante la maniobra, si no el peso actual) con estadoCelda. Maniobra: numeroManiobra, inicioManiobra,
                                   iniciarManiobra() (solo en listo; iniciarRegistro en las celdas y
                                   pantalla encendida con wakelock_plus hasta terminar / descartar),
                                   terminarManiobra() (async: corta el registro, guarda y devuelve el
                                   ManiobraModel; la fila del ensayo se inserta con la primera maniobra) y
                                   descartarManiobra() (no consume el numero). Los tests inyectan los
                                   PesoController con platos, el wakelock con pantallaEncendida y la base
                                   con ensayos (ServiceEnsayos).
  controllers_export.dart          Barrel de calculos + peso_controller.
lib/domain/ports/fuente_peso.dart  FuentePeso: de donde llegan las lecturas de un plato (iniciar(onLectura),
                                   necesitaReconexion, detener()).
lib/data/udp/fuente_udp.dart       FuenteUdp: FuentePeso por WiFi UDP; abre el puerto del plato y parsea.
lib/data/udp/udp_scale_parser.dart Parsea el datagrama "ADC = peso,estable,x,tension" -> ScaleReading.
lib/data/ble/ble_scale_parser.dart Parsea el JSON de peso BLE -> Map canal (1, 2) -> ScaleReading, solo los
                                   canales con peso valido.
lib/data/ble/servicio_ble.dart     ServicioBle.instancia: una conexion por equipo, compartida por sus platos
                                   (escuchar / dejar / enviarCero por canal, necesitaReconexion por equipo). Conecta de a un
                                   equipo por vez; no reconecta si solo falta el peso de un canal.
lib/data/ble/enlace_ble.dart       Interfaces EnlaceBle (conectar, buscar) / ConexionBle, EquipoBleVisto y ErrorBle.
lib/data/ble/enlace_fbp.dart       EnlaceFbp: EnlaceBle con flutter_blue_plus (permisos, limite de escaneos,
                                   busqueda por MAC, conexion y notify). Un solo escaneo compartido entre la
                                   reconexion y buscar().
lib/data/ble/fuente_ble.dart       FuenteBle: FuentePeso de un plato, su canal en ServicioBle.
lib/data/fuente_configurada.dart   FuenteConfigurada: usa FuenteUdp o FuenteBle segun tipoConexion y detiene
                                   la otra.
lib/domain/entities/tipo_conexion.dart  TipoConexion udp / ble (se guarda el name; desconocido = udp).
lib/domain/entities/scale_reading.dart  Lectura normalizada (peso, estable, tension, sourceId).
lib/domain/entities/registro_max_min.dart  RegistroMaxMin (clase pura): registrar(peso), maximo, minimo,
                                   lecturas, hayDatos y reiniciar().
lib/models/
  config_model.dart                ConfigModel: List<String> puertos (indice 0 = plato 1), puerto(n).
                                   Claves JSON = columnas tconfig plato1..plato9 y tipo_conexion. equiposBle
                                   (List<EquipoBleModel>) va en su tabla. Al armar uno para guardar, pasar
                                   tambien tipoConexion y equiposBle actuales: el guardado los reemplaza.
  equipo_ble_model.dart            EquipoBleModel (equipo, direccion MAC, nombre; toDb / fromDb).
  recibir_peso_model.dart          Estado Rx de un plato: peso, estable, tension (nivel 1..5),
                                   adreess (IP de origen), conexion.
  ensayos/ensayo_model.dart        EnsayoModel (id, tolva, fecha, createdAt, maniobras; toDb / fromDb).
  ensayos/maniobra_model.dart      ManiobraModel (id, ensayoId, numero, horaInicio / horaFin HH:mm:ss,
                                   duracionMs, umbral copiado, 9 ManiobraPlato; guardada = tiene id).
                                   toExportRows(tolva:, fecha:): una fila XLSX por plato.
  ensayos/maniobra_plato.dart      ManiobraPlato (plato, estatico, maximo, minimo, lecturas, capacidad;
                                   toDb / fromDb; getters factorCresta y porCapacidad, estado(umbral)). Funciones puras
                                   porcentajeCapacidad y estadoCelda (EstadoCelda normal / alLimite / excede /
                                   sinDato, con su texto), comparando el % ya redondeado a 1 decimal.
  calibracion/calibracion_model.dart  CalibracionModel, comun a WiFi y BLE (FirmwareCalibracion clasico /
                                   esp32 / ble): 10 campos que se envian + capacidadMaxima (solo lectura), null si el
                                   firmware no lo mando; completa, toSaveQuery() (parametros de /save en orden,
                                   StateError si no esta completa) y copyWith.
  calibracion/calibracion_clasica_model.dart  CalibracionClasicaModel.fromJson (respuesta plana de /config?json=1,
                                   17 claves, numeros como num) y toCalibracion().
  calibracion/calibracion_esp32_model.dart  CalibracionEsp32Model.fromJson (Configuracion.Balanza de
                                   /configjson?json=1; sin ella FormatException) y toCalibracion(). floatDesdeU64:
                                   32 bits bajos leidos como float, 2 decimales (solo con type u64).
  calibracion/calibracion_ble_model.dart  CalibracionBleModel.parsear('4000,6000,...'): CalibracionModel con los 9
                                   campos de BLE (sin correccion ni kgResetHold), null si no son 9 numeros.
                                   formatear(calibracion): la misma trama, para enviarla. EnvioCalibracionBle:
                                   noEnviada / guardada / distinta / sinComprobar.
lib/helpers/
  comandos_plato.dart              ComandosPlato.enviarCero(plato): TCP a la IP del plato, o ServicioBle por BLE.
                                   enviarCeroGeneral(platos): cero a esos, en secuencia; devuelve los que fallaron.
                                   ipPlato(n): IP de origen de los datagramas del plato (null si no hay:
                                   adreess '0' o vacio); la usan el cero y la calibracion.
                                   leerCalibracionBle(plato): CalibracionModel o null. enviarCalibracionBle(plato,
                                   calibracion): manda una vez y relee hasta 3 para comprobar.
  exportar_xml.dart                A pesar del nombre exporta XLSX: writeFileEnsayos (ensayos.xlsx, hoja
                                   maniobras; filas de filasEnsayos) y compartirArchivo (lo genera y lo
                                   comparte).
  bateria.dart                     Bateria.porcentaje(voltios): 3.0 V = 0 %, 4.2 V = 100 %.
  preferencias_ensayo.dart         PreferenciasEnsayo: capacidad nominal de cada celda y umbral de alarma en
                                   SharedPreferences (leerCapacidades / leerUmbral / guardar). Los usa InicioEnsayoPage.
lib/Providers/
  tcp_conexion.dart                Conexion.cn: socket TCP al puerto 80 de la IP del plato; manda cero
                                   por HTTP GET. No usarlo directo
                                   desde la UI: pasar por ComandosPlato.
  calibracion_wifi.dart            CalibracionWifi (http.Client inyectable, timeout 5 s, errores de red capturados):
                                   leer(ip) prueba /config?json=1 (clasico) y, si falla o no da 200,
                                   /configjson?json=1 (ESP32); null si ninguno. enviar(ip, calibracion): nada si
                                   no esta completa; /save?<toSaveQuery> y con 200 /save?reset=1 -> true.
  ensayos/ensayos_provider.dart    EnsayosProvider(ServiceEnsayos): stream (sin broadcast) de
                                   List<EnsayoModel> para EnsayosPage; getEnsayos / borrarEnsayo /
                                   borrarEnsayos vuelven a emitir la lista; despues de dispose no emite.
lib/BaseDeDatos/
  connections/db_conexion.dart     DBconeccion.db (sqflite). Implementa ConfigInterface y EnsayosInterface.
  tables/                          SQL de cada tabla (ver Base de datos).
  interfaces/ services/ helpers/   Cadena: DBconeccion -> ServiceConfig/ServiceEnsayos ->
                                   HelpersConfig/HelpersEnsayos (los helpers muestran SnackBar
                                   y actualizan GetX). ServiceEnsayos lo usa EnsayoController.
  helpers/settings/first_data.dart puertosPorDefecto (8001..8009).
lib/Pages/
  Home/homePage.dart               Card con el puerto (o el equipo BLE) y el estado de conexion de cada plato (fila del
                                   enganche, si se usa, + una fila izq/der por juego), boton "Iniciar ensayo" (ruta 'inicioEnsayo'),
                                   engranaje -> DialogConfig, barra inferior (ver ensayos / compartir XLSX).
  Home/widgets/dialog_config.dart  Selector de cantidad de celdas (3 a 9; se aplica con OK y conserva puertos y
                                   equipos de las que no se ven) y selector WiFi / Bluetooth. En WiFi, un
                                   InputTextConfig por plato en uso (con scroll), cada uno con un
                                   IconButton de calibrar al lado (Icons.tune, key 'calibrar_N') que abre
                                   'calibracion' con el plato, dejando el dialogo abierto debajo. OK ->
                                   HelpersConfig.upDateConfig los guarda y reconecta. En Bluetooth, una fila por
                                   equipo (keys 'buscar_E' y 'desvincular_E') y, si esta vinculado, un
                                   boton de calibracion por celda (key 'calibrar_N'). Solo se calibra
                                   con el tipo y el equipo guardados; si no, avisa que hay que guardar. Los puertos y los
                                   equipos se guardan siempre los dos, cualquiera sea el tipo elegido.
  Home/widgets/dialog_scan_ble.dart  DialogScanBle: lista los equipos BLE cercanos (buscar inyectable) y devuelve
                                   el elegido; los ya vinculados a otro lugar se ven deshabilitados.
  inicio_ensayo/                   InicioEnsayoPage (ruta 'inicioEnsayo'), con scroll: identificacion de la
                                   tolva (obligatoria), TolvaCapacidades (el DibujoTolva de esos platos, centrado, como mucho 55 %
                                   del ancho y 65 % del alto de pantalla, con un campo en kg por celda a los
                                   costados, Positioned segun DibujoTolva.posicion) y umbral (%). Precarga
                                   PreferenciasEnsayo; Comenzar ensayo valida, avisa las celdas sin
                                   capacidad, guarda, llama iniciarEnsayo y reemplaza la ruta por 'platos'.
  nueve_platos/                    NuevePlatosPage (ruta 'platos', AppBar con la tolva del ensayo; tema verde claro
                                   con _temaPesaje y los colores ThemeApp.pesaje*):
                                   PopScope (salir siempre pide confirmacion con confirmarSalida de dialog_salir.dart;
                                   mensajeSalida arma el texto segun el estado: maniobra en curso que se descarta,
                                   maniobras guardadas, estatico que se pierde; con una maniobra en curso la descarta),
                                   BarraEnsayo fija arriba (Cero general, Tomar estatico, Registrar /
                                   Terminar maniobra con numero y cronometro) y, con scroll, RecuadroPesoTotal, PlatoWidget del
                                   enganche, una FilaPlatos por juego en uso (izq | EjeWidget 'JUEGO N' | der).
                                   Widgets: PlatoWidget
                                   (peso, bateria, estable, conexion, boton > 0 < a 2 px del recuadro del peso
                                   (deshabilitado mientras registra), linea 'E: <estatico>', linea
                                   fila '▼ min' (izq) / '▲ max' (der) dentro del recuadro del peso, siempre
                                   visible: en vivo durante la maniobra, los de la ultima al terminar y '-'
                                   si el ensayo no tuvo ninguna, nivelAlarma: borde y titulo ambar / rojo con alLimite / excede), mostrarResultadoManiobra (dialog_maniobra.dart: dialogo con la
                                   TablaManiobra al terminar), formatoDuracion y descripcionManiobra, EjeWidget, FilaPlatos, RecuadroPesoTotal y
                                   BateryWidget.
  ensayos/                         EnsayosPage (ruta 'ensayos', StatefulWidget; recibe ensayos para los tests):
                                   una TarjetaEnsayo por ensayo (ExpansionTile: tolva, fecha, cantidad de
                                   maniobras; al expandirse, numero, descripcionManiobra y TablaManiobra de cada
                                   maniobra). Deslizar oculta el ensayo y muestra el SnackBar OK / cancel (OK o
                                   timeout lo borran, cancel lo vuelve a mostrar). Borrar todo con DialogBorrar.
  calibracion/                     CalibracionPage(plato:) (ruta 'calibracion', el plato va en los arguments;
                                   servicio e ipPlato inyectables): IP y firmware arriba; sin IP aviso y
                                   Reintentar; lee al abrir (si falla, Leer de nuevo); formulario con los 10
                                   campos (enteros solo digitos, decimales con coma o punto) y la capacidad
                                   maxima solo lectura. Enviar calibracion valida (marca los invalidos y no
                                   envia), confirma, deshabilita mientras envia, avisa y vuelve a leer.
                                   Con bluetooth: true usa leerBle y enviarBle (inyectables) y los 9 campos de
                                   BLE, incluida la capacidad maxima, con los rangos del protocolo.
lib/Widgets/                       Comunes: BottonBarApp, IconBottonBarWidget, WidgetButton,
                                   ConnectionWidget (icono WiFi o bluetooth), DialogBorrar (titulo, mensaje y onBorrar; cierra con
                                   true si borro) y TablaManiobra (plato, estatico, max, min, FC, % cap y
                                   estado con color; columnas al ancho del contenido, va en scroll horizontal).
lib/generated/ + lib/l10n/         intl (en/es/pt) configurado pero casi sin uso (solo la clave "titulo").
```

Rutas registradas en `main.dart`: `home`, `ensayos`, `platos`, `inicioEnsayo`, `calibracion` (arguments = número de plato). Home -> `inicioEnsayo` ->
(reemplazo) `platos`, así "atrás" desde los platos vuelve al Home.

## Estado y patrones

- Estado con **GetX**: `Get.put` en `main.dart`, `Get.find` en widgets, `Obx` para reactividad. No hay otro gestor de estado.
- Un plato se busca con `Get.find<PesoController>(tag: 'plato$n')`. Para recorrer los platos usar `cantidadPlatos` y `nombrePlato(n)` de `config/platos.dart`, no números sueltos.
- Singletons con constructor privado: `CalculosController.cn`, `Conexion.cn`, `ThemePlatos.cn`, `SizeScreen.sc()`, `DBconeccion.db`.
- Los pesos viajan como `String` con 2 decimales (`"0.00"`); se parsean con `double.tryParse` (un valor inválido cuenta como 0). Porcentajes también como `String`, con 1 decimal.
- Feedback al usuario con `SnackBar` desde los helpers; colores en `ThemePlatos.errorColor` / `positiveColor`.
- Layout responsive a mano con `SizeScreen.sc().screenWidth * factor` y `isMinWidth`.

## Flujo de datos de los platos (WiFi UDP + TCP)

1. `PesoController.recibirPeso()` llama `FuenteUdp.iniciar`, que hace `UDP.bind(Endpoint.any(port: puerto(plato)))`. Un contador `_generacion` descarta binds viejos (OK repetido en la configuración mientras se abría el socket). Si el bind falla, el timer reintenta mientras `necesitaReconexion` sea true.
2. Cada datagrama pasa por `UdpScaleParser` (`ADC = peso,estable,?,tension` + terminador; se toma lo que sigue al `=`). Las tramas inválidas se descartan con `debugPrint`.
3. Se actualiza `RecibirPesoModel`: peso, estable, tensión (nivel de batería 1..5), `adreess` = IP de origen, `conexion = true`, `contador = 0`. Si el plato está registrando (maniobra), el peso pasa por `registrarLectura`, que lo suma al `RegistroMaxMin` (los pesos inválidos se saltean). Así se comparan todas las tramas, no solo las que dibuja la pantalla.
4. Desconexión y reconexión: el timer de 1 s (arranca en `onInit`, se cancela en `onClose`, corre también en el Home) marca desconexión a los 5 s sin datos. Si ya estaba desconectado, llama `_tryReconnect`, que solo reinicia la fuente si `necesitaReconexion` (en UDP, si no hay socket): con el socket abierto, el plato está apagado y no hace falta reabrir. Los 5 s se cuentan desde que termina el intento.
5. Cambio de puertos: `HelpersConfig.upDateConfig` guarda, actualiza `ConfigController` y `conectarPlatos()` conecta los platos activos (`recibirPeso()`) y corta los demás (`dejarDeRecibir()`).
6. El botón `> 0 <` de `PlatoWidget` llama a `ComandosPlato.enviarCero`, que abre un socket TCP al puerto 80 de la IP del plato (`Conexion.cn`), manda `GET /peso?cero=1` y lo cierra. El número de plato sale del `buttonKeyPlato` ('1'..'9'). Sin IP conocida (el plato nunca mandó datos) no se envía nada. La conexión TCP tiene un timeout de 3 s.
7. El botón **Cero general** de `BarraEnsayo` llama a `ComandosPlato.enviarCeroGeneral`, que manda `enviarCero(n)` a las celdas del ensayo **en secuencia** (`Conexion.cn` es un solo socket) y devuelve los platos que fallaron. El botón queda deshabilitado mientras manda, y un SnackBar avisa el resultado (los fallidos por `nombrePlato(n)`).
8. Cualquier cero que se envió (el de un plato, o el general con al menos un plato OK) llama `EnsayoController.borrarEstatico()`; si había estático, el SnackBar agrega "Volvé a tomar el estático".
9. **Tomar estático** (`BarraEnsayo`) guarda los pesos actuales de las celdas en uso como referencia (`tomarEstatico`, 2 decimales, inválido = 0) y pasa el estado a `listo`. Si hay platos desconectados pide confirmación antes. Cero general y Tomar estático se deshabilitan en estado `registrando`.
10. **Registrar maniobra** (`BarraEnsayo`, solo en estado `listo`) llama `EnsayoController.iniciarManiobra()`: las celdas en uso registran máx/mín y el estado pasa a `registrando`. Mientras corre, `PlatoWidget` muestra `▼ mín` / `▲ máx` en vivo dentro del recuadro del peso (al terminar quedan los de la última maniobra; descartarla los borra), los `> 0 <` se deshabilitan y la barra muestra el número de maniobra y el tiempo. Mientras registra, la pantalla no se apaga (`wakelock_plus`). **Terminar maniobra** llama `terminarManiobra()`, que guarda la maniobra en la base (la primera del ensayo inserta antes la fila de `tensayos`); `HelpersEnsayos.avisarGuardado` avisa con un SnackBar si se guardó y después se muestra el diálogo con la `TablaManiobra`.
11. **Alarma**: en cada `Obx`, `EnsayoController.alarma(n, ...)` compara el máximo de la maniobra (o el peso actual si no hay maniobra o todavía no llegaron lecturas) con la capacidad de la celda y el umbral (`estadoCelda`). `PlatoWidget` pinta el borde y el título en ámbar (al límite) o rojo (excede), con los colores de `TablaManiobra.colorEstado`. Sin capacidad no hay alarma.

## Flujo de datos por BLE

1. `FuenteConfigurada.iniciar` elige la fuente según `ConfigController.tipoConexion`. `FuenteBle` toma la MAC de `vinculadoBle(equipoBle(n))` (sin equipo vinculado no hace nada) y llama `ServicioBle.escuchar` con su canal.
2. Los dos platos de un juego comparten la conexión. `ServicioBle` conecta los equipos en cola, de a uno; un intento que quedó viejo (cambió la dirección o se pasó a WiFi) se descarta por `sesion`.
3. `EnlaceFbp` pide los permisos una vez por sesión, busca la MAC escaneando 5 s (como mucho 4 escaneos cada 30 s) y activa las notificaciones. Cada una pasa por `BleScaleParser` y se reparte por canal.
4. Reconexión: la dispara el timer de `PesoController`, pero solo si el equipo entero está cortado o lleva 8 s sin mandar nada. Si falta `peso2`, el plato DER queda desconectado sin cortar al IZQ.
5. Por BLE `adreess` es la MAC, así que `ComandosPlato.ipPlato` devuelve null: la calibración no sale por WiFi.
6. Cero: `ComandosPlato.enviarCero` elige según `tipoConexion`; por BLE llama `ServicioBle.enviarCero`, que escribe `AT+CERO\r\n` o `AT+CERO2\r\n` solo si esa celda mandó peso en los últimos 5 s (así `AT+CERO2` no llega a un equipo de un canal). `true` quiere decir enviado: el equipo no confirma. El cero general y el borrado del estático son los mismos que por WiFi.
7. Calibración: `ComandosPlato.leerCalibracionBle` llama `ServicioBle.pedirCalibracion`, que activa la recepción por `ABF2` (la primera vez), manda `AT+CELDACFG?\r\n` o `AT+CELDACFG2?\r\n` con la misma condición que el cero y espera la respuesta de ese canal hasta 5 s. No corta el peso. `ComandosPlato.enviarCalibracionBle` manda `AT+CELDACFG=...` o `AT+CELDACFG2=...` con los 9 campos y, como el `OK` del equipo no dice qué quedó guardado, relee (hasta 3 veces, con 1 s de pausa) y compara con lo enviado.

## Calibración de un plato (WiFi HTTP)

Protocolo en [docs/CALIBRACION_WIFI.md](docs/CALIBRACION_WIFI.md); plan en [docs/plan_calibracion.md](docs/plan_calibracion.md).

1. En `DialogConfig`, el botón de calibrar de un plato hace `Navigator.pushNamed(context, 'calibracion', arguments: n)`. El diálogo queda abierto debajo: al volver, los puertos sin guardar siguen como estaban.
2. `CalibracionPage` toma la IP con `ComandosPlato.ipPlato(n)` (la de origen de los datagramas UDP). Sin IP (el plato todavía no mandó datos) muestra el aviso y Reintentar, y no pide nada.
3. Lee con `CalibracionWifi.leer(ip)`: `/config?json=1` (firmware clásico) y, si falla o no da 200, `/configjson?json=1` (ESP32). Las dos respuestas se convierten al `CalibracionModel` común. Si ninguna sirve, aviso y "Leer de nuevo".
4. **Enviar calibración** valida los 10 campos, pide confirmación (el indicador se reinicia) y llama `CalibracionWifi.enviar`: `/save?<toSaveQuery>` y, con 200, `/save?reset=1`. `capacidad_maxima` no se envía. Con éxito o con error, avisa con un SnackBar y vuelve a leer.
5. Todas las peticiones tienen timeout de 5 s. Van con `package:http` (no por `Conexion.cn`, que queda solo para el cero).

## Base de datos (sqflite, `platos.db`, versión 6)

`onCreate` crea todo el esquema. `onUpgrade` con `oldVersion < 2` crea las tablas de ensayos (la v1 solo tenía
`tconfig` y las pesadas) y con `oldVersion < 3` hace `DROP TABLE IF EXISTS` de `tpesadas_9platos` y `tpesadas_base`
(las pesadas de la app vieja se pierden; `tconfig` se conserva). Con `oldVersion < 4` agrega a `tconfig` las columnas
`platoN` que falten (`DBconfig.completarColumnas`, con el puerto por defecto): una base creada en v1 tenía la tabla de 4
platos y el `UPDATE` de la configuración fallaba con "no such column: plato5". Con `oldVersion < 5` agrega `tipo_conexion` a `tconfig` (en `udp`) y crea `tequipos_ble`; con `oldVersion < 6` agrega `cantidad_celdas` (en 9).

| Tabla | Contenido |
|---|---|
| `tconfig` | Una sola fila (`id = 1`): `plato1..plato9` con los puertos (por defecto 8001..8009), `tipo_conexion` (`udp` o `ble`) y `cantidad_celdas` (3 a 9). |
| `tequipos_ble` | Una fila por equipo BLE vinculado: `equipo` (PK), `direccion` (MAC, única), `nombre`. Se reemplaza entera al guardar la configuración, en la misma transacción. |
| `tensayos` | `id`, `tolva`, `fecha` (dd/MM/yyyy, la de la primera maniobra), `created_at` (ISO 8601). |
| `tmaniobras` | `id`, `ensayo_id` (FK a `tensayos` `ON DELETE CASCADE`, con índice), `numero`, `hora_inicio` / `hora_fin` (HH:mm:ss), `duracion_ms`, `umbral` (copiado del ensayo). |
| `tmaniobras_platos` | PK (`maniobra_id`, `plato`), FK a `tmaniobras` `ON DELETE CASCADE`: `estatico`, `maximo`, `minimo`, `lecturas`, `capacidad` (copiada del ensayo). |

- Ensayos: `insertEnsayo` (cabecera, devuelve el id o -1), `insertManiobra` (cabecera + un plato por celda en uso, en una transacción,
  id o -1), `getEnsayos` (id descendente, con sus maniobras por número y sus platos) y `deleteEnsayo` /
  `deleteManiobra` / `deleteEnsayos`, que confían en el CASCADE. Los lee `EnsayosPage` (historial).
- `PRAGMA foreign_keys = ON` se ejecuta en `onConfigure`, o sea en cada apertura (en sqflite el pragma es por conexión).
- Si hace falta cambiar el esquema: subir `dbVersion` y escribir `onUpgrade`, o desinstalar la app en el dispositivo de prueba.

## Guardado, historial y exportación

Ya no hay pesadas (se quitaron en el paso 13 del plan de ensayo): solo se guardan las maniobras, en las tablas de ensayos.

1. `NuevePlatosPage` recalcula el total y los % en vivo en cada `Obx` (`setPesoTotalByList` con los pesos de las celdas en uso); no se guardan.
2. Historial: el botón del Home lleva a `EnsayosPage` (ruta `ensayos`).
3. Exportación de ensayos: `compartirArchivo` (botón compartir del Home) llama `Exportar.writeFileEnsayos`, que genera `ensayos.xlsx` (en `getExternalStorageDirectory()` en Android) con la hoja `maniobras`, **una fila por maniobra y plato**, de los ensayos más viejos a los más nuevos (`Exportar.filasEnsayos`): `ensayo_id`, `tolva`, `fecha`, `maniobra`, `hora_inicio`, `hora_fin`, `duracion_s` (1 decimal), `plato`, `nombre`, `capacidad`, `estatico`, `maximo`, `minimo`, `lecturas`, `factor_cresta`, `por_cap` y `estado` (con el umbral copiado en la maniobra). El encabezado sale de las claves de `ManiobraModel.toExportRows`. Devuelve 1, 0 sin maniobras o -1 si falla; con 0 o -1 un SnackBar avisa y no se comparte. Si no, lo comparte con share_plus (asunto "Balanzas Hook, ensayo de tolva").

## Tests

- `test/controllers/calculos_9platos_test.dart`: total, subtotal de juego, porcentajes de plato, juego y lado, total cero y pesos inválidos.
- `test/BaseDeDatos/settings/db_config_test.dart`: SQL de `DBconfig.completarColumnas` (tabla de 4 platos y tabla completa) y de `tipo_conexion`.
- `test/widgets/nueve_platos/cantidad_celdas_test.dart`: `NuevePlatosPage` con 3 a 9 celdas (platos, juegos y total) e `InicioEnsayoPage` con 4 (conserva las capacidades ocultas).
- `test/config/platos_cantidad_test.dart`: platos que se usan con cada cantidad de celdas.
- `test/config/platos_ble_test.dart`: equipo y canal BLE de cada plato.
- `test/data/ble/ble_scale_parser_test.dart`: `BleScaleParser` (uno y dos canales, pesos nulos o no numéricos, `estBalanza`, tramas que no son JSON de peso).
- `test/data/ble/servicio_ble_test.dart`: `ServicioBle` y `FuenteBle` con un enlace falso (conexión compartida, de a un equipo, falta de `peso2`, equipo mudo, corte, intentos descartados, intercambio de direcciones, comando de cero de cada canal y casos en que no se envía; pedido de calibración: cada canal, respuesta partida y sin respuesta; envío de la calibración) y con el timer de `PesoController`.
- `test/data/fuente_configurada_test.dart`: `FuenteConfigurada` elige la fuente y detiene la otra.
- `test/Models/config_model_test.dart`: `ConfigModel` (tipo de conexión, equipos), `EquipoBleModel` y `ConfigController.setConfig`.
- `test/BaseDeDatos/ensayos/service_ensayos_test.dart`: `ServiceEnsayos` contra `test/moks/db_ensayos_mock.dart` (base en memoria con ids, orden descendente, cascada y `fallar` para simular -1).
- `test/Providers/ensayos_provider_test.dart`: `EnsayosProvider` contra `DbEnsayosMock` (emite sin oyente, borrar uno y todos, después de `dispose`).
- `test/widgets/ensayos/ensayos_page_test.dart`: `EnsayosPage` en un teléfono angosto (tarjetas, expandir con las tablas, deslizar con cancel y OK, borrar todo).
- `test/Models/ensayo_model_test.dart`: `toDb` / `fromDb` de `EnsayoModel`, `ManiobraModel` y `ManiobraPlato`, y `copyWith`.
- `test/Models/maniobra_export_test.dart`: orden de columnas y valores de `ManiobraModel.toExportRows` (ejemplo del documento, plato sin capacidad ni lecturas) y orden de `Exportar.filasEnsayos`.
- `test/Models/recibir_peso_model_test.dart` y `test/widgets/home/batery_widget_test.dart`: batería.
- `test/controllers/ensayo_controller_test.dart`: valores iniciales de `EnsayoController`, `iniciarEnsayo`, `tomarEstatico` (con `leerPesos` inyectado), `borrarEstatico`, iniciar / terminar / descartar maniobra (con `platos` inyectado), pantalla encendida durante la maniobra (con `pantallaEncendida` inyectado), guardado de las maniobras (con `ensayos` inyectado: un ensayo por tolva, umbral y capacidad copiados, reintento si falla) y `alarma` (peso actual, máximo durante la maniobra, sin capacidad, umbral del ensayo).
- `test/widgets/nueve_platos/plato_widget_alarma_test.dart`: colores del título y el borde de `PlatoWidget` según `nivelAlarma`, en un teléfono chico sin desbordes, y el mínimo (izq) y máximo (der) dentro del plato (con valores y con `-`); ícono de conexión WiFi o Bluetooth.
- `test/Models/calibracion_model_test.dart`: parseo clásico (ejemplo del documento con `correccion` entero) y ESP32 (ejemplo, tabla de `floatDesdeU64`, `type` que no es `u64`, `kgFiltroMov` truncado, sin `Configuracion.Balanza`), `toSaveQuery` (nombres, orden, `10.0`, sin capacidad), `completa` y `copyWith`.
- `test/Models/calibracion_ble_model_test.dart`: `CalibracionBleModel.parsear` (respuesta real, campos de más o de menos, valores inválidos) y `formatear`.
- `test/Models/maniobra_plato_test.dart`: factor de cresta, % cap y estado (ejemplo del documento, = umbral, = 100 %, > 100 %, capacidad vacía o 0, estático 0, sin lecturas, redondeo).
- `test/widgets/nueve_platos/dialog_maniobra_test.dart`: `formatoDuracion` y el diálogo con la tabla en un teléfono angosto.
- `test/widgets/nueve_platos/dialog_salir_test.dart`: `mensajeSalida` en cada situación (sin maniobras, con estático, maniobras guardadas, maniobra en curso).
- `test/domain/registro_max_min_test.dart`: secuencia de pesos, primera lectura, negativos y reinicio.
- `test/controllers/peso_controller_fuente_test.dart`: `PesoController` con una `FuentePeso` falsa (lectura, desconexión a los 5 s, reconexión solo si la fuente la necesita, cierre).
- `test/controllers/peso_controller_registro_test.dart`: `iniciarRegistro` / `registrarLectura` / `detenerRegistro` / `limpiarRegistro` de `PesoController` (sin UDP).
- `test/Providers/calibracion_wifi_test.dart`: `CalibracionWifi` con `MockClient` (lectura clásica, fallback a ESP32 por excepción, 404, JSON inválido y timeout, ESP32 inválido, los dos fallan; envío con la URL del documento y el reset, reset que falla, código ≠ 200 y error de red sin reset, modelo incompleto sin peticiones).
- `test/widgets/calibracion/calibracion_page_test.dart`: `CalibracionPage` en un teléfono angosto con servicio falso (valores leídos, campo que no vino, sin IP y Reintentar, error de lectura, campo inválido que no envía, envío del modelo editado con botones deshabilitados y relectura, envío fallido, cancelar; por Bluetooth: 9 campos, rangos, envío y cada resultado).
- `test/widgets/home/dialog_config_test.dart`: `DialogConfig` en un teléfono angosto (un botón de calibrar por plato con su tooltip, cada botón abre `'calibracion'` con su número, al volver el diálogo sigue con los puertos editados sin guardar; en Bluetooth: filas, vincular sin repetir, desvincular, aviso sin permisos y calibrar cada celda solo con lo guardado, mover un equipo que estaba en un lugar oculto; cambio de cantidad).
- `test/widgets/home/home_page_test.dart`: la tarjeta del Home muestra el puerto por WiFi y el equipo por Bluetooth.
- `test/helpers/comandos_plato_test.dart`: `ComandosPlato.ipPlato` (IP conocida, `'0'` o vacío, plato no registrado, BLE), cero general por BLE y `enviarCalibracionBle` (cada resultado).
- `test/helpers/preferencias_ensayo_test.dart`: `PreferenciasEnsayo` con `SharedPreferences.setMockInitialValues` (valores por defecto, guardar y leer, claves).
- `integration_test/app_test.dart` está vacío.

## Pendientes conocidos

- No hay pruebas automáticas de UDP ni de la base real (sqflite); se prueban con las balanzas en un teléfono (ver la verificación en `docs/plan_9_platos.md` y `docs/plan_ensayo.md`).

## Legacy y trampas

- `HelpersConfig.upDateConfig` hace `Navigator.pop` antes de guardar. `HelpersConfig.guardarConfig` (insert) quedó de la app vieja; la configuración se crea en `main.dart`.
- En `CalculosController` quedaron nombres de la época de ejes: `calculoPorcentajePorEje` calcula el % de un juego y `EjeWidget` dibuja el recuadro "JUEGO N" (usa `calculoEje`).
- `RecibirPesoModel.setTension` convierte voltios en nivel 1..5 con `Bateria.porcentaje`; `BateryWidget` dibuja el ícono según ese nivel.
- Hay dos temas (`ThemeApp` en `config/theme.dart` y `ThemePlatos` en `Theme/theme.dart`); se usan mezclados.
- `assets/` tiene splash viejos (`splashviejo.png`, `splash12viejo.png`) que no usa el código.
- `.github/modernize/` es basura de una extensión de VS Code (Java upgrade), no CI del proyecto.

## Documentación de referencia

- `README.md`: descripción e historial.
- `docs/MANUAL_USUARIO.md` (y `docs/Platos Tester.pdf`): manual del operador con capturas reales de la tablet en
  `docs/manual/img/`. Si cambia la UI, actualizar el texto y la captura; el PDF se regenera desde el Markdown
  (markdown-it + Edge headless `--print-to-pdf`).
- `docs/plan_9_platos.md`: plan de la reforma de 4 a 9 platos (PRs 1..10) y checklist de verificación con las balanzas.
- `docs/plan_ensayo.md`: plan **pendiente** del modo ensayo de tolva (inicio con tolva y capacidad nominal por celda sobre `assets/tolva.png`, guardadas en SharedPreferences; estático, maniobra con máx/mín, alarma, historial de ensayos). Se implementa de a un paso por PR; leer el paso pedido antes de empezar.
- `docs/CALIBRACION_WIFI.md`: protocolo HTTP de lectura (`/config?json=1` clásico, `/configjson?json=1` ESP32) y
  envío (`/save`) de la calibración del indicador.
- `docs/plan_calibracion.md`: plan de la calibración de cada plato por WiFi (modelos de parseo, servicio HTTP,
  pantalla de calibración y botón en la configuración). Se implementa de a un paso por PR.
- `docs/protocolo_ble.md`: protocolo BLE (UUID, JSON de peso, comandos AT), lo definido para los equipos de dos canales y
  la lista de lo que falta definir con el equipo de firmware.
- `docs/plan_cantidad_celdas.md`: plan de la cantidad de celdas seleccionable, de 3 a 9 (hecho).
- `docs/plan_ble.md`: plan de la conexión por BLE (pasos 1 a 8 hechos) y lo que falta probar antes de pasar a `main`. Se implementa de a un paso por PR; leer el paso pedido
  antes de empezar.
