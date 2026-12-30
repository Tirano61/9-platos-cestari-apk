import 'package:flutter_test/flutter_test.dart';
import 'package:nueve_platos_cestari/config/platos.dart';

void main() {
  test('Platos de cada cantidad: las impares llevan la lanza, el resto va de a pares', () {
    expect({for (var c = minimoCeldas; c <= cantidadPlatos; c++) c: platosDeCantidad(c)}, {
      4: [2, 3, 4, 5],
      5: [1, 2, 3, 4, 5],
      6: [2, 3, 4, 5, 6, 7],
      7: [1, 2, 3, 4, 5, 6, 7],
      8: [2, 3, 4, 5, 6, 7, 8, 9],
      9: [1, 2, 3, 4, 5, 6, 7, 8, 9],
    });
  });
}
