import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/Pages/Home/widgets/dialog_config.dart';
import 'package:nueve_platos_cestari/config/SizeScreen.dart';
import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:nueve_platos_cestari/data/ble/enlace_ble.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/models/equipo_ble_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Abre el [DialogConfig] desde un boton, en una pantalla de [alto] px de un
/// telefono angosto. La ruta 'calibracion' muestra el plato que recibe.
Future<void> _abrir(
  WidgetTester tester, {
  double alto = 740,
  Stream<List<EquipoBleVisto>> Function()? buscarEquipos,
}) async {
  tester.view.physicalSize = Size(360, alto);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SizeScreen.sc().setSreenWidth(360);
  SizeScreen.sc().setMinWidth(false);

  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => DialogConfig(buscarEquipos: buscarEquipos),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
    routes: {
      'calibracion': (context) => Scaffold(
        appBar: AppBar(),
        body: Text(
          'calibracion ${ModalRoute.of(context)!.settings.arguments}',
        ),
      ),
    },
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

Finder _boton(int n) => find.byKey(ValueKey('calibrar_$n'));

void main() {
  setUp(() => Get.put(ConfigController()));
  tearDown(Get.reset);

  testWidgets('hay un boton de calibrar por plato, con su tooltip',
      (tester) async {
    // Pantalla alta: entran los 9 campos sin scroll.
    await _abrir(tester, alto: 2000);

    expect(find.byIcon(Icons.tune), findsNWidgets(cantidadPlatos));
    for (var n = 1; n <= cantidadPlatos; n++) {
      final boton = tester.widget<IconButton>(_boton(n));
      expect(boton.tooltip, 'Calibrar ${nombrePlato(n)}');
    }
    expect(tester.takeException(), isNull);
  });

  for (final n in [1, 5, cantidadPlatos]) {
    testWidgets('el boton del plato $n abre calibracion con su numero',
        (tester) async {
      await _abrir(tester);

      await tester.scrollUntilVisible(_boton(n), 100,
          scrollable: find
              .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
              .first);
      await tester.ensureVisible(_boton(n));
      await tester.pumpAndSettle();
      await tester.tap(_boton(n));
      await tester.pumpAndSettle();

      expect(find.text('calibracion $n'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('al volver de calibracion el dialogo sigue con los puertos editados',
      (tester) async {
    await _abrir(tester);

    final campo = find
        .widgetWithText(TextField, 'Puerto ${nombrePlato(1)}')
        .first;
    await tester.enterText(campo, '9001');
    await tester.tap(_boton(1));
    await tester.pumpAndSettle();
    expect(find.text('calibracion 1'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(DialogConfig), findsOneWidget);
    expect(tester.widget<TextField>(campo).controller!.text, '9001');
    // No se guardo nada: el puerto del controller sigue igual.
    expect(Get.find<ConfigController>().puerto(1).value, '8001');
  });

  Finder cantidad(int c) =>
      find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('$c'));

  testWidgets('la cantidad elegida cambia los puertos y conserva lo editado', (tester) async {
    await _abrir(tester, alto: 2000);
    await tester.enterText(find.widgetWithText(TextField, 'Puerto J4 DER'), '9009');

    await tester.tap(cantidad(4));
    await tester.pumpAndSettle();
    expect(find.text('Cantidad de celdas: 2 juegos'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(4));
    expect(find.text('Puerto ENGANCHE'), findsNothing);
    expect(find.text('Puerto J3 IZQ'), findsNothing);

    await tester.tap(cantidad(3));
    await tester.pumpAndSettle();
    expect(find.text('Cantidad de celdas: enganche y 1 juego'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));

    await tester.tap(cantidad(9));
    await tester.pumpAndSettle();
    expect(find.text('Cantidad de celdas: enganche y 4 juegos'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(9));
    expect(find.text('9009'), findsOneWidget);
    // Sin OK no cambia la configuracion.
    expect(Get.find<ConfigController>().cantidadCeldas.value, 9);
    expect(tester.takeException(), isNull);
  });

  testWidgets('un plato agregado sin guardar no se puede calibrar', (tester) async {
    Get.find<ConfigController>().cantidadCeldas.value = 4;
    await _abrir(tester, alto: 2000);
    await tester.tap(cantidad(5));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(_boton(1)).onPressed, isNull);
    expect(tester.widget<IconButton>(_boton(2)).onPressed, isNotNull);
  });

  group('Bluetooth', () {
    const vistos = [
      EquipoBleVisto(direccion: 'AA:01', nombre: 'Equipo A'),
      EquipoBleVisto(direccion: 'AA:02', nombre: 'Equipo B'),
    ];
    Finder buscar(int equipo) => find.byKey(ValueKey('buscar_$equipo'));

    testWidgets('muestra una fila por equipo, sin puertos ni calibrar', (tester) async {
      await _abrir(tester, alto: 1200);
      expect(buscar(1), findsNothing);

      await tester.tap(find.text('Bluetooth'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.tune), findsNothing);
      expect(find.text('Enganche'), findsOneWidget);
      expect(find.text('Juego 1: J1 IZQ y J1 DER'), findsOneWidget);
      expect(find.text('Juego 4: J4 IZQ y J4 DER'), findsOneWidget);
      expect(find.text('Sin vincular'), findsNWidgets(5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('vincula, no deja repetir el equipo y desvincula', (tester) async {
      final config = Get.find<ConfigController>()
        ..tipoConexion.value = TipoConexion.ble
        ..equiposBle.add(
            const EquipoBleModel(equipo: 1, direccion: 'AA:01', nombre: 'Equipo A'));
      await _abrir(tester, alto: 1200, buscarEquipos: () => Stream.value(vistos));
      expect(find.text('Equipo A\nAA:01'), findsOneWidget);

      await tester.tap(buscar(2));
      await tester.pumpAndSettle();
      // El del enganche no se puede elegir: el dialogo sigue abierto.
      expect(find.text('AA:01\nYa vinculado: Enganche'), findsOneWidget);
      await tester.tap(find.text('Equipo A'));
      await tester.pumpAndSettle();
      expect(find.text('Elegir equipo Bluetooth'), findsOneWidget);

      await tester.tap(find.text('Equipo B'));
      await tester.pumpAndSettle();
      expect(find.text('Equipo B\nAA:02'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('desvincular_1')));
      await tester.pumpAndSettle();
      expect(find.text('Equipo A\nAA:01'), findsNothing);

      // Sin OK no cambia la configuracion.
      expect(config.equiposBle.single.direccion, 'AA:01');
      expect(tester.takeException(), isNull);
    });

    testWidgets('un equipo de un lugar oculto se puede elegir, y se mueve', (tester) async {
      Get.find<ConfigController>()
        ..cantidadCeldas.value = 4
        ..tipoConexion.value = TipoConexion.ble
        ..equiposBle.add(
            const EquipoBleModel(equipo: 1, direccion: 'AA:01', nombre: 'Equipo A'));
      await _abrir(tester, alto: 1200, buscarEquipos: () => Stream.value(vistos));
      expect(find.text('Enganche'), findsNothing);
      expect(find.text('Sin vincular'), findsNWidgets(2));

      await tester.tap(buscar(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Equipo A'));
      await tester.pumpAndSettle();
      expect(find.text('Equipo A\nAA:01'), findsOneWidget);

      // Al volver a 9, el enganche quedo libre.
      await tester.tap(cantidad(9));
      await tester.pumpAndSettle();
      expect(find.text('Equipo A\nAA:01'), findsOneWidget);
      expect(find.byKey(const ValueKey('desvincular_1')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('calibra cada celda del equipo guardado; sin guardar, no', (tester) async {
      Get.find<ConfigController>()
        ..tipoConexion.value = TipoConexion.ble
        ..equiposBle.add(
            const EquipoBleModel(equipo: 2, direccion: 'AA:01', nombre: 'Equipo A'));
      await _abrir(tester, alto: 1200, buscarEquipos: () => Stream.value(vistos));
      expect(find.byIcon(Icons.tune), findsNWidgets(2)); // platos 2 y 3

      await tester.tap(_boton(3));
      await tester.pumpAndSettle();
      expect(find.text('calibracion 3'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Otro equipo sin guardar: la app sigue conectada al anterior.
      await tester.tap(buscar(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Equipo B'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.tune), findsNothing);
      expect(find.text('Guardá con OK para poder calibrar'), findsOneWidget);

      // WiFi sin guardar: tampoco.
      await tester.tap(find.text('WiFi'));
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(_boton(1)).onPressed, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin permisos avisa y permite buscar de nuevo', (tester) async {
      var busquedas = 0;
      Get.find<ConfigController>().tipoConexion.value = TipoConexion.ble;
      await _abrir(tester, buscarEquipos: () {
        busquedas++;
        return busquedas == 1
            ? Stream.fromFuture(Future.error(ErrorBle.sinPermisos))
            : Stream.value(vistos);
      });
      await tester.tap(buscar(1));
      await tester.pumpAndSettle();
      expect(find.textContaining('Faltan los permisos'), findsOneWidget);

      await tester.tap(find.text('Buscar de nuevo'));
      await tester.pumpAndSettle();
      expect(find.text('Equipo A'), findsOneWidget);
      expect(busquedas, 2);
    });
  });
}
