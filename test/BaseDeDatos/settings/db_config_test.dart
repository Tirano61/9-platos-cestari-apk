import 'package:nueve_platos_cestari/BaseDeDatos/tables/db_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Tabla de 4 platos: agrega plato5..plato9 con el puerto por defecto', () {
    final sql = DBconfig.completarColumnas(['id', 'plato1', 'plato2', 'plato3', 'plato4']);

    expect(sql, [
      for (var n = 5; n <= 9; n++) ...[
        'ALTER TABLE tconfig ADD COLUMN plato$n text;',
        "UPDATE tconfig SET plato$n = '${8000 + n}';",
      ],
    ]);
  });

  test('Tabla completa: no hay nada que agregar', () {
    expect(DBconfig.completarColumnas(['id', for (var n = 1; n <= 9; n++) 'plato$n']), isEmpty);
  });

  test('v5: tipo_conexion se agrega en udp, igual que en una base nueva', () {
    const columna = "tipo_conexion text NOT NULL DEFAULT 'udp'";
    expect(DBconfig.agregarTipoConexion, 'ALTER TABLE tconfig ADD COLUMN $columna;');
    expect(DBconfig.createTableConfig, contains('plato9 text, $columna, '));
  });

  test('v6: cantidad_celdas se agrega en 9, igual que en una base nueva', () {
    const columna = 'cantidad_celdas INTEGER NOT NULL DEFAULT 9';
    expect(DBconfig.agregarCantidadCeldas, 'ALTER TABLE tconfig ADD COLUMN $columna;');
    expect(DBconfig.createTableConfig, endsWith(', $columna);'));
  });
}
