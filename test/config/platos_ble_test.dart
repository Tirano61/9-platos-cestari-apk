import 'package:flutter_test/flutter_test.dart';
import 'package:nueve_platos_cestari/config/platos.dart';

void main() {
  test('Equipo y canal BLE de cada plato', () {
    expect(
      [for (var n = 1; n <= 9; n++) (equipoBle(n), canalBle(n))],
      [(1, 1), (2, 1), (2, 2), (3, 1), (3, 2), (4, 1), (4, 2), (5, 1), (5, 2)],
    );
    expect(equiposDe(platosDeCantidad(9)), {1, 2, 3, 4, 5});
    expect(equiposDe(platosDeCantidad(4)), {2, 3});
  });

  test('Platos y nombre de cada equipo BLE', () {
    expect([for (var e = 1; e <= 5; e++) platosDelEquipo(e)],
        [[1], [2, 3], [4, 5], [6, 7], [8, 9]]);
    expect([nombreEquipoBle(1), nombreEquipoBle(2), nombreEquipoBle(5)],
        ['Enganche', 'Juego 1', 'Juego 4']);
  });
}
