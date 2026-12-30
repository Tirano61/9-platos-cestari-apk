import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/Controllers/peso_controller.dart';
import 'package:nueve_platos_cestari/Pages/Home/homePage.dart';
import 'package:nueve_platos_cestari/config/SizeScreen.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/models/equipo_ble_model.dart';

void main() {
  testWidgets('La tarjeta muestra el puerto por WiFi y el equipo por Bluetooth', (tester) async {
    // La fuente de los tests es mas ancha que la real: en un telefono no entra 'Desconectado'.
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SizeScreen.sc().setSreenWidth(800);
    SizeScreen.sc().setMinWidth(false);
    final config = Get.put(ConfigController());
    final platos = [
      for (var n = 1; n <= 9; n++) Get.put(PesoController(plato: n), tag: 'plato$n'),
    ];

    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    expect(find.text('Puerto: 8001'), findsOneWidget);

    config.equiposBle.add(
        const EquipoBleModel(equipo: 2, direccion: 'AA:02', nombre: 'Equipo con un nombre bastante largo'));
    config.tipoConexion.value = TipoConexion.ble;
    await tester.pump();
    expect(find.textContaining('Puerto:'), findsNothing);
    // El mismo equipo en las dos celdas del juego 1.
    expect(find.text('Equipo con un nombre bastante largo'), findsNWidgets(2));
    expect(find.text('Sin vincular'), findsNWidgets(7));

    // Con 4 celdas: J1 y J2, sin enganche.
    config.cantidadCeldas.value = 4;
    await tester.pump();
    expect(find.text('ENGANCHE'), findsNothing);
    expect(find.text('J2 DER'), findsOneWidget);
    expect(find.text('J3 IZQ'), findsNothing);
    expect(tester.takeException(), isNull);

    for (final plato in platos) {
      plato.onClose();
    }
    Get.reset();
  });
}
