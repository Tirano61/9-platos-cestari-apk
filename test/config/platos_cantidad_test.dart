import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nueve_platos_cestari/config/platos.dart';

void main() {
  test('Platos de cada cantidad: las impares llevan la lanza, el resto va de a pares', () {
    expect({for (var c = minimoCeldas; c <= cantidadPlatos; c++) c: platosDeCantidad(c)}, {
      3: [1, 2, 3],
      4: [2, 3, 4, 5],
      5: [1, 2, 3, 4, 5],
      6: [2, 3, 4, 5, 6, 7],
      7: [1, 2, 3, 4, 5, 6, 7],
      8: [2, 3, 4, 5, 6, 7, 8, 9],
      9: [1, 2, 3, 4, 5, 6, 7, 8, 9],
    });
  });

  test('Dibujo de cada cantidad: con lugar para todos sus campos', () {
    for (var c = minimoCeldas; c <= cantidadPlatos; c++) {
      final platos = platosDeCantidad(c);
      final dibujo = DibujoTolva.para(platos);
      expect(dibujo.imagen,
          c < 4 ? 'assets/tolva_1_juego.png' : c < 6 ? 'assets/tolva_2_juegos.png' : c < 8 ? 'assets/tolva_3_juegos.png' : 'assets/tolva.png');
      // La imagen existe y mide lo que dice (ancho y alto de la cabecera PNG).
      final png = ByteData.sublistView(File(dibujo.imagen).readAsBytesSync());
      expect((png.getUint32(16), png.getUint32(20)), (1000, dibujo.alto));
      for (final izq in platosIzq(platos)) {
        expect(dibujo.posicion(izq).y, dibujo.posicion(izq + 1).y);
        expect(dibujo.posicion(izq).y, inExclusiveRange(0.4, 0.9));
      }
    }
    // El de 4 juegos, como siempre.
    final nueve = DibujoTolva.para(platosDeCantidad(9));
    expect(nueve.posicion(1).y, closeTo(0.12, 0.001));
    expect(nueve.posicion(2).y, closeTo(0.43, 0.001));
    expect(nueve.posicion(9).y, closeTo(0.84, 0.001));
  });
}
