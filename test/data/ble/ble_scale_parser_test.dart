import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nueve_platos_cestari/data/ble/ble_scale_parser.dart';
import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';

Map<int, ScaleReading> _parse(String trama) =>
    const BleScaleParser().parse(rawData: utf8.encode(trama), sourceId: 'EQ1');

void main() {
  test('Un canal (ejemplo del documento): solo el canal 1', () {
    final lecturas = _parse(
        '{"tara":null,"hold":null,"vbat":null,"peso":35,"estBalanza":0,"humedad":60,"sensorInduc":0}');

    expect(lecturas.keys, [1]);
    expect(lecturas[1]!.peso, '35');
    expect(lecturas[1]!.estable, '0');
    expect(lecturas[1]!.tension, '');
    expect(lecturas[1]!.sourceId, 'EQ1');
  });

  test('Dos canales: una lectura por canal, cada una con su estabilidad', () {
    final lecturas = _parse('{"vbat":3.9,"peso":-35.5,"peso2":40,"estBalanza":1}\r\n');

    expect(lecturas.keys, [1, 2]);
    expect(lecturas[1]!.peso, '-35.5');
    expect(lecturas[1]!.estable, '1');
    expect(lecturas[2]!.peso, '40');
    expect(lecturas[2]!.estable, '0');
    expect([lecturas[1]!.tension, lecturas[2]!.tension], ['3.9', '3.9']);
  });

  test('Trama real de un equipo de dos canales', () {
    final lecturas = _parse('{"peso": -3447.77,"tara": 0.00,"hold": 0.00,"estBalanza": 0,'
        '"peso2": 11718.75,"tara2": 0.00,"estBalanza2": 1,"vbat": 0.00,"humedad": null,'
        '"sensorInduc": 1,"nombre": "StOne-2canales"}');

    expect([lecturas[1]!.peso, lecturas[1]!.estable], ['-3447.77', '0']);
    expect([lecturas[2]!.peso, lecturas[2]!.estable], ['11718.75', '1']);
  });

  test('Un peso null o no numerico se descarta sin afectar al otro canal', () {
    expect(_parse('{"peso":35,"peso2":null}').keys, [1]);
    expect(_parse('{"peso":null,"peso2":40}').keys, [2]);
    expect(_parse('{"peso":"error","peso2":"40.5"}').keys, [2]);
    expect(_parse('{"peso":"NaN","peso2":""}'), isEmpty);
    expect(_parse('{"peso":0}')[1]!.peso, '0');
  });

  test('estBalanza: 1 estable, 5 en pausa, el resto inestable', () {
    expect(
      [for (var e = 0; e <= 5; e++) _parse('{"peso":1,"estBalanza":$e}')[1]!.estable],
      ['0', '1', '0', '0', '0', '5'],
    );
  });

  test('Lo que no es un JSON de peso se descarta', () {
    for (final trama in [
      '',
      'AT+CELDACFG=4000,6000,2000,0.01,6,200.00,10,2,1000',
      '{"peso":35,"est',
      '[35]',
      '{}',
    ]) {
      expect(_parse(trama), isEmpty, reason: trama);
    }
    expect(const BleScaleParser().parse(rawData: [0xFF, 0x00], sourceId: 'x'), isEmpty);
  });
}
