



import 'package:nueve_platos_cestari/BaseDeDatos/services/settings/service_config.dart';
import 'package:nueve_platos_cestari/BaseDeDatos/connections/db_conexion.dart';
import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/Controllers/peso_controller.dart';
import 'package:nueve_platos_cestari/Theme/theme.dart';
import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:nueve_platos_cestari/models/config_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HelpersConfig{

  /// Conecta los platos que se usan con la configuracion actual y corta los
  /// demas. Primero se corta: un puerto o un equipo pudo pasar de uno a otro.
  static Future<void> conectarPlatos() async {
    final activos = Get.find<ConfigController>().platosActivos;
    PesoController controller(int n) => Get.find<PesoController>(tag: 'plato$n');

    await Future.wait([
      for (var n = 1; n <= cantidadPlatos; n++)
        if (!activos.contains(n)) controller(n).dejarDeRecibir(),
      for (final n in activos) controller(n).recibirPeso(),
    ]);
  }

  /// 
  /// Guarda en la base de datos, solo devuelve -1 
  /// si ocurre una excepcion al guardar.
  /// 
  static guardarConfig(ConfigModel config,BuildContext context)async{
    
    final serviceDb = ServiceConfig(DBconeccion.db);

    Navigator.pop(context);
    final scafold = ScaffoldMessenger.of(context); 

    final resp = await serviceDb.insertarConfig(config);

    if(resp == -1){
      scafold.showSnackBar(
        SnackBar(content: const Text('No se pudo guardar.'),backgroundColor: ThemePlatos.errorColor,)
      );
    }else{
      Get.find<ConfigController>().setConfig(config);
      conectarPlatos();
      scafold.showSnackBar(
        SnackBar(content: const Text('Datos guardados correctamente !!!'),backgroundColor:ThemePlatos.positiveColor,),
      );
    }
  }
  static upDateConfig(ConfigModel config,BuildContext context)async{
    
    final serviceDb = ServiceConfig(DBconeccion.db);

    Navigator.pop(context);
    final scafold = ScaffoldMessenger.of(context); 

    final resp = await serviceDb.upDateConfig(config);

    if(resp == -1){
      scafold.showSnackBar(
        SnackBar(content: const Text('No se pudo guardar.'),backgroundColor: ThemePlatos.errorColor,)
      );
    }else{
      Get.find<ConfigController>().setConfig(config);
      conectarPlatos();
      scafold.showSnackBar(
        SnackBar(content: const Text('Datos guardados correctamente !!!'),backgroundColor:ThemePlatos.positiveColor,),
      );
    }
  }


}
