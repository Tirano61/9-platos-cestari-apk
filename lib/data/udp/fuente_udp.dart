import 'dart:async';

import 'package:nueve_platos_cestari/data/udp/udp_scale_parser.dart';
import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';
import 'package:nueve_platos_cestari/domain/ports/fuente_peso.dart';
import 'package:flutter/foundation.dart';
import 'package:udp/udp.dart';

/// Recibe por WiFi UDP las lecturas de un plato en su puerto.
class FuenteUdp implements FuentePeso {
  /// [puerto] se consulta en cada [iniciar], asi toma los cambios de la
  /// configuracion.
  FuenteUdp({required this.plato, required String Function() puerto}) : _puerto = puerto;

  final int plato;
  final String Function() _puerto;
  final UdpScaleParser _parser = const UdpScaleParser();
  UDP? _receiver;
  StreamSubscription? _subscription;
  int _generacion = 0;

  // Con el socket abierto el plato esta apagado: no hay que reabrir.
  @override
  bool get necesitaReconexion => _receiver == null;

  @override
  Future<void> iniciar(void Function(ScaleReading lectura) onLectura) async {
    final puerto = int.tryParse(_puerto());
    if (puerto == null) return;

    final generacion = ++_generacion;
    await _cerrar();
    final UDP receiver;
    try {
      receiver = await UDP.bind(Endpoint.any(port: Port(puerto)));
    } catch (e) {
      debugPrint('UDP plato $plato: no se pudo abrir el puerto $puerto: $e');
      return;
    }
    // Otra llamada (OK de nuevo) empezo, o se detuvo, mientras se abria el socket.
    if (generacion != _generacion) {
      receiver.close();
      return;
    }
    _receiver = receiver;

    _subscription = receiver.asStream().listen((datagram) {
      if (datagram == null) return;

      final lectura = _parser.parse(
        rawData: datagram.data,
        sourceId: datagram.address.host,
      );
      if (lectura != null) onLectura(lectura);
    });
  }

  @override
  Future<void> detener() {
    _generacion++;
    return _cerrar();
  }

  Future<void> _cerrar() async {
    await _subscription?.cancel();
    _subscription = null;
    _receiver?.close();
    _receiver = null;
  }
}
