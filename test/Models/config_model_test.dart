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
      cantidadCeldas: 5,
      equiposBle: [_equipo],
    ).toJson();

    expect(json.keys, ['id', for (var n = 1; n <= 9; n++) 'plato$n', 'tipo_conexion', 'cantidad_celdas']);
    final config = ConfigModel.fromJson(json, equiposBle: [_equipo]);
    expect(config.puertos, puertos);
    expect(config.cantidadCeldas, 5);
    expect(config.tipoConexion, TipoConexion.ble);
    expect(config.equiposBle, [_equipo]);
  });

  test('Tipo de conexion ausente o desconocido: WiFi', () {
    expect(ConfigModel.fromJson({}).tipoConexion, TipoConexion.udp);
    expect(ConfigModel.fromJson({'tipo_conexion': 'usb'}).tipoConexion, TipoConexion.udp);
  });

  test('Cantidad de celdas ausente o fuera de rango: las 9', () {
    for (final valor in [null, 0, 2, 10, '5']) {
      expect(ConfigModel.fromJson({'cantidad_celdas': valor}).cantidadCeldas, 9);
    }
    expect(ConfigModel.fromJson({'cantidad_celdas': 3}).cantidadCeldas, 3);
  });

  test('EquipoBleModel toDb / fromDb', () {
    final fila = _equipo.toDb();
    expect(fila, {'equipo': 2, 'direccion': 'AA:BB:CC:DD:EE:FF', 'nombre': 'HOOK'});
    expect(EquipoBleModel.fromDb(fila).toDb(), fila);
  });

  test('ConfigController.setConfig copia puertos, tipo, cantidad y equipos', () {
    final controller = ConfigController();
    controller.setConfig(ConfigModel(
      puertos: [for (var n = 1; n <= 9; n++) '${9000 + n}'],
      tipoConexion: TipoConexion.ble,
      cantidadCeldas: 4,
      equiposBle: [_equipo],
    ));

    // Con 4 celdas se conserva el puerto de las que no se usan.
    expect(controller.puerto(9).value, '9009');
    expect(controller.platosActivos, [2, 3, 4, 5]);
    expect(controller.tipoConexion.value, TipoConexion.ble);
    expect(controller.equiposBle, [_equipo]);
  });
}
