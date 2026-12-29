import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';

/// De donde llegan las lecturas de un plato (WiFi UDP o BLE).
///
/// Solo recibe: el timer de desconexion, el estado para la UI y el registro
/// de max / min son de PesoController, iguales para cualquier fuente.
abstract class FuentePeso {
  /// Empieza a recibir y llama [onLectura] con cada lectura valida. Si ya
  /// estaba recibiendo, vuelve a empezar con la configuracion actual.
  ///
  /// No lanza si no se pudo conectar: queda [necesitaReconexion] en true.
  Future<void> iniciar(void Function(ScaleReading lectura) onLectura);

  /// true si hay que volver a llamar [iniciar] para recibir datos. false si la
  /// fuente sigue lista y es el plato el que no manda (por ejemplo, apagado).
  bool get necesitaReconexion;

  /// Deja de recibir y libera la conexion.
  Future<void> detener();
}
