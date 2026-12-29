import 'package:flutter_test/flutter_test.dart';
import 'package:nueve_platos_cestari/data/fuente_configurada.dart';
import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/domain/ports/fuente_peso.dart';

class _FuenteFalsa implements FuentePeso {
  bool activa = false;

  @override
  bool necesitaReconexion = false;

  @override
  Future<void> iniciar(void Function(ScaleReading lectura) onLectura) async => activa = true;

  @override
  Future<void> detener() async => activa = false;
}

void main() {
  test('Usa la fuente configurada y detiene la otra', () async {
    var tipo = TipoConexion.udp;
    final udp = _FuenteFalsa();
    final ble = _FuenteFalsa()..necesitaReconexion = true;
    final fuente = FuenteConfigurada(tipo: () => tipo, udp: udp, ble: ble);

    await fuente.iniciar((_) {});
    expect([udp.activa, ble.activa], [true, false]);
    expect(fuente.necesitaReconexion, false);

    tipo = TipoConexion.ble;
    await fuente.iniciar((_) {});
    expect([udp.activa, ble.activa], [false, true]);
    expect(fuente.necesitaReconexion, true);

    await fuente.detener();
    expect([udp.activa, ble.activa], [false, false]);
  });
}
