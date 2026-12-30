import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/Controllers/peso_controller.dart';
import 'package:nueve_platos_cestari/data/ble/servicio_ble.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/helpers/comandos_plato.dart';
import 'package:nueve_platos_cestari/models/calibracion/calibracion_ble_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../moks/enlace_ble_falso.dart';

void main() {
  late PesoController plato2;

  setUp(() {
    Get.put(ConfigController());
    plato2 = Get.put(PesoController(plato: 2), tag: 'plato2');
  });
  tearDown(() {
    // force corre onClose, que cancela el timer de desconexion.
    Get.delete<PesoController>(tag: 'plato2', force: true);
    Get.reset();
  });

  test('ipPlato devuelve la IP de origen de los datagramas', () {
    plato2.pesoModel.setAdreess = '192.168.4.12';
    expect(ComandosPlato.ipPlato(2), '192.168.4.12');
  });

  test('ipPlato es null si el plato todavia no mando datos', () {
    expect(plato2.pesoModel.adreess, '0');
    expect(ComandosPlato.ipPlato(2), isNull);

    plato2.pesoModel.setAdreess = '';
    expect(ComandosPlato.ipPlato(2), isNull);
  });

  test('ipPlato es null si el plato no esta registrado', () {
    expect(ComandosPlato.ipPlato(3), isNull);
  });

  test('ipPlato es null por BLE, y no toma una MAC como IP', () {
    plato2.pesoModel.setAdreess = 'AA:BB:CC:DD:EE:FF';
    expect(ComandosPlato.ipPlato(2), isNull);

    plato2.pesoModel.setAdreess = '192.168.4.12';
    Get.find<ConfigController>().tipoConexion.value = TipoConexion.ble;
    expect(ComandosPlato.ipPlato(2), isNull);
  });

  test('Por BLE el cero general va a cada celda con datos y devuelve las demas', () async {
    final original = ComandosPlato.ble;
    addTearDown(() => ComandosPlato.ble = original);
    final enlace = EnlaceFalso();
    ComandosPlato.ble = ServicioBle(enlace);
    Get.find<ConfigController>().tipoConexion.value = TipoConexion.ble;
    for (final (equipo, canal) in [(1, 1), (2, 1), (2, 2)]) {
      await ComandosPlato.ble
          .escuchar(equipo: equipo, canal: canal, direccion: 'E$equipo', onLectura: (_) {});
    }
    enlace.conexiones[0].mandar('{"peso":1}');
    enlace.conexiones[1].mandar('{"peso":2,"peso2":3}');

    expect(await ComandosPlato.enviarCeroGeneral([1, 2, 3, 4, 5, 6, 7, 8, 9]), [4, 5, 6, 7, 8, 9]);
    expect(enlace.conexiones[0].comandos, ['AT+CERO\r\n']);
    expect(enlace.conexiones[1].comandos, ['AT+CERO\r\n', 'AT+CERO2\r\n']);

    // Sin la lanza, al enganche no se le manda.
    expect(await ComandosPlato.enviarCeroGeneral([2, 3, 4, 5]), [4, 5]);
    expect(enlace.conexiones[0].comandos, ['AT+CERO\r\n']);
  });

  group('enviarCalibracionBle', () {
    const vieja = '4000,6000,2000,0.01,6,200.00,10,2,1000';
    const nueva = '4000,6000,2100,0.01,6,200.00,10,2,1000';

    /// Manda [nueva] al plato 3 con un equipo que a cada pedido responde con
    /// [respuestas] en orden (null: no responde).
    Future<(EnvioCalibracionBle?, List<String>)> enviar(
      WidgetTester tester,
      List<String?> respuestas, {
      bool falla = false,
    }) async {
      final original = ComandosPlato.ble;
      addTearDown(() => ComandosPlato.ble = original);
      final enlace = EnlaceFalso();
      var ahora = DateTime(2026);
      ComandosPlato.ble = ServicioBle(enlace, ahora: () => ahora);
      ComandosPlato.ble
          .escuchar(equipo: 2, canal: 2, direccion: 'E2', onLectura: (_) {})
          .ignore();
      await tester.pump(const Duration(milliseconds: 1));
      final conexion = enlace.conexiones.single
        ..mandar('{"peso":1,"peso2":2}')
        ..fallaEnvio = falla;

      EnvioCalibracionBle? resultado;
      ComandosPlato.enviarCalibracionBle(3, CalibracionBleModel.parsear(nueva)!)
          .then((r) => resultado = r)
          .ignore();
      var atendidos = 0;
      for (var i = 0; i < 40 && resultado == null; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        ahora = ahora.add(const Duration(milliseconds: 500));
        conexion.mandar('{"peso":1,"peso2":2}');
        final pedidos = conexion.comandos.where((c) => c == 'AT+CELDACFG2?\r\n').length;
        if (pedidos > atendidos) {
          final respuesta = respuestas[atendidos++];
          if (respuesta != null) conexion.responder('AT+CELDACFG2=$respuesta\r\n');
        }
      }
      return (resultado, conexion.comandos);
    }

    testWidgets('guardada, aunque al principio responda la anterior', (tester) async {
      final (resultado, comandos) = await enviar(tester, [vieja, nueva]);
      expect(resultado, EnvioCalibracionBle.guardada);
      expect(comandos, ['AT+CELDACFG2=$nueva\r\n', 'AT+CELDACFG2?\r\n', 'AT+CELDACFG2?\r\n']);
    });

    testWidgets('distinta si nunca toma los valores', (tester) async {
      final (resultado, _) = await enviar(tester, [vieja, null, vieja]);
      expect(resultado, EnvioCalibracionBle.distinta);
    });

    testWidgets('sinComprobar si no se puede releer', (tester) async {
      final (resultado, comandos) = await enviar(tester, [null, null, null]);
      expect(resultado, EnvioCalibracionBle.sinComprobar);
      // Se manda una sola vez.
      expect(comandos.where((c) => c.contains('=')), hasLength(1));
    });

    testWidgets('noEnviada si falla la escritura, y no relee', (tester) async {
      final (resultado, comandos) = await enviar(tester, [], falla: true);
      expect(resultado, EnvioCalibracionBle.noEnviada);
      expect(comandos, isEmpty);
    });
  });
}
