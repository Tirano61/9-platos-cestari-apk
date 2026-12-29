import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:nueve_platos_cestari/data/ble/enlace_ble.dart';
import 'package:permission_handler/permission_handler.dart';

/// [EnlaceBle] con flutter_blue_plus.
class EnlaceFbp implements EnlaceBle {
  // docs/protocolo_ble.md
  static final Guid _servicioNotify = Guid('0000ABF0-0000-1000-8000-00805F9B34FB');
  static final Guid _caracteristicaNotify = Guid('0000ABF1-0000-1000-8000-00805F9B34FB');
  static final Guid _servicioEscritura = Guid('0000ABF6-0000-1000-8000-00805F9B34FB');
  static final Guid _caracteristicaEscritura = Guid('0000ABF2-0000-1000-8000-00805F9B34FB');

  static const Duration _duracionBusqueda = Duration(seconds: 5);
  static const Duration _tiempoConexion = Duration(seconds: 10);

  /// Android deja de entregar resultados (sin avisar) si la app arranca mas de
  /// 5 escaneos en 30 s. La reconexion automatica usa 4 como maximo, asi queda
  /// uno para cuando el usuario busca equipos.
  static const int _maxEscaneos = 5;
  static const Duration _ventanaEscaneos = Duration(seconds: 30);
  final List<DateTime> _iniciosEscaneo = [];

  /// El escaneo es uno solo, compartido entre la reconexion y [buscar]: se corta
  /// cuando no lo usa nadie.
  int _usuariosEscaneo = 0;
  Future<void>? _arranqueEscaneo;

  /// Nombre de cada equipo visto en algun escaneo, por direccion: se conectan
  /// sin volver a escanear.
  final Map<String, String> _vistos = {};

  /// Fin del ultimo escaneo que duro completo. Con varios equipos apagados,
  /// los que esperan turno aprovechan ese resultado y no escanean cada uno.
  DateTime? _finEscaneoCompleto;
  static const Duration _validezEscaneo = Duration(seconds: 3);

  static const Duration _duracionBusquedaUsuario = Duration(seconds: 10);

  /// Los permisos se piden una vez por sesion; despues solo se consultan. Si
  /// no, al estar denegados la reconexion mostraria el dialogo cada 5 s.
  bool _permisosPedidos = false;
  Future<void>? _pedidoPermisos;

  @override
  Future<ConexionBle> conectar(String direccion) async {
    final pedir = !_permisosPedidos;
    _permisosPedidos = true;
    await _asegurarPermisos(pedir: pedir);
    if (!await _encendido()) throw ErrorBle.apagado;
    await _esperarEquipo(direccion);

    final device = BluetoothDevice.fromId(direccion);
    try {
      await device.connect(timeout: _tiempoConexion);
      final servicios = await device.discoverServices();
      final notify = _caracteristica(servicios, _servicioNotify, _caracteristicaNotify);
      if (notify == null) throw StateError('el equipo no tiene la caracteristica de peso');
      await notify.setNotifyValue(true);
      return _ConexionFbp(
        device,
        notify,
        _caracteristica(servicios, _servicioEscritura, _caracteristicaEscritura),
      );
    } catch (_) {
      // Apagado o fuera de alcance: el proximo intento lo busca escaneando.
      _vistos.remove(direccion);
      // Conectado a medias no vuelve a anunciarse.
      await device.disconnect().catchError((_) {});
      rethrow;
    }
  }

  BluetoothCharacteristic? _caracteristica(
    List<BluetoothService> servicios,
    Guid uuidServicio,
    Guid uuidCaracteristica,
  ) {
    for (final servicio in servicios) {
      if (servicio.uuid != uuidServicio) continue;
      for (final caracteristica in servicio.characteristics) {
        if (caracteristica.uuid == uuidCaracteristica) return caracteristica;
      }
    }
    return null;
  }

