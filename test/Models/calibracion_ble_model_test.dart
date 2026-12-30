import 'package:flutter_test/flutter_test.dart';
import 'package:nueve_platos_cestari/models/calibracion/calibracion_ble_model.dart';
import 'package:nueve_platos_cestari/models/calibracion/calibracion_model.dart';

void main() {
  test('Los 9 campos en el orden del protocolo (respuesta real)', () {
    final cal = CalibracionBleModel.parsear('40000,10000,2040,10.00,15,100.50,10,3,1000')!;
    expect(cal.firmware, FirmwareCalibracion.ble);
    expect(cal.capacidadMaxima, 40000);
    expect(cal.totalCelda, 10000);
    expect(cal.sensibilidad, 2040);
    expect(cal.division, 10.0);
    expect(cal.ventanaMovil, 15);
    expect(cal.kgFiltro, 100.5);
    expect(cal.conversiones, 10);
    expect(cal.recortes, 3);
    expect(cal.tiempoEstable, 1000);
    expect(cal.correccion, isNull);
    expect(cal.kgResetHold, isNull);
    expect(cal.completa, false); // no se puede mandar por WiFi
  });

  test('formatear arma la misma trama que se leyo', () {
    for (final valores in [
      '4000,6000,2000,0.01,6,200.00,10,2,1000',
      '40000,10000,2040,10.00,15,100.00,10,3,1000',
    ]) {
      expect(CalibracionBleModel.formatear(CalibracionBleModel.parsear(valores)!), valores);
    }
  });

  test('formatear sin algun campo lanza', () {
    const incompleta = CalibracionModel(firmware: FirmwareCalibracion.ble, totalCelda: 6000);
    expect(() => CalibracionBleModel.formatear(incompleta), throwsStateError);
  });

  for (final (caso, valores) in [
    ('vacia', ''),
    ('un campo de menos', '4000,6000,2000,0.01,6,200.00,10,2'),
    ('un campo de mas', '4000,6000,2000,0.01,6,200.00,10,2,1000,1'),
    ('un campo vacio', '4000,6000,,0.01,6,200.00,10,2,1000'),
    ('capacidad con decimales', '4000.5,6000,2000,0.01,6,200.00,10,2,1000'),
    ('texto', '4000,6000,2000,x,6,200.00,10,2,1000'),
    ('no finito', 'NaN,6000,2000,0.01,6,200.00,10,2,1000'),
    ('entero con decimales', '4000,6000,2000.5,0.01,6,200.00,10,2,1000'),
  ]) {
    test('Respuesta invalida: $caso', () => expect(CalibracionBleModel.parsear(valores), isNull));
  }
}
