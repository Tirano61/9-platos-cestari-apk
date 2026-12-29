import 'dart:async';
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

  static const Duration _duracionBusqueda = Duration(seconds: 5);
  static const Duration _tiempoConexion = Duration(seconds: 10);

  /// Android deja de entregar resultados (sin avisar) si la app arranca mas de
  /// 5 escaneos en 30 s: se usan 4 como maximo.
  static const int _maxEscaneos = 4;
  static const Duration _ventanaEscaneos = Duration(seconds: 30);
  final List<DateTime> _iniciosEscaneo = [];

  /// Equipos vistos en algun escaneo: se conectan sin volver a escanear.
  final Set<String> _vistos = {};

  /// Fin del ultimo escaneo que duro completo. Con varios equipos apagados,
  /// los que esperan turno aprovechan ese resultado y no escanean cada uno.
  DateTime? _finEscaneoCompleto;
  static const Duration _validezEscaneo = Duration(seconds: 3);

  /// Los permisos se piden una vez por sesion; despues solo se consultan. Si
  /// no, al estar denegados la reconexion mostraria el dialogo cada 5 s.
  bool _permisosPedidos = false;

  @override
  Future<ConexionBle> conectar(String direccion) async {
    await _asegurarPermisos();
    await _asegurarEncendido();
    await _buscar(direccion);

    final device = BluetoothDevice.fromId(direccion);
    try {
      await device.connect(timeout: _tiempoConexion);
      final caracteristica = _buscarNotify(await device.discoverServices());
      await caracteristica.setNotifyValue(true);
      return _ConexionFbp(device, caracteristica);
    } catch (_) {
      // Apagado o fuera de alcance: el proximo intento lo busca escaneando.
      _vistos.remove(direccion.toUpperCase());
      // Conectado a medias no vuelve a anunciarse.
      await device.disconnect().catchError((_) {});
      rethrow;
    }
  }

  BluetoothCharacteristic _buscarNotify(List<BluetoothService> servicios) {
    for (final servicio in servicios) {
      if (servicio.uuid != _servicioNotify) continue;
      for (final caracteristica in servicio.characteristics) {
        if (caracteristica.uuid == _caracteristicaNotify) return caracteristica;
      }
    }
    throw StateError('el equipo no tiene la caracteristica de peso');
  }

  /// Vuelve si el equipo ya se vio o aparece en un escaneo; si no, lanza.
  Future<void> _buscar(String direccion) async {
    final buscada = direccion.toUpperCase();
    if (_vistos.contains(buscada)) return;

    final ahora = DateTime.now();
    final fin = _finEscaneoCompleto;
    if (fin != null && ahora.difference(fin) < _validezEscaneo) {
      throw StateError('equipo no encontrado');
    }
    _iniciosEscaneo.removeWhere((t) => ahora.difference(t) >= _ventanaEscaneos);
    if (_iniciosEscaneo.length >= _maxEscaneos) {
      throw StateError('demasiados escaneos seguidos, se espera');
    }

    final encontrado = Completer<void>();
    final sub = FlutterBluePlus.onScanResults.listen((resultados) {
      _vistos.addAll([for (final r in resultados) r.device.remoteId.str.toUpperCase()]);
      if (_vistos.contains(buscada) && !encontrado.isCompleted) encontrado.complete();
    });
    try {
      _iniciosEscaneo.add(ahora);
      await FlutterBluePlus.startScan(androidCheckLocationServices: await _androidHasta11());
      await encontrado.future.timeout(_duracionBusqueda, onTimeout: () {
        _finEscaneoCompleto = DateTime.now();
        throw StateError('equipo no encontrado');
      });
    } finally {
      await FlutterBluePlus.stopScan();
      await sub.cancel();
    }
  }

  Future<void> _asegurarEncendido() async {
    final estado = await FlutterBluePlus.adapterState.first.timeout(const Duration(seconds: 3));
    if (estado != BluetoothAdapterState.on) throw StateError('Bluetooth apagado');
  }

  Future<void> _asegurarPermisos() async {
    final permisos = await _androidHasta11()
        ? [Permission.locationWhenInUse]
        : [Permission.bluetoothScan, Permission.bluetoothConnect];
    final pedir = !_permisosPedidos;
    _permisosPedidos = true;

    final estados = pedir
        ? (await permisos.request()).values
        : [for (final permiso in permisos) await permiso.status];
    if (!estados.every((estado) => estado.isGranted)) {
      throw StateError('sin permisos de Bluetooth');
    }
  }

  /// Hasta Android 11 el escaneo BLE necesita ubicacion (permiso y servicio).
  Future<bool> _androidHasta11() async =>
      Platform.isAndroid && (await DeviceInfoPlugin().androidInfo).version.sdkInt < 31;
}

class _ConexionFbp implements ConexionBle {
  _ConexionFbp(this._device, this._caracteristica);

  final BluetoothDevice _device;
  final BluetoothCharacteristic _caracteristica;

  // onValueReceived y no lastValueStream: este reemite al suscribirse el
  // ultimo valor y marcaria el plato conectado con un peso viejo.
  @override
  Stream<List<int>> get tramas => _caracteristica.onValueReceived;

  @override
  bool get conectada => _device.isConnected;

  @override
  Future<void> cerrar() async {
    try {
      await _device.disconnect();
    } catch (e) {
      debugPrint('BLE ${_device.remoteId.str}: error al desconectar: $e');
    }
  }
}
