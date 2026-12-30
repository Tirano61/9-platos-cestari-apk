

// To parse this JSON data, do
//
//     final configModel = configModelFromJson(jsonString);

import 'dart:convert';

import 'package:nueve_platos_cestari/BaseDeDatos/helpers/settings/first_data.dart';
import 'package:nueve_platos_cestari/BaseDeDatos/tables/db_config.dart';
import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/models/equipo_ble_model.dart';

ConfigModel configModelFromJson(String str) => ConfigModel.fromJson(json.decode(str));

String configModelToJson(ConfigModel data) => json.encode(data.toJson());

class ConfigModel {
    int? id;
    /// Puerto UDP de cada plato: el indice 0 es el plato 1.
    final List<String> puertos;
    final TipoConexion tipoConexion;
    /// Cantidad de celdas de la tolva. [puertos] y [equiposBle] pueden tener
    /// tambien los de las que no se usan: se conservan.
    final int cantidadCeldas;
    /// Equipos BLE vinculados (tabla tequipos_ble, no van en [toJson]).
    final List<EquipoBleModel> equiposBle;

    ConfigModel({
        this.id,
        required this.puertos,
        this.tipoConexion = TipoConexion.udp,
        this.cantidadCeldas = cantidadPlatos,
        this.equiposBle = const [],
    }) : assert(puertos.length == cantidadPlatos),
         assert(cantidadCeldas >= minimoCeldas && cantidadCeldas <= cantidadPlatos);

    /// Puerto del plato [plato] (1..cantidadPlatos).
    String puerto(int plato) => puertos[plato - 1];

    factory ConfigModel.fromJson(
      Map<String, dynamic> json, {
      List<EquipoBleModel> equiposBle = const [],
    }) => ConfigModel(
        id: json["id"],
        puertos: [
          for (var n = 1; n <= cantidadPlatos; n++)
            json[DBconfig.fconPlato(n)] ?? puertoPorDefecto(n),
        ],
        tipoConexion: TipoConexion.fromDb(json[DBconfig.fconTipoConexion]),
        cantidadCeldas: _cantidadValida(json[DBconfig.fconCantidadCeldas]),
        equiposBle: equiposBle,
    );

    Map<String, dynamic> toJson() => {
        "id": id,
        for (var n = 1; n <= cantidadPlatos; n++)
          DBconfig.fconPlato(n): puerto(n),
        DBconfig.fconTipoConexion: tipoConexion.name,
        DBconfig.fconCantidadCeldas: cantidadCeldas,
    };

    /// Ausente o fuera de rango: todas las celdas.
    static int _cantidadValida(Object? valor) =>
        valor is int && valor >= minimoCeldas && valor <= cantidadPlatos ? valor : cantidadPlatos;
}
