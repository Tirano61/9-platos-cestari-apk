import 'dart:async';

import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/domain/ports/fuente_peso.dart';

/// Usa la fuente del tipo de conexion configurado y detiene la otra.
class FuenteConfigurada implements FuentePeso {
  /// [tipo] se consulta en cada [iniciar].
  FuenteConfigurada({
    required TipoConexion Function() tipo,
    required FuentePeso udp,
    required FuentePeso ble,
  })  : _tipo = tipo,
        _fuentes = {TipoConexion.udp: udp, TipoConexion.ble: ble};

  final TipoConexion Function() _tipo;
  final Map<TipoConexion, FuentePeso> _fuentes;
  FuentePeso? _activa;

  @override
  bool get necesitaReconexion => _activa?.necesitaReconexion ?? true;

  @override
  Future<void> iniciar(void Function(ScaleReading lectura) onLectura) {
    final elegida = _fuentes[_tipo()]!;
    for (final fuente in _fuentes.values) {
      // Sin esperar: desconectar el BLE puede tardar segundos. Deja de
      // entregar lecturas en el momento.
      if (fuente != elegida) unawaited(fuente.detener());
    }
    _activa = elegida;
    return elegida.iniciar(onLectura);
  }

  @override
  Future<void> detener() async {
    await Future.wait([for (final fuente in _fuentes.values) fuente.detener()]);
  }
}