  @override
  Stream<List<EquipoBleVisto>> buscar() {
    final cancelado = Completer<void>();
    late final StreamController<List<EquipoBleVisto>> salida;

    Future<void> correr() async {
      final encontrados = <String, String>{};
      void emitir() {
        if (cancelado.isCompleted) return;
        final equipos = [
          for (final MapEntry(key: direccion, value: nombre) in encontrados.entries)
            EquipoBleVisto(direccion: direccion, nombre: nombre),
        ]..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
        salida.add(equipos);
      }

      StreamSubscription<List<ScanResult>>? sub;
      var escaneando = false;
      try {
        await _asegurarPermisos(pedir: true);
        if (cancelado.isCompleted) return;
        if (!await _encendido()) {
          // Espera a que el usuario responda el dialogo del sistema.
          await FlutterBluePlus.turnOn(timeout: 60).catchError((_) {});
          if (!await _encendido()) throw ErrorBle.apagado;
        }
        if (cancelado.isCompleted) return;

        // Los que ya estan conectados a la app no se anuncian.
        for (final device in FlutterBluePlus.connectedDevices) {
          final direccion = device.remoteId.str;
          final nombre = _vistos[direccion] ?? device.platformName.trim();
          if (nombre.isNotEmpty) encontrados[direccion] = nombre;
        }
        emitir();

        sub = FlutterBluePlus.onScanResults.listen((resultados) {
          final antes = encontrados.length;
          _anotar(resultados);
          for (final r in resultados) {
            final nombre = _vistos[r.device.remoteId.str]!;
            if (nombre.isNotEmpty) encontrados[r.device.remoteId.str] = nombre;
          }
          if (encontrados.length != antes) emitir();
        }, onError: (Object error) {
          if (!cancelado.isCompleted) salida.addError(error);
        });
        escaneando = true;
        await _tomarEscaneo();
        await Future.any([Future<void>.delayed(_duracionBusquedaUsuario), cancelado.future]);
      } catch (error) {
        if (!cancelado.isCompleted) salida.addError(error);
      } finally {
        if (escaneando) await _liberarEscaneo();
        await sub?.cancel();
        await salida.close();
      }
    }

    salida = StreamController(
      onListen: correr,
      onCancel: () {
        if (!cancelado.isCompleted) cancelado.complete();
      },
    );
    return salida.stream;
  }

  /// Vuelve si el equipo ya se vio o aparece en un escaneo; si no, lanza.
  Future<void> _esperarEquipo(String direccion) async {
    if (_vistos.containsKey(direccion)) return;

    final fin = _finEscaneoCompleto;
    if (fin != null && DateTime.now().difference(fin) < _validezEscaneo) {
      throw StateError('equipo no encontrado');
    }
    if (_arranqueEscaneo == null && _escaneosRecientes() >= _maxEscaneos - 1) {
      throw ErrorBle.demasiadasBusquedas;
    }

    final encontrado = Completer<void>();
    final sub = FlutterBluePlus.onScanResults.listen((resultados) {
      _anotar(resultados);
      if (_vistos.containsKey(direccion) && !encontrado.isCompleted) encontrado.complete();
    }, onError: (Object error) => debugPrint('BLE: error al escanear: $error'));
    try {
      await _tomarEscaneo();
      await encontrado.future.timeout(_duracionBusqueda, onTimeout: () {
        _finEscaneoCompleto = DateTime.now();
        throw StateError('equipo no encontrado');
      });
    } finally {
      await _liberarEscaneo();
      await sub.cancel();
    }
  }

  void _anotar(List<ScanResult> resultados) {
    for (final r in resultados) {
      final anunciado = r.advertisementData.advName.trim();
      final nombre = anunciado.isNotEmpty ? anunciado : r.device.platformName.trim();
      // El nombre puede venir en un anuncio y faltar en el siguiente.
      if (nombre.isNotEmpty || !_vistos.containsKey(r.device.remoteId.str)) {
        _vistos[r.device.remoteId.str] = nombre;
      }
    }
  }

