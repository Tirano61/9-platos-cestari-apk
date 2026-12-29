

import 'package:nueve_platos_cestari/Controllers/calculos_controllers.dart';
import 'package:nueve_platos_cestari/Controllers/ensayo_controller.dart';
import 'package:nueve_platos_cestari/Theme/theme.dart';
import 'package:nueve_platos_cestari/Pages/nueve_platos/widgets/batery_widget.dart';
import 'package:nueve_platos_cestari/Widgets/connection_widget.dart';
import 'package:nueve_platos_cestari/Widgets/tabla_maniobra.dart';
import 'package:nueve_platos_cestari/Widgets/widget_button.dart';
import 'package:nueve_platos_cestari/config/SizeScreen.dart';
import 'package:nueve_platos_cestari/config/theme.dart';
import 'package:nueve_platos_cestari/helpers/comandos_plato.dart';
import 'package:nueve_platos_cestari/models/ensayos/maniobra_plato.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PlatoWidget extends StatelessWidget {
  /// [buttonKeyPlato] debe tener como valor el numero de plato fisico
  /// ('1'..'9') al que se envia el comando de cero.
  const PlatoWidget({
    super.key,
    required this.numPlato,
    required this.pesoPlato,
    required this.buttonKeyPlato,
    required this.conexionPlato,
    this.bluetooth = false,
    required this.batery,
    required this.estable,
    this.estatico = '',
    this.maximo = '',
    this.minimo = '',
    this.ceroHabilitado = true,
    this.nivelAlarma = EstadoCelda.sinDato,
  });

  final String numPlato;
  final int batery;
  final String pesoPlato;
  final ValueKey buttonKeyPlato;
  final bool conexionPlato;
  /// true si la conexion configurada es Bluetooth (cambia el icono).
  final bool bluetooth;
  final String estable;
  /// Peso estatico de referencia ('' si no se tomo).
  final String estatico;
  /// Maximo y minimo de la maniobra en curso o de la ultima ('' si no hay).
  final String maximo;
  final String minimo;
  /// false durante la maniobra: el boton > 0 < queda deshabilitado.
  final bool ceroHabilitado;
  /// Alarma contra la capacidad: con `alLimite` o `excede` el borde y el
  /// titulo se pintan de ambar o rojo. `normal` y `sinDato` no marcan nada.
  final EstadoCelda nivelAlarma;

  /// Envia cero al plato y avisa si no se pudo enviar.
  /// Si se envio, borra el estatico del ensayo, que deja de valer.
  Future<void> _enviarCero(BuildContext context) async {
    final plato = int.tryParse(buttonKeyPlato.value.toString());
    if (plato == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final enviado = await ComandosPlato.enviarCero(plato);

    if (!enviado) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('No se pudo enviar cero a $numPlato.'),
          backgroundColor: ThemePlatos.errorColor,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (Get.find<EnsayoController>().borrarEstatico()) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Cero enviado a $numPlato. Volvé a tomar el estático.'),
          backgroundColor: ThemePlatos.positiveColor,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Color _colorEstable() {
    final valor = int.tryParse(estable) ?? 0;
    if (valor > 1) return Colors.blue;
    if (valor == 1) return Colors.green.shade700;
    return Colors.red;
  }

  /// Color de la alarma (el mismo de la tabla de la maniobra), o null sin alarma.
  Color? get _colorAlarma => switch (nivelAlarma) {
        EstadoCelda.alLimite || EstadoCelda.excede => TablaManiobra.colorEstado(nivelAlarma),
        _ => null,
      };

  /// Minimo o maximo de la maniobra (en vivo mientras registra) con su
  /// flecha; '-' si no hay.
  Widget _valorMaxMin(String flecha, String valor, Color color, Alignment alineacion, TextStyle estilo) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alineacion,
      child: Text.rich(
        TextSpan(
          style: estilo.copyWith(fontWeight: FontWeight.bold),
          children: [
            TextSpan(text: flecha, style: TextStyle(color: color)),
            TextSpan(text: valor.isEmpty ? '-' : valor),
          ],
        ),
        maxLines: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorAlarma = _colorAlarma;
    final borde = colorAlarma == null ? Border.all() : Border.all(color: colorAlarma, width: 3);
    final media = MediaQuery.of(context);
    final screenWidth = media.size.width;
    final isSmallPhone = media.size.height < 700 || media.size.shortestSide < 380;
    // + 14 px para la fila de min / max.
    final altoRecuadroPeso = (SizeScreen.sc().screenWidth * (SizeScreen.sc().isMinWidth ? 0.116 : 0.14)).clamp(52.0, 120.0).toDouble() + 14;
    final estiloPeso = ThemePlatos.cn.textoPesoPlatos(context).copyWith(
      fontSize: isSmallPhone ? (screenWidth < 360 ? 14 : 16) : ThemePlatos.cn.textoPesoPlatos(context).fontSize,
    );
    final estiloPorcentaje = TextStyle(
      fontSize: isSmallPhone ? 10 : 12,
      height: 1.0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // Titulo de cada plato
        Container(
          width: SizeScreen.sc().screenWidth * 0.27,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: colorAlarma ?? ThemeApp.pesajeTitulos,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            border: borde
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Título del plato; se achica si no entra (ENGANCHE en telefonos chicos)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    numPlato, 
                    maxLines: 1,
                    // En ambar el texto va en negro, como en la tabla.
                    style: nivelAlarma == EstadoCelda.alLimite
                        ? ThemePlatos.cn.textoTitulosPlatos.copyWith(color: Colors.black)
                        : ThemePlatos.cn.textoTitulosPlatos,
                  ),
                ),
              ),
              // Estado de la conexión
              ConnectionWidget(connection: conexionPlato, bluetooth: bluetooth, colorConectado: ThemeApp.pesajeConectado),       
            ],
          )
        ),
        // Peso porcentaje y estable del plato
        Container(
          padding: const EdgeInsets.symmetric(vertical: 2),
          width: SizeScreen.sc().screenWidth * 0.27,
          height: altoRecuadroPeso,
          decoration: BoxDecoration(
            color: ThemeApp.pesajePeso,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10)),
            border: borde
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Peso en el plato
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    const Icon(Icons.battery_1_bar_outlined, color: Colors.transparent),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            pesoPlato,
                            maxLines: 1,
                            style: estiloPeso,
                          ),
                        ),
                      ),
                    ),
                    //Estado de la batería
                    BateryWidget(batery: batery),
                  ],
                ),
              ),
              // Muestra el porcentaje del plato
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  ('${CalculosController.cn.calculoPorcentajePlatos(pesoPlato)} %'),
                  maxLines: 1,
                  style: estiloPorcentaje,
                ),
              ),
              // Minimo a la izquierda y maximo a la derecha
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Expanded(child: _valorMaxMin('▼ ', minimo, Colors.blue.shade700, Alignment.centerLeft, estiloPorcentaje)),
                    const SizedBox(width: 4),
                    Expanded(child: _valorMaxMin('▲ ', maximo, Colors.red.shade700, Alignment.centerRight, estiloPorcentaje)),
                  ],
                ),
              ),
              // Estado del estable
              Container(
                width: SizeScreen.sc().screenWidth * 0.15,
                height: SizeScreen.sc().screenWidth * 0.004,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: _colorEstable(),
                ),
              )
            ],
          )
        ),

        const SizedBox(height: 2),

        // Boton para enviar cero, centrado bajo el recuadro del peso
        SizedBox(
          width: SizeScreen.sc().screenWidth * 0.27,
          child: Center(
            child: IgnorePointer(
              ignoring: !ceroHabilitado,
              child: Opacity(
                opacity: ceroHabilitado ? 1 : 0.4,
                child: WidgetButton(
                  ancho: SizeScreen.sc().screenWidth * 0.22,
                  alto:  SizeScreen.sc().screenWidth * (SizeScreen.sc().isMinWidth ? 0.055 : 0.075),
                  borderRadius: 5,
                  fontSize: SizeScreen.sc().screenWidth < 520
                  ? 12 : 16,
                  /// Enviar cero a la balanza del plato
                  onPress: () => _enviarCero(context),
                  texto: '> 0 <',
                  color1: ThemeApp.pesajeBotonCero1,
                  color2: ThemeApp.pesajeBotonCero2,
                ),
              ),
            ),
          ),
        ),

        // Estatico de referencia; la linea queda vacia si no se tomo
        SizedBox(
          width: SizeScreen.sc().screenWidth * 0.27,
          child: Text(
            estatico.isEmpty ? '' : 'E: $estatico',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: estiloPorcentaje,
          ),
        ),

      ],
    );
  }
}


