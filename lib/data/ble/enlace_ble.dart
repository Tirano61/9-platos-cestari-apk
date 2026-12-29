/// Acceso al Bluetooth de la tablet. Separado de ServicioBle para poder
/// probar sin equipos la logica de conexion compartida.
abstract class EnlaceBle {
  /// Conecta al equipo con esa [direccion] (MAC) y activa la recepcion.
  /// Lanza si no se pudo (sin permisos, Bluetooth apagado, equipo ausente).
  ///
  /// ServicioBle lo llama de a uno por vez.
  Future<ConexionBle> conectar(String direccion);

  /// Equipos cercanos con nombre, a medida que aparecen, para vincularlos.
  /// Termina solo a los segundos, o al dejar de escuchar.
  ///
  /// Pide los permisos y encender el Bluetooth: usarlo solo por una accion del
  /// usuario. Si no se puede buscar emite un [ErrorBle].
  Stream<List<EquipoBleVisto>> buscar();
}

/// Equipo encontrado al buscar.
class EquipoBleVisto {
  const EquipoBleVisto({required this.direccion, required this.nombre});

  final String direccion;
  final String nombre;
}

enum ErrorBle implements Exception {
  sinPermisos,

  /// Android ya no muestra el pedido: hay que habilitarlos en los ajustes.
  permisosBloqueados,
  apagado,

  /// Android limita los escaneos seguidos.
  demasiadasBusquedas,
}

/// Conexion abierta con un equipo.
abstract class ConexionBle {
  /// Notificaciones del equipo, tal como llegan.
  Stream<List<int>> get tramas;

  bool get conectada;

  /// Escribe [comando] (AT, con su terminador). Lanza si no se pudo.
  Future<void> enviar(String comando);

  /// Respuestas a los comandos: llegan por otra caracteristica que el peso. Se
  /// activa al pedirla por primera vez. Lanza si no se pudo.
  Future<Stream<List<int>>> respuestas();

  Future<void> cerrar();
}
