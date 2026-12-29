import 'package:flutter/material.dart';
import 'package:nueve_platos_cestari/config/SizeScreen.dart';
import 'package:nueve_platos_cestari/data/ble/enlace_ble.dart';

/// Busca equipos BLE cercanos y devuelve con Navigator.pop el
/// [EquipoBleVisto] elegido, o null si se cancela.
class DialogScanBle extends StatefulWidget {
  const DialogScanBle({super.key, required this.buscar, this.usados = const {}});

  final Stream<List<EquipoBleVisto>> Function() buscar;

  /// Direcciones ya vinculadas a otro lugar, con el nombre del lugar: se
  /// muestran pero no se pueden elegir.
  final Map<String, String> usados;

  @override
  State<DialogScanBle> createState() => _DialogScanBleState();
}

class _DialogScanBleState extends State<DialogScanBle> {
  // No se crea en build: cada rebuild arrancaria otra busqueda.
  late Stream<List<EquipoBleVisto>> _busqueda = widget.buscar();

  static String _mensajeError(Object? error) => switch (error) {
        ErrorBle.sinPermisos =>
          'Faltan los permisos de Bluetooth. Aceptalos para buscar equipos.',
        ErrorBle.permisosBloqueados =>
          'Los permisos de Bluetooth están bloqueados. Habilitalos en los ajustes de la app.',
        ErrorBle.apagado => 'El Bluetooth está apagado. Encendelo y volvé a buscar.',
        ErrorBle.demasiadasBusquedas =>
          'Demasiadas búsquedas seguidas. Esperá unos segundos y volvé a buscar.',
        _ => 'No se pudo buscar equipos Bluetooth.',
      };

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EquipoBleVisto>>(
      stream: _busqueda,
      builder: (context, snapshot) {
        final buscando = snapshot.connectionState != ConnectionState.done;
        return AlertDialog(
          title: const Text('Elegir equipo Bluetooth'),
          content: SizedBox(
            width: SizeScreen.sc().screenWidth * 0.75,
            height: MediaQuery.sizeOf(context).height * 0.45,
            child: Column(
              children: [
                SizedBox(height: 4, child: buscando ? const LinearProgressIndicator() : null),
                Expanded(child: _contenido(snapshot, buscando)),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: buscando ? null : () => setState(() => _busqueda = widget.buscar()),
              child: const Text('Buscar de nuevo'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
          ],
        );
      },
    );
  }

  Widget _contenido(AsyncSnapshot<List<EquipoBleVisto>> snapshot, bool buscando) {
    if (snapshot.hasError) return _aviso(_mensajeError(snapshot.error));

    final equipos = snapshot.data ?? const [];
    if (equipos.isEmpty) {
      return _aviso(buscando
          ? 'Buscando equipos...'
          : 'No se encontraron equipos. Revisá que estén encendidos y cerca.');
    }
    return ListView.separated(
      itemCount: equipos.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final equipo = equipos[i];
        final lugar = widget.usados[equipo.direccion];
        return ListTile(
          enabled: lugar == null,
          leading: const Icon(Icons.bluetooth),
          title: Text(equipo.nombre),
          subtitle: Text(
            lugar == null ? equipo.direccion : '${equipo.direccion}\nYa vinculado: $lugar',
          ),
          onTap: () => Navigator.pop(context, equipo),
        );
      },
    );
  }

  Widget _aviso(String texto) => Center(child: Text(texto, textAlign: TextAlign.center));
}
