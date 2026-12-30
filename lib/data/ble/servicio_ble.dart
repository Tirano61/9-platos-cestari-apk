import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nueve_platos_cestari/data/ble/ble_scale_parser.dart';
import 'package:nueve_platos_cestari/data/ble/enlace_ble.dart';
import 'package:nueve_platos_cestari/data/ble/enlace_fbp.dart';
import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';

/// Conexiones BLE: una por equipo, compartida por los platos que trae.
///
/// Cada plato escucha un canal. El equipo se conecta con el primero que
/// escucha y se desconecta cuando no queda ninguno.
class ServicioBle {
  /// Los tests pasan su [enlace] y su reloj.
  ServicioBle(this._enlace, {DateTime Function() ahora = DateTime.now}) : _ahora = ahora;

  static final ServicioBle instancia = ServicioBle(EnlaceFbp());

  /// Conectado pero sin mandar nada durante este tiempo: hay que reconectar.
  static const Duration silencioMaximo = Duration(seconds: 8);

  /// Una celda sin peso durante este tiempo no recibe comandos.
  static const Duration vigenciaLectura = Duration(seconds: 5);

  /// Espera maxima de la respuesta a un comando.
  static const Duration esperaRespuesta = Duration(seconds: 5);

  final EnlaceBle _enlace;
  final DateTime Function() _ahora;
  final BleScaleParser _parser = const BleScaleParser();
  final Map<int, _Equipo> _equipos = {};

  /// Se conecta un equipo por vez: dos escaneos o conexiones a la vez se
  /// cortan entre si.
  Future<void> _cola = Future.value();

  /// Desconexiones en curso. Si dos equipos intercambian su direccion, hay que
  /// terminar de soltarla en uno antes de conectarla en el otro.
  final Set<Future<void>> _cierres = {};

  /// Equipos cercanos para vincular (ver [EnlaceBle.buscar]).
  Stream<List<EquipoBleVisto>> buscar() => _enlace.buscar();

  /// Recibe en [onLectura] el [canal] del [equipo]. Conecta si hace falta; si
  /// el equipo ya manda datos, se suma sin tocar la conexion. No lanza.
  Future<void> escuchar({
    required int equipo,
    required int canal,
    required String direccion,
    required void Function(ScaleReading lectura) onLectura,
  }) {
    final e = _equipos.putIfAbsent(equipo, () => _Equipo(equipo));
    e.oyentes[canal] = onLectura;

    if (e.direccion == direccion) {
      final intento = e.intento;
      if (intento != null) return intento;
      if (!_sinDatos(e)) return Future.value();
    }
    e.direccion = direccion;

    late final Future<void> intento;
    intento = _conectar(e, direccion).whenComplete(() {
      if (identical(e.intento, intento)) e.intento = null;
    });
    return e.intento = intento;
  }

  /// El [canal] deja de escuchar; sin canales, el equipo se desconecta.
  Future<void> dejar({required int equipo, required int canal}) {
    final e = _equipos[equipo];
    if (e == null) return Future.value();
    e.oyentes.remove(canal);
    if (e.oyentes.isNotEmpty) return Future.value();

    _equipos.remove(equipo);
    e.sesion++; // descarta el intento en curso
    return _cerrar(e);
  }

  /// true si el equipo entero no manda nada. Que falte el peso de un solo canal
  /// no cuenta: reconectar le cortaria los datos al otro.
  bool necesitaReconexion(int equipo) {
    final e = _equipos[equipo];
    return e == null || _sinDatos(e);
  }

  /// Manda el cero de [canal] a su equipo. false si no se pudo enviar.
  ///
  /// Solo si esa celda esta mandando peso: un equipo de un canal no conoce
  /// AT+CERO2. true indica que se envio; el equipo no confirma que hizo cero.
  Future<bool> enviarCero({required int equipo, required int canal}) =>
      _enviar(equipo, canal, _comando('AT+CERO', canal));

  /// Guarda en [canal] la calibracion con esos [valores] ('4000,6000,...').
  /// true indica que se envio: para saber si quedo hay que volver a pedirla.
  /// Como el cero, solo si esa celda esta mandando peso.
  Future<bool> enviarCalibracion({
    required int equipo,
    required int canal,
    required String valores,
  }) =>
      _enviar(equipo, canal, '${_comando(_calibracion, canal)}=$valores');

  static const String _calibracion = 'AT+CELDACFG';

  Future<bool> _enviar(int equipo, int canal, String comando) async {
    final conexion = _conexionActiva(equipo, canal);
    if (conexion == null) return false;

    try {
      await conexion.enviar('$comando\r\n');
      return true;
    } catch (error) {
      debugPrint('BLE equipo $equipo canal $canal: no se pudo enviar $comando: $error');
      return false;
    }
  }

