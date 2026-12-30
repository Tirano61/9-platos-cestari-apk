
import 'package:nueve_platos_cestari/BaseDeDatos/helpers/settings/first_data.dart';
import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';

class DBconfig{

  static const String tableNameConfig = 'tconfig';

  static const String fconId      = 'id';

  /// Columna con el puerto del plato [plato]: 'plato1'..'plato9'.
  static String fconPlato(int plato) => 'plato$plato';

  /// Columna con el TipoConexion ('udp' o 'ble').
  static const String fconTipoConexion = 'tipo_conexion';

  static final String _defTipoConexion =
      "$fconTipoConexion text NOT NULL DEFAULT '${TipoConexion.udp.name}'";

  /// Columna con la cantidad de celdas elegida (3..9).
  static const String fconCantidadCeldas = 'cantidad_celdas';

  static const String _defCantidadCeldas =
      "$fconCantidadCeldas INTEGER NOT NULL DEFAULT $cantidadPlatos";

  static final String createTableConfig = "CREATE TABLE $tableNameConfig ("
      "$fconId INTEGER PRIMARY KEY AUTOINCREMENT, "
      "${[for (var n = 1; n <= cantidadPlatos; n++) '${fconPlato(n)} text'].join(', ')}, "
      "$_defTipoConexion, "
      "$_defCantidadCeldas);";

  /// SQL que agrega tipo_conexion a una tconfig anterior a la v5: queda en WiFi.
  static final String agregarTipoConexion =
      "ALTER TABLE $tableNameConfig ADD COLUMN $_defTipoConexion;";

  /// SQL que agrega cantidad_celdas a una tconfig anterior a la v6: quedan las 9.
  static const String agregarCantidadCeldas =
      "ALTER TABLE $tableNameConfig ADD COLUMN $_defCantidadCeldas;";

  /// SQL que agrega a tconfig las columnas de plato que no estan en
  /// [columnasExistentes], con el puerto por defecto. Una base creada con la
  /// tabla de 4 platos (plato1..plato4) no tiene plato5..plato9.
  static List<String> completarColumnas(Iterable<String> columnasExistentes) => [
        for (var n = 1; n <= cantidadPlatos; n++)
          if (!columnasExistentes.contains(fconPlato(n))) ...[
            "ALTER TABLE $tableNameConfig ADD COLUMN ${fconPlato(n)} text;",
            "UPDATE $tableNameConfig SET ${fconPlato(n)} = '${puertoPorDefecto(n)}';",
          ],
      ];

}
