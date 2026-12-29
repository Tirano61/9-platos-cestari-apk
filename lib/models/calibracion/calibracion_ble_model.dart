import 'package:nueve_platos_cestari/models/calibracion/calibracion_model.dart';

/// Respuesta de `AT+CELDACFG?` (docs/protocolo_ble.md), sin el comando:
/// `4000,6000,2000,0.01,6,200.00,10,2,1000`.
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
    final enteros = [for (final i in [1, 2, 4, 6, 7, 8]) entero(i)];
    if (enteros.contains(null)) return null;
    final [totalCelda, sensibilidad, ventanaMovil, conversiones, recortes, tiempoEstable] = enteros;

    return CalibracionModel(
      firmware: FirmwareCalibracion.ble,
      capacidadMaxima: campos[0]!.toDouble(),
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
}
