
import 'package:nueve_platos_cestari/BaseDeDatos/helpers/settings/first_data.dart';
import 'package:nueve_platos_cestari/BaseDeDatos/helpers/settings/helpers_config.dart';
import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/Pages/Home/widgets/dialog_scan_ble.dart';
import 'package:nueve_platos_cestari/Pages/Home/widgets/input_text_config.dart';
import 'package:nueve_platos_cestari/Theme/theme.dart';
import 'package:nueve_platos_cestari/config/SizeScreen.dart';
import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:nueve_platos_cestari/config/theme.dart';
import 'package:nueve_platos_cestari/data/ble/enlace_ble.dart';
import 'package:nueve_platos_cestari/data/ble/servicio_ble.dart';
import 'package:nueve_platos_cestari/domain/entities/tipo_conexion.dart';
import 'package:nueve_platos_cestari/models/config_model.dart';
import 'package:nueve_platos_cestari/models/equipo_ble_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DialogConfig extends StatefulWidget {

  const DialogConfig({super.key, this.buscarEquipos});

  /// Busqueda de equipos BLE; los tests pasan la suya.
  final Stream<List<EquipoBleVisto>> Function()? buscarEquipos;

  @override
  State<DialogConfig> createState() => _DialogConfigState();
}

class _DialogConfigState extends State<DialogConfig> {

  // Un campo por plato: el indice 0 es el plato 1.
  final List<TextEditingController> _platoControllers = [
    for (var n = 1; n <= cantidadPlatos; n++) TextEditingController(),
  ];

  final anchoBoton = SizeScreen.sc().screenWidth * 0.27;
  final puertoGetxController = Get.find<ConfigController>();

  // Cambios sin guardar, como los puertos: se aplican con OK.
  late int _cantidad = puertoGetxController.cantidadCeldas.value;
  late TipoConexion _tipo = puertoGetxController.tipoConexion.value;
  late final Map<int, EquipoBleModel> _equipos = {
    for (final equipo in puertoGetxController.equiposBle) equipo.equipo: equipo,
  };

  /// Platos de la cantidad elegida. Los puertos y equipos de los demas no se
  /// ven, pero se guardan igual.
  List<int> get _platos => platosDeCantidad(_cantidad);

  @override
  void initState() {
    super.initState();
    for (var n = 1; n <= cantidadPlatos; n++) {
      _platoControllers[n - 1].text = puertoGetxController.puerto(n).value;
    }
  }

  @override
  void dispose() {
    super.dispose();
    for (final controller in _platoControllers) {
      controller.dispose();
    }
  }

