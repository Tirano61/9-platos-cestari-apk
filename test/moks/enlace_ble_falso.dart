import 'dart:async';
import 'dart:convert';

import 'package:nueve_platos_cestari/data/ble/enlace_ble.dart';

// Errores de uso del enlace. No se usa expect ahi: el servicio atrapa todo lo
// que lanza conectar y el test pasaria igual.
final List<String> erroresEnlace = [];

class ConexionFalsa implements ConexionBle {
  ConexionFalsa(this.direccion, this._abiertas) {
    // Un equipo admite una sola conexion.
    if (!_abiertas.add(direccion)) erroresEnlace.add('$direccion ya estaba conectado');
  }

  final String direccion;
  final Set<String> _abiertas;
  final _tramas = StreamController<List<int>>.broadcast(sync: true);

  @override
  Stream<List<int>> get tramas => _tramas.stream;

  @override
  bool conectada = true;

  @override
  Future<void> cerrar() async {
    await Future<void>.delayed(Duration.zero); // no es instantaneo
    conectada = false;
    _abiertas.remove(direccion);
  }

  /// Comandos enviados al equipo.
  final List<String> comandos = [];
  bool fallaEnvio = false;

  @override
  Future<void> enviar(String comando) async {
    if (fallaEnvio) throw StateError('escritura rechazada');
    comandos.add(comando);
  }

  final _respuestas = StreamController<List<int>>.broadcast(sync: true);

  @override
  Future<Stream<List<int>>> respuestas() async => _respuestas.stream;

  void responder(String texto) => _respuestas.add(utf8.encode(texto));

  void mandar(String json) => _tramas.add(utf8.encode(json));
}

class EnlaceFalso implements EnlaceBle {
  final List<ConexionFalsa> conexiones = [];
  final Set<String> abiertas = {};
  bool falla = false;
  Completer<void>? demora;
  int enCurso = 0;
  int intentos = 0;

  @override
  Stream<List<EquipoBleVisto>> buscar() => const Stream.empty();

  @override
  Future<ConexionBle> conectar(String direccion) async {
    intentos++;
    if (++enCurso > 1) erroresEnlace.add('dos conexiones a la vez');
    try {
      await (demora?.future ?? Future<void>.delayed(Duration.zero));
      if (falla) throw StateError('no encontrado');
      final conexion = ConexionFalsa(direccion, abiertas);
      conexiones.add(conexion);
      return conexion;
    } finally {
      enCurso--;
    }
  }
}