  int _escaneosRecientes() {
    final ahora = DateTime.now();
    _iniciosEscaneo.removeWhere((t) => ahora.difference(t) >= _ventanaEscaneos);
    return _iniciosEscaneo.length;
  }

  /// Arranca el escaneo o se suma al que esta en curso. Aunque lance, cada
  /// llamada se cierra con [_liberarEscaneo].
  Future<void> _tomarEscaneo() {
    _usuariosEscaneo++;
    return _arranqueEscaneo ??= _arrancarEscaneo();
  }

  Future<void> _arrancarEscaneo() async {
    if (_escaneosRecientes() >= _maxEscaneos) throw ErrorBle.demasiadasBusquedas;
    _iniciosEscaneo.add(DateTime.now());
    await FlutterBluePlus.startScan(androidCheckLocationServices: await _androidHasta11());
  }

  Future<void> _liberarEscaneo() async {
    if (--_usuariosEscaneo > 0) return;
    _arranqueEscaneo = null;
    await FlutterBluePlus.stopScan();
  }

  Future<bool> _encendido() async {
    final estado = await FlutterBluePlus.adapterState.first.timeout(const Duration(seconds: 3));
    return estado == BluetoothAdapterState.on;
  }

  /// Un solo pedido a la vez: permission_handler falla si ya hay uno abierto.
  Future<void> _asegurarPermisos({required bool pedir}) {
    final enCurso = _pedidoPermisos;
    if (enCurso != null) return enCurso;
    if (!pedir) return _verificarPermisos(pedir: false);
    return _pedidoPermisos =
        _verificarPermisos(pedir: true).whenComplete(() => _pedidoPermisos = null);
  }

  Future<void> _verificarPermisos({required bool pedir}) async {
    final permisos = await _androidHasta11()
        ? [Permission.locationWhenInUse]
        : [Permission.bluetoothScan, Permission.bluetoothConnect];
    final estados = pedir
        ? (await permisos.request()).values
        : [for (final permiso in permisos) await permiso.status];
    if (estados.any((estado) => estado.isPermanentlyDenied)) throw ErrorBle.permisosBloqueados;
    if (!estados.every((estado) => estado.isGranted)) throw ErrorBle.sinPermisos;
  }

  /// Hasta Android 11 el escaneo BLE necesita ubicacion (permiso y servicio).
  Future<bool> _androidHasta11() async =>
      Platform.isAndroid && (await DeviceInfoPlugin().androidInfo).version.sdkInt < 31;
}

class _ConexionFbp implements ConexionBle {
  _ConexionFbp(this._device, this._notify, this._escritura);

  final BluetoothDevice _device;
  final BluetoothCharacteristic _notify;
  final BluetoothCharacteristic? _escritura;

  // onValueReceived y no lastValueStream: este reemite al suscribirse el
  // ultimo valor y marcaria el plato conectado con un peso viejo.
  @override
  Stream<List<int>> get tramas => _notify.onValueReceived;

  @override
  bool get conectada => _device.isConnected;

  @override
  Future<void> enviar(String comando) async {
    final escritura = _escritura;
    if (escritura == null) throw StateError('el equipo no tiene la caracteristica de escritura');
    // Con respuesta si el equipo la soporta: confirma que recibio la escritura.
    final permite = escritura.properties;
    await escritura.write(
      utf8.encode(comando),
      withoutResponse: !permite.write && permite.writeWithoutResponse,
      timeout: 5,
    );
  }

  @override
  Future<Stream<List<int>>> respuestas() async {
    // El equipo responde por la misma caracteristica en la que se escribe.
    final escritura = _escritura;
    if (escritura == null) throw StateError('el equipo no tiene la caracteristica de escritura');
    if (!escritura.isNotifying) await escritura.setNotifyValue(true, timeout: 5);
    return escritura.onValueReceived;
  }

  @override
  Future<void> cerrar() async {
    try {
      await _device.disconnect();
    } catch (e) {
      debugPrint('BLE ${_device.remoteId.str}: error al desconectar: $e');
    }
  }
}
