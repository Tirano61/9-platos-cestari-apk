import 'package:flutter_test/flutter_test.dart';
import 'package:nueve_platos_cestari/BaseDeDatos/helpers/settings/first_data.dart';
import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/models/config_model.dart';
import 'package:nueve_platos_cestari/models/equipo_ble_model.dart';

const _equipo = EquipoBleModel(equipo: 2, direccion: 'AA:BB:CC:DD:EE:FF', nombre: 'HOOK');

void main() {
  test('Por defecto es WiFi y sin equipos', () {
    final config = ConfigModel(puertos: puertosPorDefecto);
    expect(config.tipoConexion, TipoConexion.udp);
    expect(config.equiposBle, isEmpty);
    expect(config.toJson()['tipo_conexion'], 'udp');
  });

  test('Ida y vuelta: conserva puertos y tipo; los equipos no van en tconfig', () {
    final puertos = [for (var n = 1; n <= 9; n++) '${9000 + n}'];
    final json = ConfigModel(
      puertos: puertos,
      tipoConexion: TipoConexion.ble,
      equiposBle: [_equipo],
    ).toJson();

    expect(json.keys, ['id', for (var n = 1; n <= 9; n++) 'plato$n', 'tipo_conexion']);
    final config = ConfigModel.fromJson(json, equiposBle: [_equipo]);
    expect(config.puertos, puertos);
    expect(config.tipoConexion, TipoConexion.ble);
    expect(config.equiposBle, [_equipo]);
  });

  test('Tipo de conexion ausente o desconocido: WiFi', () {
    expect(ConfigModel.fromJson({}).tipoConexion, TipoConexion.udp);
    expect(ConfigModel.fromJson({'tipo_conexion': 'usb'}).tipoConexion, TipoConexion.udp);
  });

  test('EquipoBleModel toDb / fromDb', () {
    final fila = _equipo.toDb();
    expect(fila, {'equipo': 2, 'direccion': 'AA:BB:CC:DD:EE:FF', 'nombre': 'HOOK'});
    expect(EquipoBleModel.fromDb(fila).toDb(), fila);
  });

  test('ConfigController.setConfig copia puertos, tipo y equipos', () {
    final controller = ConfigController();
    controller.setConfig(ConfigModel(
      puertos: [for (var n = 1; n <= 9; n++) '${9000 + n}'],
      tipoConexion: TipoConexion.ble,
      equiposBle: [_equipo],
    ));

    expect(controller.puerto(9).value, '9009');
    expect(controller.tipoConexion.value, TipoConexion.ble);
    expect(controller.equiposBle, [_equipo]);
  });
}
