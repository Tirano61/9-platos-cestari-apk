/// Como llegan los pesos a la app. Se elige una para todos los platos.
///
/// En la base se guarda el `name`: no renombrar los valores.
enum TipoConexion {
  /// WiFi: cada plato manda datagramas a su puerto.
  udp,

  /// Bluetooth LE: cada equipo trae una o dos celdas (ver config/platos.dart).
  ble;

  /// Valor guardado en la base; si falta o no se reconoce, WiFi.
  static TipoConexion fromDb(Object? valor) => values.firstWhere(
        (tipo) => tipo.name == valor,
        orElse: () => udp,
      );
}
