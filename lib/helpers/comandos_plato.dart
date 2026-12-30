import 'dart:io';

import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/Controllers/peso_controller.dart';
import 'package:nueve_platos_cestari/Providers/tcp_conexion.dart';
import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:nueve_platos_cestari/data/ble/servicio_ble.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/models/calibracion/calibracion_ble_model.dart';
import 'package:nueve_platos_cestari/models/calibracion/calibracion_model.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Envia el comando de cero a un plato (1..N) por la conexion configurada: por
/// TCP a la IP desde la que llegan sus datagramas UDP, o por BLE a su equipo.
///
/// Devuelve false si el comando no se pudo enviar.
class ComandosPlato {
  const ComandosPlato._();

  /// Los tests ponen el suyo.
  @visibleForTesting
  static ServicioBle ble = ServicioBle.instancia;

  static Future<bool> enviarCero(int plato) {
    if (_esBle) return ble.enviarCero(equipo: equipoBle(plato), canal: canalBle(plato));
    return _enviarTcp(plato, (conexion) => conexion.enviarCero());
  }

  /// Envia cero a los platos 1..cantidadPlatos y devuelve los que fallaron.
  ///
  /// Va en secuencia porque [Conexion.cn] es un solo socket.
  static Future<List<int>> enviarCeroGeneral() async {
    final fallidos = <int>[];
    for (var plato = 1; plato <= cantidadPlatos; plato++) {
      if (!await enviarCero(plato)) fallidos.add(plato);
    }
    return fallidos;
  }

  /// Pide por BLE la calibracion de la celda de [plato]. null si no esta
  /// mandando peso, no respondio o la respuesta no se entiende.
  static Future<CalibracionModel?> leerCalibracionBle(int plato) async {
    final valores = await ble.pedirCalibracion(equipo: equipoBle(plato), canal: canalBle(plato));
    return valores == null ? null : CalibracionBleModel.parsear(valores);
  }

  static const int _relecturas = 3;
  static const Duration _pausaRelectura = Duration(seconds: 1);

  /// Guarda por BLE la calibracion de la celda de [plato] y la relee para
  /// comprobarla: el equipo no tiene una confirmacion documentada. Relee mas de
  /// una vez por si todavia responde con la anterior.
  static Future<EnvioCalibracionBle> enviarCalibracionBle(
    int plato,
    CalibracionModel calibracion,
  ) async {
    final valores = CalibracionBleModel.formatear(calibracion);
    final enviada = await ble.enviarCalibracion(
      equipo: equipoBle(plato),
      canal: canalBle(plato),
      valores: valores,
    );
    if (!enviada) return EnvioCalibracionBle.noEnviada;

    var resultado = EnvioCalibracionBle.sinComprobar;
    for (var i = 0; i < _relecturas; i++) {
      await Future<void>.delayed(_pausaRelectura);
      final leida = await leerCalibracionBle(plato);
      if (leida == null) continue;
      if (CalibracionBleModel.formatear(leida) == valores) return EnvioCalibracionBle.guardada;
      resultado = EnvioCalibracionBle.distinta;
    }
    return resultado;
  }

  static bool get _esBle =>
      Get.find<ConfigController>().tipoConexion.value == TipoConexion.ble;

  static Future<bool> _enviarTcp(
    int plato,
    Future<bool> Function(Conexion conexion) enviar,
  ) async {
    final ip = ipPlato(plato);
    if (ip == null) return false;

    final conexion = Conexion.cn;
    if (!await conexion.conectar(ip)) return false;

    try {
      return await enviar(conexion);
    } finally {
      await conexion.cerrarSocket();
    }
  }

  /// IP de origen de los datagramas UDP del plato. null si el plato no
  /// existe, todavia no mando datos (`adreess` vale '0' hasta el primero) o la
  /// conexion es BLE (`adreess` es una MAC, o la IP de antes de cambiar).
  static String? ipPlato(int plato) {
    if (_esBle) return null;
    final tag = 'plato$plato';
    if (!Get.isRegistered<PesoController>(tag: tag)) return null;
    final ip = Get.find<PesoController>(tag: tag).pesoModel.adreess.trim();
    return InternetAddress.tryParse(ip) == null ? null : ip;
  }
}
