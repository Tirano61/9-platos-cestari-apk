/// Acceso al Bluetooth de la tablet. Separado de ServicioBle para poder
/// probar sin equipos la logica de conexion compartida.
abstract class EnlaceBle {
  /// Conecta al equipo con esa [direccion] (MAC) y activa la recepcion.
  /// Lanza si no se pudo (sin permisos, Bluetooth apagado, equipo ausente).
  ///
  /// ServicioBle lo llama de a uno por vez.
  Future<ConexionBle> conectar(String direccion);
}

/// Conexion abierta con un equipo.
abstract class ConexionBle {
  /// Notificaciones del equipo, tal como llegan.
  Stream<List<int>> get tramas;

  bool get conectada;

  Future<void> cerrar();
}
