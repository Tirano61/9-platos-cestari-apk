import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nueve_platos_cestari/Controllers/peso_controller.dart';
import 'package:nueve_platos_cestari/data/ble/fuente_ble.dart';
import 'package:nueve_platos_cestari/data/ble/servicio_ble.dart';
import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';

import '../../moks/enlace_ble_falso.dart';

void main() {
  late EnlaceFalso enlace;
  late ServicioBle servicio;
  late DateTime ahora;
  late Map<int, String> direcciones; // equipo -> direccion
  late Map<int, List<String>> pesos; // plato -> pesos recibidos

  late Map<int, FuenteBle> fuentes;

  void crear() {
    enlace = EnlaceFalso();
    ahora = DateTime(2026);
    servicio = ServicioBle(enlace, ahora: () => ahora);
    direcciones = {1: 'E1', 2: 'E2', 3: 'E3'};
    pesos = {};
    fuentes = {
      for (var n = 1; n <= 9; n++)
        n: FuenteBle(plato: n, direccion: () => direcciones[n ~/ 2 + 1], servicio: servicio),
    };
  }

  setUp(() {
    erroresEnlace.clear();
    crear();
  });
  tearDown(() => expect(erroresEnlace, isEmpty));

  Future<void> iniciar(int plato) => fuentes[plato]!.iniciar(
      (ScaleReading lectura) => pesos.putIfAbsent(plato, () => []).add(lectura.peso));
  Future<void> iniciarTodos(List<int> platos) => Future.wait(platos.map(iniciar));

  test('Los dos platos del juego comparten una conexion', () async {
    await iniciarTodos([2, 3]);
    expect(enlace.conexiones.length, 1);

    enlace.conexiones.single.mandar('{"peso":10,"peso2":20}');
    expect(pesos, {2: ['10'], 3: ['20']});
  });

  test('Cinco equipos: de a uno por vez, y sin vincular no se conecta', () async {
    await iniciarTodos([1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(enlace.conexiones.map((c) => c.direccion), ['E1', 'E2', 'E3']);
    expect(fuentes[6]!.necesitaReconexion, false);
  });

  test('Sin peso2 no hace falta reconectar; con el equipo mudo, si', () async {
    await iniciarTodos([2, 3]);
    for (var i = 0; i < 30; i++) {
      ahora = ahora.add(const Duration(seconds: 1));
      enlace.conexiones.single.mandar('{"peso":10}');
      expect(fuentes[3]!.necesitaReconexion, false);
    }
    // Volver a iniciar el plato sin datos tampoco corta la conexion.
    await iniciar(3);
    expect(enlace.intentos, 1);

    ahora = ahora.add(ServicioBle.silencioMaximo);
    expect(fuentes[2]!.necesitaReconexion, true);
    await iniciarTodos([2, 3]);
    expect(enlace.intentos, 2);
    expect(enlace.abiertas, {'E2'});
    enlace.conexiones.last.mandar('{"peso":11}');
    expect(pesos[2]!.last, '11');
  });

  test('Si se corta la conexion, hace falta reconectar', () async {
    await iniciar(1);
    expect(fuentes[1]!.necesitaReconexion, false);
    enlace.conexiones.single.conectada = false;
    expect(fuentes[1]!.necesitaReconexion, true);
  });

  test('Si no conecta no lanza y se puede reintentar', () async {
    enlace.falla = true;
    await iniciarTodos([1, 2]);
    expect(enlace.intentos, 2);
    expect(fuentes[1]!.necesitaReconexion, true);

    enlace.falla = false;
    await iniciar(1);
    expect(fuentes[1]!.necesitaReconexion, false);
  });

  test('Se desconecta recien cuando dejan los dos platos', () async {
    await iniciarTodos([2, 3]);
    await fuentes[2]!.detener();
    expect(enlace.abiertas, {'E2'});
    enlace.conexiones.single.mandar('{"peso":10,"peso2":20}');
    expect(pesos, {3: ['20']});

    await fuentes[3]!.detener();
    expect(enlace.abiertas, isEmpty);
  });

  test('Dejar de escuchar mientras conecta descarta la conexion', () async {
    enlace.demora = Completer();
    final intento = iniciar(1);
    await Future<void>.delayed(Duration.zero);
    unawaited(fuentes[1]!.detener());
    enlace.demora!.complete();
    await intento;

    expect(enlace.conexiones.length, 1);
    expect(enlace.abiertas, isEmpty);
  });

  test('Cambiar la direccion mientras conecta: queda solo la nueva', () async {
    enlace.demora = Completer();
    final viejo = iniciar(1);
    await Future<void>.delayed(Duration.zero);
    direcciones[1] = 'OTRO';
    final nuevo = iniciar(1);
    enlace.demora!.complete();
    await Future.wait([viejo, nuevo]);

    expect(enlace.abiertas, {'OTRO'});
    enlace.conexiones.last.mandar('{"peso":5}');
    expect(pesos, {1: ['5']});
  });

  test('Dos equipos intercambian su direccion: los dos quedan conectados', () async {
    await iniciarTodos([2, 3, 4, 5]);
    direcciones = {2: 'E3', 3: 'E2'};
    await iniciarTodos([2, 3, 4, 5]);

    expect(enlace.abiertas, {'E2', 'E3'});
    enlace.conexiones.last.mandar('{"peso":7,"peso2":8}'); // E2, ahora juego 2
    expect(pesos, {4: ['7'], 5: ['8']});
  });

  group('enviarCero', () {
    Future<bool> cero(int plato) => servicio.enviarCero(equipo: plato ~/ 2 + 1, canal: plato > 1 && plato.isOdd ? 2 : 1);

    test('Cada canal con su comando, en su equipo', () async {
      await iniciarTodos([1, 2, 3]);
      final [enganche, juego1] = enlace.conexiones;
      enganche.mandar('{"peso":1}');
      juego1.mandar('{"peso":10,"peso2":20}');

      expect([await cero(1), await cero(2), await cero(3)], [true, true, true]);
      expect(enganche.comandos, ['AT+CERO\r\n']);
      expect(juego1.comandos, ['AT+CERO\r\n', 'AT+CERO2\r\n']);
    });

    test('Una celda sin peso no recibe el comando', () async {
      expect(await cero(2), false); // sin equipo
      await iniciarTodos([2, 3]);
      final conexion = enlace.conexiones.single;
      expect(await cero(2), false); // conectado, todavia sin datos

      conexion.mandar('{"peso":10}'); // equipo de un canal
      expect(await cero(3), false);
      expect(await cero(2), true);
      expect(conexion.comandos, ['AT+CERO\r\n']);

      ahora = ahora.add(ServicioBle.vigenciaLectura); // dejo de mandar
      expect(await cero(2), false);
      expect(conexion.comandos.length, 1);
    });

    test('Al reconectar no valen las lecturas de la conexion anterior', () async {
      await iniciarTodos([2, 3]);
      enlace.conexiones.single.mandar('{"peso":10,"peso2":20}');
      direcciones[2] = 'OTRO'; // equipo de un canal
      await iniciarTodos([2, 3]);
      enlace.conexiones.last.mandar('{"peso":10}');
      expect(await cero(3), false);
      expect(enlace.conexiones.last.comandos, isEmpty);
    });

    test('Cortado o si falla la escritura devuelve false', () async {
      await iniciar(1);
      final conexion = enlace.conexiones.single..mandar('{"peso":1}');
      conexion.fallaEnvio = true;
      expect(await cero(1), false);
      conexion.fallaEnvio = false;
      conexion.conectada = false;
      expect(await cero(1), false);
      expect(conexion.comandos, isEmpty);
    });
  });

  test('enviarCalibracion: cada canal con su comando, y solo si manda peso', () async {
    await iniciarTodos([1, 2, 3]);
    final [enganche, juego] = enlace.conexiones;
    enganche.mandar('{"peso":1}');
    juego.mandar('{"peso":10,"peso2":20}');
    const valores = '4000,6000,2000,0.01,6,200.00,10,2,1000';
    Future<bool> enviar(int equipo, int canal) =>
        servicio.enviarCalibracion(equipo: equipo, canal: canal, valores: valores);

    expect(await enviar(2, 2), true);
    expect(await enviar(2, 1), true);
    expect(juego.comandos, ['AT+CELDACFG2=$valores\r\n', 'AT+CELDACFG=$valores\r\n']);
    expect(await enviar(1, 2), false); // equipo de un canal
    expect(enganche.comandos, isEmpty);
  });

  group('pedirCalibracion', () {
    test('Cada canal con su comando y su respuesta, aunque llegue partida', () async {
      await iniciarTodos([2, 3]);
      final conexion = enlace.conexiones.single..mandar('{"peso":10,"peso2":20}');

      final canal2 = servicio.pedirCalibracion(equipo: 2, canal: 2);
      await pumpEventQueue();
      expect(conexion.comandos, ['AT+CELDACFG2?\r\n']);
      conexion.responder('AT+CELDACFG=1,1\r\n'); // la del otro canal no cuenta
      conexion.responder('AT+CELDACFG2=4000,60');
      conexion.responder('00\r\n');
      expect(await canal2, '4000,6000');

      final canal1 = servicio.pedirCalibracion(equipo: 2, canal: 1);
      await pumpEventQueue();
      expect(conexion.comandos.last, 'AT+CELDACFG?\r\n');
      conexion.responder('AT+CELDACFG2=2,2\r\nAT+CELDACFG=3,3\r\n');
      expect(await canal1, '3,3');
    });

    test('Una celda sin peso o un equipo cortado no reciben el pedido', () async {
      await iniciarTodos([2, 3]);
      final conexion = enlace.conexiones.single..mandar('{"peso":10}');
      expect(await servicio.pedirCalibracion(equipo: 2, canal: 2), isNull);
      expect(await servicio.pedirCalibracion(equipo: 3, canal: 1), isNull);
      conexion.fallaEnvio = true;
      expect(await servicio.pedirCalibracion(equipo: 2, canal: 1), isNull);
      expect(conexion.comandos, isEmpty);
    });

    testWidgets('Sin respuesta devuelve null a los 5 s', (tester) async {
      crear();
      unawaited(iniciar(1));
      await tester.pump(const Duration(milliseconds: 1));
      enlace.conexiones.single.mandar('{"peso":10}');
      var termino = false;
      String? valores = 'x';
      unawaited(servicio.pedirCalibracion(equipo: 1, canal: 1).then((v) {
        termino = true;
        valores = v;
      }));
      await tester.pump(const Duration(seconds: 4));
      expect(termino, false);
      await tester.pump(const Duration(seconds: 2));
      expect(termino, true);
      expect(valores, isNull);
    });
  });

  testWidgets('El timer del plato sin peso2 no corta la conexion del otro', (tester) async {
    crear(); // dentro del reloj falso de testWidgets
    final platos = [
      for (final n in [2, 3]) PesoController(plato: n, fuente: fuentes[n])..onInit(),
    ];
    for (final plato in platos) {
      unawaited(plato.recibirPeso());
    }
    await tester.pump(const Duration(milliseconds: 1));

    for (var i = 0; i < 30; i++) {
      ahora = ahora.add(const Duration(seconds: 1));
      enlace.conexiones.single.mandar('{"peso":10}');
      await tester.pump(const Duration(seconds: 1));
    }
    expect(enlace.intentos, 1);
    expect(platos[0].pesoModel.conexion, true);
    expect(platos[1].pesoModel.conexion, false);

    // El equipo se corta: se reconecta solo.
    enlace.conexiones.single.conectada = false;
    enlace.abiertas.clear();
    for (var i = 0; i < 12; i++) {
      ahora = ahora.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
    expect(enlace.intentos, greaterThan(1));
    for (final plato in platos) {
      plato.onClose();
    }
    await tester.pump(const Duration(seconds: 1));
  });
}
