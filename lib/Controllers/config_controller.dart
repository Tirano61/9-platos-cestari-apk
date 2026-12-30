import 'package:nueve_platos_cestari/BaseDeDatos/helpers/settings/first_data.dart';
import 'package:nueve_platos_cestari/config/platos.dart' as platos;
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/models/config_model.dart';
import 'package:nueve_platos_cestari/models/equipo_ble_model.dart';
import 'package:get/get.dart';

class ConfigController extends GetxController{

  // Puerto UDP de cada plato: el indice 0 es el plato 1.
  final _puertos = <RxString>[
    for (final puerto in puertosPorDefecto) puerto.obs,
  ];

  /// Conexion elegida para todos los platos.
  final tipoConexion = TipoConexion.udp.obs;

  /// Cantidad de celdas de la tolva (minimoCeldas..cantidadPlatos).
  final cantidadCeldas = platos.cantidadPlatos.obs;

  /// Platos que se usan con [cantidadCeldas].
  List<int> get platosActivos => platos.platosDeCantidad(cantidadCeldas.value);

  /// Equipos BLE vinculados.
  final equiposBle = <EquipoBleModel>[].obs;

  /// Equipo BLE numero [equipo], o null si no esta vinculado.
  EquipoBleModel? vinculadoBle(int equipo){
    for (final vinculado in equiposBle) {
      if (vinculado.equipo == equipo) return vinculado;
    }
    return null;
  }

  int get cantidadPlatos => _puertos.length;

  /// Puerto del plato [plato] (1..cantidadPlatos).
  RxString puerto(int plato){
    return _puertos[plato - 1];
  }
  setPuerto(int plato, String puerto){
    _puertos[plato - 1].value = puerto;
  }

  /// Copia a los Rx la configuracion guardada.
  setConfig(ConfigModel config){
    setPuertos(config.puertos);
    tipoConexion.value = config.tipoConexion;
    cantidadCeldas.value = config.cantidadCeldas;
    equiposBle.assignAll(config.equiposBle);
  }

  /// Copia a los Rx los puertos de [puertos] (indice 0 = plato 1).
  setPuertos(List<String> puertos){
    for (var n = 1; n <= cantidadPlatos; n++) {
      setPuerto(n, puertos[n - 1]);
    }
  }

}
