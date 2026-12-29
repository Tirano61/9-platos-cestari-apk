/// Equipos BLE vinculados: una fila por equipo, asi la cantidad de equipos
/// puede cambiar sin tocar el esquema.
class DBEquiposBle {
  static const String tableName = 'tequipos_ble';

  static const String createTable =
      "CREATE TABLE $tableName ("
      "equipo INTEGER PRIMARY KEY, "
      "direccion TEXT NOT NULL UNIQUE, "
      "nombre TEXT NOT NULL);";
}
