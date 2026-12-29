import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';

/// Interpreta el JSON de peso de un equipo BLE (docs/protocolo_ble.md).
class BleScaleParser {
  const BleScaleParser();

  /// Una lectura por canal que trae peso (clave = canal, 1 o 2).
  ///
  /// Un canal sin peso, con peso null o no numerico no aparece: no se inventa
  /// un 0. Vacio si la notificacion no es un JSON de peso.
  Map<int, ScaleReading> parse({
    required List<int> rawData,
    required String sourceId,
  }) {
    final payload = utf8.decode(rawData, allowMalformed: true).trim();
    // Las respuestas a comandos (AT+...) no son tramas de peso.
    if (!payload.startsWith('{')) return const {};

    final Object? json;
    try {
      json = jsonDecode(payload);
    } on FormatException {
      debugPrint('BleScaleParser: trama descartada de $sourceId: "$payload"');
      return const {};
    }
    if (json is! Map<String, dynamic>) return const {};

    final peso1 = _peso(json['peso']);
    final peso2 = _peso(json['peso2']);
    // Sin vbat va vacio (nivel desconocido) y no '0', que seria bateria agotada.
    final tension = json['vbat']?.toString() ?? '';

    return {
      if (peso1 != null)
        1: ScaleReading(
          peso: peso1,
          estable: _estable(json['estBalanza']),
          tension: tension,
          sourceId: sourceId,
        ),
      if (peso2 != null)
        2: ScaleReading(
          peso: peso2,
          // Falta definir con firmware si estBalanza vale tambien para el
          // canal 2: hasta entonces se muestra inestable.
          estable: '0',
          // vbat es del equipo, que es el mismo para las dos celdas.
          tension: tension,
          sourceId: sourceId,
        ),
    };
  }

  String? _peso(Object? valor) {
    final texto = valor?.toString().trim() ?? '';
    final numero = double.tryParse(texto);
    return numero != null && numero.isFinite ? texto : null;
  }

  /// 1 = estable y 5 = en pausa; los demas estados cuentan como inestable.
  String _estable(Object? estBalanza) => switch (estBalanza?.toString()) {
        '1' => '1',
        '5' => '5',
        _ => '0',
      };
}
