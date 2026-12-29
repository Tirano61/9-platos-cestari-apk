import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:nueve_platos_cestari/data/ble/servicio_ble.dart';
import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';
import 'package:nueve_platos_cestari/domain/ports/fuente_peso.dart';

/// Recibe por BLE las lecturas de un plato: su canal dentro del equipo.
class FuenteBle implements FuentePeso {
  /// [direccion] del equipo del plato (null = sin vincular). Se consulta en
  /// cada [iniciar], asi toma los cambios de la configuracion.
  FuenteBle({
    required this.plato,
    required String? Function() direccion,
    ServicioBle? servicio,
  })  : _direccion = direccion,
        _servicio = servicio ?? ServicioBle.instancia;

  final int plato;
  final String? Function() _direccion;
  final ServicioBle _servicio;

  // Sin equipo vinculado no hay nada que reconectar.
  @override
  bool get necesitaReconexion =>
      _direccion() != null && _servicio.necesitaReconexion(equipoBle(plato));

  @override
  Future<void> iniciar(void Function(ScaleReading lectura) onLectura) {
    final direccion = _direccion();
    if (direccion == null) return detener();
    return _servicio.escuchar(
      equipo: equipoBle(plato),
      canal: canalBle(plato),
      direccion: direccion,
      onLectura: onLectura,
    );
  }

  @override
  Future<void> detener() =>
      _servicio.dejar(equipo: equipoBle(plato), canal: canalBle(plato));
}
