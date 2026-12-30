import 'package:nueve_platos_cestari/Controllers/peso_controller.dart';
import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';
import 'package:nueve_platos_cestari/domain/ports/fuente_peso.dart';
import 'package:flutter_test/flutter_test.dart';

class _FuenteFalsa implements FuentePeso {
  void Function(ScaleReading)? _onLectura;
  int inicios = 0;
  bool detenida = false;

  @override
  bool necesitaReconexion = false;

  @override
  Future<void> iniciar(void Function(ScaleReading lectura) onLectura) async {
    inicios++;
    _onLectura = onLectura;
  }

  @override
  Future<void> detener() async => detenida = true;

  void mandar(String peso) => _onLectura!(
        ScaleReading(peso: peso, estable: '1', tension: '4.3', sourceId: '192.168.4.12'),
      );
}

const _segundo = Duration(seconds: 1);

// testWidgets por su reloj falso: pump(1 s) hace correr el timer del controller.
void main() {
  late _FuenteFalsa fuente;
  late PesoController controller;

  Future<void> pasar(WidgetTester tester, int segundos) async {
    for (var i = 0; i < segundos; i++) {
      await tester.pump(_segundo);
    }
  }

  Future<void> arrancar() async {
    fuente = _FuenteFalsa();
    controller = PesoController(plato: 2, fuente: fuente)..onInit();
    await controller.recibirPeso();
  }

  testWidgets('Una lectura actualiza el estado y suma al registro', (tester) async {
    await arrancar();
    controller.iniciarRegistro();
    fuente.mandar('1500.00');

    final modelo = controller.pesoModel;
    expect(modelo.peso, '1500.00');
    expect(modelo.estable, '1');
    expect(modelo.tension, 5);
    expect(modelo.adreess, '192.168.4.12');
    expect(modelo.conexion, true);
    expect(controller.maximo.value, '1500.00');
    controller.onClose();
  });

  testWidgets('A los 5 s sin datos queda desconectado, con el ultimo peso', (tester) async {
    await arrancar();
    fuente.mandar('1500.00');

    await pasar(tester, 4);
    expect(controller.pesoModel.conexion, true);
    await pasar(tester, 1);
    expect(controller.pesoModel.conexion, false);
    expect(controller.pesoModel.peso, '1500.00');

    fuente.mandar('1600.00');
    expect(controller.pesoModel.conexion, true);
    controller.onClose();
  });

  testWidgets('Desconectado, reinicia la fuente solo si lo necesita', (tester) async {
    await arrancar();
    expect(fuente.inicios, 1);

    // Lista pero sin datos (plato apagado): no se toca.
    await pasar(tester, 10);
    expect(fuente.inicios, 1);

    fuente.necesitaReconexion = true;
    await pasar(tester, 5);
    expect(fuente.inicios, 2);
    controller.onClose();
  });

  testWidgets('dejarDeRecibir olvida el peso y no reconecta hasta recibirPeso', (tester) async {
    await arrancar();
    fuente.mandar('1500.00');
    fuente.necesitaReconexion = true;
    await controller.dejarDeRecibir();
    expect(fuente.detenida, true);

    // Una lectura que venia en camino no lo revive.
    fuente.mandar('1600.00');
    final modelo = controller.pesoModel;
    expect((modelo.peso, modelo.estable, modelo.tension, modelo.adreess, modelo.conexion),
        ('0', '0', 0, '0', false));
    await pasar(tester, 15);
    expect(fuente.inicios, 1);

    await controller.recibirPeso();
    fuente.mandar('1700.00');
    expect(modelo.peso, '1700.00');
    expect(modelo.conexion, true);
    controller.onClose();
  });

  testWidgets('Al cerrar detiene la fuente y el timer', (tester) async {
    await arrancar();
    fuente.necesitaReconexion = true;
    controller.onClose();
    expect(fuente.detenida, true);

    await pasar(tester, 10);
    expect(fuente.inicios, 1);
  });
}