  /// Pide la calibracion de [canal] y devuelve los valores de la respuesta, sin
  /// el comando ('4000,6000,...'). null si no se pudo pedir o no respondio.
  /// Como el cero, solo si esa celda esta mandando peso.
  Future<String?> pedirCalibracion({required int equipo, required int canal}) async {
    final conexion = _conexionActiva(equipo, canal);
    if (conexion == null) return null;

    final comando = _comando(_calibracion, canal);
    final linea = RegExp('${RegExp.escape(comando)}=([^\\r\\n]*)[\\r\\n]');
    final valores = Completer<String>();
    var recibido = '';
    StreamSubscription<List<int>>? suscripcion;
    try {
      suscripcion = (await conexion.respuestas()).listen((bytes) {
        recibido += utf8.decode(bytes, allowMalformed: true);
        final respuesta = linea.firstMatch(recibido);
        if (respuesta != null && !valores.isCompleted) valores.complete(respuesta[1]);
      });
      await conexion.enviar('$comando?\r\n');
      return await valores.future.timeout(esperaRespuesta);
    } catch (error) {
      debugPrint('BLE equipo $equipo canal $canal: no se pudo leer la calibracion: $error');
      return null;
    } finally {
      unawaited(suscripcion?.cancel());
    }
  }

  /// La conexion del equipo si esa celda esta mandando peso; si no, null.
  ConexionBle? _conexionActiva(int equipo, int canal) {
    final e = _equipos[equipo];
    final conexion = e?.conexion;
    final lectura = e?.ultimaLectura[canal];
    if (conexion == null || !conexion.conectada || lectura == null) return null;
    return _ahora().difference(lectura) < vigenciaLectura ? conexion : null;
  }

  /// Los comandos del canal 2 son los del 1 con un 2.
  static String _comando(String base, int canal) => canal == 1 ? base : '$base$canal';

  bool _sinDatos(_Equipo e) {
    final conexion = e.conexion;
    return conexion == null ||
        !conexion.conectada ||
        _ahora().difference(e.ultimaTrama) >= silencioMaximo;
  }

  Future<void> _conectar(_Equipo e, String direccion) async {
    // Si cambia la direccion o se deja de escuchar mientras conecta, la sesion
    // cambia y este intento se descarta.
    final sesion = ++e.sesion;
    unawaited(_cerrar(e));

    final anterior = _cola;
    final turno = Completer<void>();
    _cola = turno.future;
    await anterior;

    ConexionBle? nueva;
    try {
      if (e.sesion != sesion) return;
      await Future.wait(_cierres.toList());
      nueva = await _enlace.conectar(direccion);
      if (e.sesion != sesion) return;

      e.conexion = nueva;
      e.ultimaTrama = _ahora();
      e.suscripcion = nueva.tramas.listen((bytes) => _recibir(e, bytes, direccion));
      debugPrint('BLE equipo ${e.numero} ($direccion): conectado');
    } catch (error) {
      debugPrint('BLE equipo ${e.numero} ($direccion): no se pudo conectar: $error');
    } finally {
      if (nueva != null && !identical(e.conexion, nueva)) await nueva.cerrar();
      turno.complete();
    }
  }

  void _recibir(_Equipo e, List<int> bytes, String direccion) {
    e.ultimaTrama = _ahora();
    _parser
        .parse(rawData: bytes, sourceId: direccion)
        .forEach((canal, lectura) {
      e.ultimaLectura[canal] = e.ultimaTrama;
      e.oyentes[canal]?.call(lectura);
    });
  }

  Future<void> _cerrar(_Equipo e) {
    final conexion = e.conexion;
    if (conexion == null) return Future.value();
    e.conexion = null;
    unawaited(e.suscripcion?.cancel());
    e.suscripcion = null;
    e.ultimaLectura.clear();

    late final Future<void> cierre;
    cierre = conexion.cerrar().whenComplete(() => _cierres.remove(cierre));
    _cierres.add(cierre);
    return cierre;
  }
}

class _Equipo {
  _Equipo(this.numero);

  final int numero;
  final Map<int, void Function(ScaleReading lectura)> oyentes = {};
  String? direccion;
  Future<void>? intento;
  int sesion = 0;
  ConexionBle? conexion;
  StreamSubscription<List<int>>? suscripcion;
  DateTime ultimaTrama = DateTime(0);

  /// Ultimo peso valido de cada canal en la conexion actual.
  final Map<int, DateTime> ultimaLectura = {};
}
