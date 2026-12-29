import 'package:flutter_test/flutter_test.dart';
import 'package:nueve_platos_cestari/config/platos.dart';

void main() {
  test('Equipo y canal BLE de cada plato', () {
    expect(
      [for (var n = 1; n <= 9; n++) (equipoBle(n), canalBle(n))],
      [(1, 1), (2, 1), (2, 2), (3, 1), (3, 2), (4, 1), (4, 2), (5, 1), (5, 2)],
    );
    expect(cantidadEquiposBle, 5);
  });
}
