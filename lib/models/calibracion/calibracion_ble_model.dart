import 'package:nueve_platos_cestari/models/calibracion/calibracion_model.dart';

/// Como termino el envio de una calibracion por BLE.
enum EnvioCalibracionBle {
  /// No llego a salir.
  noEnviada,

  /// Se releyo y el equipo tiene lo que se mando.
  guardada,

  /// Se releyo y el equipo tiene otros valores.
  distinta,

  /// Se mando, pero despues no se pudo releer.
  sinComprobar,
}

/// Valores de la calibracion por BLE (docs/protocolo_ble.md), sin el comando:
/// `4000,6000,2000,0.01,6,200.00,10,2,1000`. La trama es la misma en la
/// respuesta de `AT+CELDACFG?` y al guardar.
class CalibracionBleModel {
  const CalibracionBleModel._();

  static const int _cantidadCampos = 9;

  /// null si no vienen los 9 campos numericos: con uno de mas o de menos no se
  /// sabe a cual corresponde cada valor. Correccion y kg reset hold quedan null
  /// (el protocolo BLE no los tiene).
  static CalibracionModel? parsear(String valores) {
    final campos = [for (final v in valores.split(',')) num.tryParse(v.trim())];
    if (campos.length != _cantidadCampos) return null;
    if (campos.any((v) => v == null || !v.isFinite)) return null;

    int? entero(int i) => campos[i]! % 1 == 0 ? campos[i]!.toInt() : null;
    final enteros = [for (final i in [0, 1, 2, 4, 6, 7, 8]) entero(i)];
    if (enteros.contains(null)) return null;
    final [capacidadMaxima, totalCelda, sensibilidad, ventanaMovil, conversiones, recortes, tiempoEstable] = enteros;

    return CalibracionModel(
      firmware: FirmwareCalibracion.ble,
      capacidadMaxima: capacidadMaxima!.toDouble(),
      totalCelda: totalCelda,
      sensibilidad: sensibilidad,
      division: campos[3]!.toDouble(),
      ventanaMovil: ventanaMovil,
      kgFiltro: campos[5],
      conversiones: conversiones,
      recortes: recortes,
      tiempoEstable: tiempoEstable,
    );
  }

  /// Los 9 campos para guardar, con los decimales que usa el equipo.
  /// Lanza [StateError] si falta alguno.
  static String formatear(CalibracionModel c) {
    final campos = [
      c.capacidadMaxima?.toStringAsFixed(0),
      c.totalCelda?.toString(),
      c.sensibilidad?.toString(),
      c.division?.toStringAsFixed(2),
      c.ventanaMovil?.toString(),
      c.kgFiltro?.toStringAsFixed(2),
      c.conversiones?.toString(),
      c.recortes?.toString(),
      c.tiempoEstable?.toString(),
    ];
    if (campos.contains(null)) {
      throw StateError('Calibracion incompleta: no se puede enviar');
    }
    return campos.join(',');
  }
}
