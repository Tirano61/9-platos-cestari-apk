/// Equipo BLE vinculado. El numero de equipo define que platos trae
/// (ver equipoBle y canalBle en config/platos.dart).
class EquipoBleModel {
  const EquipoBleModel({
    required this.equipo,
    required this.direccion,
    required this.nombre,
  });

  /// Numero de equipo: 1 = enganche, 2 = juego 1...
  final int equipo;

  /// Direccion (MAC): identifica al equipo. El nombre se puede repetir.
  final String direccion;

  /// Nombre con el que se anuncia, para mostrarlo.
  final String nombre;

  factory EquipoBleModel.fromDb(Map<String, dynamic> row) => EquipoBleModel(
        equipo: row['equipo'] as int,
        direccion: row['direccion'] as String,
        nombre: row['nombre'] as String,
      );

  Map<String, dynamic> toDb() => {
        'equipo': equipo,
        'direccion': direccion,
        'nombre': nombre,
      };
}
