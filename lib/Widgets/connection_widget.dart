


import 'package:flutter/material.dart';

class ConnectionWidget extends StatelessWidget {
  const ConnectionWidget({
    super.key,
    required this.connection,
    this.colorConectado = Colors.green,
    this.bluetooth = false,
  });
  final bool connection;
  /// Color del icono con conexion (sobre fondos verdes conviene uno mas claro).
  final Color colorConectado;
  /// Icono de Bluetooth en lugar del de WiFi.
  final bool bluetooth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 16,
      height: 16,
      child: Icon(bluetooth ? Icons.bluetooth : Icons.wifi, color: connection ? colorConectado : Colors.red, size: 12,)
    );
  }
}