  String _sanitizePort(String value, String fallback) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }

  Future<void> _vincular(int equipo) async {
    final elegido = await showDialog<EquipoBleVisto>(
      context: context,
      builder: (_) => DialogScanBle(
        buscar: widget.buscarEquipos ?? ServicioBle.instancia.buscar,
        usados: {
          for (final otro in _equipos.values)
            if (otro.equipo != equipo && equiposDe(_platos).contains(otro.equipo))
              otro.direccion: nombreEquipoBle(otro.equipo),
        },
      ),
    );
    if (elegido == null || !mounted) return;
    setState(() {
      // Si estaba en un lugar que no se ve, se mueve a este.
      _equipos.removeWhere((_, otro) => otro.direccion == elegido.direccion);
      _equipos[equipo] = EquipoBleModel(
        equipo: equipo,
        direccion: elegido.direccion,
        nombre: elegido.nombre,
      );
    });
  }

  static const _avisoGuardar = 'Guardá con OK para poder calibrar';

  /// La calibracion va por la conexion guardada, no por la que se esta editando.
  bool get _tipoGuardado => _tipo == puertoGetxController.tipoConexion.value;

  /// Un plato que recien se agrego todavia no esta conectado.
  bool _calibrable(int plato) =>
      _tipoGuardado && puertoGetxController.platosActivos.contains(plato);

  void _calibrar(int plato) => Navigator.pushNamed(context, 'calibracion', arguments: plato);

  List<Widget> _camposPuertos() => [
    for (final n in _platos) ...[
      if (n != _platos.first) const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: InputTextConfig(
              label: 'Puerto ${nombrePlato(n)}',
              controller: _platoControllers[n - 1],
            ),
          ),
          // El dialogo queda abierto debajo: al volver, los
          // puertos sin guardar siguen como estaban.
          IconButton(
            key: ValueKey('calibrar_$n'),
            icon: const Icon(Icons.tune),
            color: ThemeApp.colorPesoPlatos,
            tooltip: _calibrable(n) ? 'Calibrar ${nombrePlato(n)}' : _avisoGuardar,
            onPressed: _calibrable(n) ? () => _calibrar(n) : null,
          ),
        ],
      ),
    ],
  ];

  List<Widget> _filasEquipos() => [
    for (final equipo in equiposDe(_platos)) ...[
      if (equipo != equiposDe(_platos).first) const Divider(height: 1),
      _filaEquipo(equipo),
    ],
  ];

  Widget _filaEquipo(int equipo) {
    final vinculado = _equipos[equipo];
    final lugar = nombreEquipoBle(equipo);
    final platos = platosDelEquipo(equipo);
    final guardado = platos.every(_calibrable) &&
        vinculado?.direccion == puertoGetxController.vinculadoBle(equipo)?.direccion;

    final fila = ListTile(
      contentPadding: EdgeInsets.zero,
      // El enganche es una sola celda, con el mismo nombre.
      title: Text(platos.length > 1 ? '$lugar: ${platos.map(nombrePlato).join(' y ')}' : lugar),
      subtitle: Text(
        vinculado == null ? 'Sin vincular' : '${vinculado.nombre}\n${vinculado.direccion}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (vinculado != null)
            IconButton(
              key: ValueKey('desvincular_$equipo'),
              icon: const Icon(Icons.link_off),
              color: ThemeApp.colorPesoPlatos,
              tooltip: 'Desvincular $lugar',
              onPressed: () => setState(() => _equipos.remove(equipo)),
            ),
          IconButton(
            key: ValueKey('buscar_$equipo'),
            icon: const Icon(Icons.bluetooth_searching),
            color: ThemeApp.colorPesoPlatos,
            tooltip: 'Buscar equipo para $lugar',
            onPressed: () => _vincular(equipo),
          ),
        ],
      ),
    );
    if (vinculado == null) return fila;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        fila,
        if (guardado)
          Wrap(
            spacing: 8,
            children: [
              for (final n in platos)
                TextButton.icon(
                  key: ValueKey('calibrar_$n'),
                  icon: const Icon(Icons.tune),
                  label: Text('Calibración ${nombrePlato(n)}'),
                  onPressed: () => _calibrar(n),
                ),
            ],
          )
        else
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(_avisoGuardar, style: TextStyle(fontSize: 12)),
          ),
      ],
    );
  }

  Widget _ayuda() => Text(
    _tipo == TipoConexion.udp
        ? 'Importante: el puerto configurado para cada plato debe coincidir con el puerto configurado en la antena de ese plato.'
        : 'Vinculá un equipo Bluetooth ${_platos.contains(1) ? 'al enganche y uno ' : ''}a cada juego. El equipo de un juego trae sus dos celdas.',
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: SizeScreen.sc().isMinWidth ? 13 : 11,
    ),
  );

  Widget _selectorCantidad() {
    final juegos = platosIzq(_platos).length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Text(
            'Cantidad de celdas: ${_platos.contains(1) ? 'enganche y ' : ''}$juegos ${juegos == 1 ? 'juego' : 'juegos'}',
            style: TextStyle(fontSize: SizeScreen.sc().isMinWidth ? 14 : 12),
          ),
          const SizedBox(height: 4),
          SegmentedButton<int>(
            segments: [
              for (var c = minimoCeldas; c <= cantidadPlatos; c++)
                ButtonSegment(value: c, label: Text('$c')),
            ],
            selected: {_cantidad},
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              padding: WidgetStatePropertyAll(EdgeInsets.zero),
            ),
            onSelectionChanged: (elegida) => setState(() => _cantidad = elegida.single),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenHeight = media.size.height;
    final screenWidth = media.size.width;
    final dialogHeight = screenHeight * (screenHeight < 700 ? 0.9 : 0.8);
    final dialogWidth = screenWidth * (SizeScreen.sc().isMinWidth ? 0.6 : 0.9);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: SizedBox(
        height: dialogHeight,
        width: dialogWidth,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            const SizedBox(
              height: 20,
            ),
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.03,
              child: Text(
                'Configuración de Conexión',
                style: TextStyle(fontSize:  MediaQuery.of(context).size.height > 920 ?  20 : 14),
              ),
            ),
            _selectorCantidad(),
            const SizedBox(height: 8),
            SegmentedButton<TipoConexion>(
              segments: const [
                ButtonSegment(value: TipoConexion.udp, icon: Icon(Icons.wifi), label: Text('WiFi')),
                ButtonSegment(value: TipoConexion.ble, icon: Icon(Icons.bluetooth), label: Text('Bluetooth')),
              ],
              selected: {_tipo},
              showSelectedIcon: false,
              onSelectionChanged: (elegido) => setState(() => _tipo = elegido.single),
            ),
            const Divider(),
            Expanded(
              flex: 3,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: SizeScreen.sc().screenWidth * (_tipo == TipoConexion.udp ? 0.1 : 0.04), vertical: SizeScreen.sc().screenWidth * 0.01),
                child: ListView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    _ayuda(),
                    const SizedBox(height: 12),
                    ...(_tipo == TipoConexion.udp ? _camposPuertos() : _filasEquipos()),
                  ],
                ),
              ),
            ),
            // Fila de botones del diálogo
            SizedBox(
              height: 60,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SizedBox(
                    width: anchoBoton,
                    child: ElevatedButton(
                      onPressed: (){

                        final configModel = ConfigModel(
                          puertos: [
                            for (var n = 1; n <= cantidadPlatos; n++)
                              _sanitizePort(_platoControllers[n - 1].text, puertoPorDefecto(n)),
                          ],
                          tipoConexion: _tipo,
                          cantidadCeldas: _cantidad,
                          equiposBle: _equipos.values.toList(),
                        );

                        HelpersConfig.upDateConfig( configModel, context );

                      },
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.all<Color>(ThemeApp.colorPesoPlatos),
                        padding: WidgetStateProperty.all<EdgeInsets>(
                            EdgeInsets.symmetric(horizontal: SizeScreen.sc().screenWidth * 0.02)
                        ),
                      ),
                      child: const Text('OK',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: anchoBoton,
                    child: ElevatedButton(
                      onPressed: ()async{
                        // Salir
                        Navigator.pop(context);
                      },
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.all<Color>(ThemeApp.colorPesoPlatos),
                        padding: WidgetStateProperty.all<EdgeInsets>(
                          EdgeInsets.symmetric(horizontal: SizeScreen.sc().screenWidth * 0.02)
                        ),
                      ),
                      child: Text('Cancel',
                        style: ThemePlatos.cn.textoTitulosPlatos,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

}
