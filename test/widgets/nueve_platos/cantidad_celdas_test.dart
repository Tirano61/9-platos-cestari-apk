import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/Controllers/ensayo_controller.dart';
import 'package:nueve_platos_cestari/Controllers/peso_controller.dart';
import 'package:nueve_platos_cestari/Pages/inicio_ensayo/inicio_ensayo_page.dart';
import 'package:nueve_platos_cestari/Pages/nueve_platos/nueve_platos_page.dart';
import 'package:nueve_platos_cestari/config/SizeScreen.dart';
import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<PesoController> platos;

  void preparar(WidgetTester tester, int cantidad) {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SizeScreen.sc().setSreenWidth(1000);
    SizeScreen.sc().setMinWidth(true);
    Get.put(ConfigController()).cantidadCeldas.value = cantidad;
    Get.put(EnsayoController(pantallaEncendida: (_) {}));
    platos = [
      for (var n = 1; n <= 9; n++) Get.put(PesoController(plato: n), tag: 'plato$n'),
    ];
  }

  void cerrar() {
    for (final plato in platos) {
      plato.onClose();
    }
    Get.reset();
  }

  void esperarCeldas(int cantidad) {
    final usados = platosDeCantidad(cantidad);
    for (var n = 1; n <= 9; n++) {
      expect(find.text(nombrePlato(n)), usados.contains(n) ? findsOneWidget : findsNothing,
          reason: '${nombrePlato(n)} con $cantidad celdas');
    }
  }

  for (var cantidad = minimoCeldas; cantidad <= cantidadPlatos; cantidad++) {
    testWidgets('Pesaje con $cantidad celdas: solo las que se usan, y el total', (tester) async {
      preparar(tester, cantidad);
      // Las ocultas con peso: no tienen que sumar.
      for (final plato in platos) {
        plato.pesoModel.setPeso = '100.00';
      }
      Get.find<EnsayoController>().iniciarEnsayo(
        celdas: platosDeCantidad(cantidad),
        tolva: 'TC-1',
        capacidades: List.filled(9, ''),
        umbral: '90',
      );
      await tester.pumpWidget(MaterialApp(home: NuevePlatosPage()));

      esperarCeldas(cantidad);
      expect(find.textContaining('JUEGO'), findsNWidgets(cantidad ~/ 2));
      expect(find.textContaining('${cantidad}00.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
      cerrar();
    });
  }

  testWidgets('Inicio con 4 celdas: 4 campos, y conserva la capacidad de las ocultas',
      (tester) async {
    // La del enganche es invalida: como no se usa, no frena el ensayo.
    SharedPreferences.setMockInitialValues({
      'capacidad_plato1': 'x',
      for (var n = 2; n <= 9; n++) 'capacidad_plato$n': '${n}000',
    });
    preparar(tester, 4);
    await tester.pumpWidget(MaterialApp(
      home: const InicioEnsayoPage(),
      routes: {'platos': (_) => const Text('pesaje')},
    ));
    await tester.pumpAndSettle();
    esperarCeldas(4);

    await tester.enterText(find.byType(TextField).first, 'TC-1');
    await tester.enterText(find.widgetWithText(TextField, '2000'), '2500');
    await tester.tap(find.text('Comenzar ensayo'));
    await tester.pumpAndSettle();

    expect(find.text('pesaje'), findsOneWidget);
    expect(Get.find<EnsayoController>().celdas, [2, 3, 4, 5]);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('capacidad_plato2'), '2500');
    expect(prefs.getString('capacidad_plato1'), 'x');
    expect(prefs.getString('capacidad_plato9'), '9000');
    cerrar();
  });
}
