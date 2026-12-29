import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/Controllers/peso_controller.dart';
import 'package:nueve_platos_cestari/data/ble/servicio_ble.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/helpers/comandos_plato.dart';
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

    expect(await ComandosPlato.enviarCeroGeneral(), [4, 5, 6, 7, 8, 9]);
    expect(enlace.conexiones[0].comandos, ['AT+CERO\r\n']);
    expect(enlace.conexiones[1].comandos, ['AT+CERO\r\n', 'AT+CERO2\r\n']);
  });
}
