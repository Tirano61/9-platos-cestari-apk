import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:nueve_platos_cestari/Providers/calibracion_wifi.dart';
import 'package:nueve_platos_cestari/Theme/theme.dart';
import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:nueve_platos_cestari/config/theme.dart';
import 'package:nueve_platos_cestari/helpers/comandos_plato.dart';
import 'package:nueve_platos_cestari/models/calibracion/calibracion_ble_model.dart';
import 'package:nueve_platos_cestari/models/calibracion/calibracion_model.dart';

/// Un campo editable del formulario. [clave] es el parametro de `/save`.
class _Campo {
  const _Campo(this.clave, this.etiqueta, {required this.decimal, required this.valor, this.min, this.max});

  final String clave;
  final String etiqueta;
  final bool decimal;
  final num? Function(CalibracionModel c) valor;

  /// Rango documentado, solo por BLE.
  final num? min;
  final num? max;
}

/// Los 10 campos que se envian, en el orden de `/save`.
final _campos = <_Campo>[
  _Campo('celdas', 'Total de celdas', decimal: false, valor: (c) => c.totalCelda),
  _Campo('sensibilidad', 'Sensibilidad', decimal: false, valor: (c) => c.sensibilidad),
  _Campo('division', 'División', decimal: true, valor: (c) => c.division),
  _Campo('conversiones', 'Conversiones', decimal: false, valor: (c) => c.conversiones),
  _Campo('recortes', 'Recortes', decimal: false, valor: (c) => c.recortes),
  _Campo('ventanam', 'Ventana móvil', decimal: false, valor: (c) => c.ventanaMovil),
  _Campo('gkfiltro', 'Kg filtro', decimal: false, valor: (c) => c.kgFiltro),
  _Campo('correccion', 'Corrección', decimal: true, valor: (c) => c.correccion),
  _Campo('tiempoestable', 'Tiempo estable', decimal: false, valor: (c) => c.tiempoEstable),
  _Campo('resethold', 'Kg reset hold', decimal: true, valor: (c) => c.kgResetHold),
];

/// Los 9 campos por BLE, en el orden de la trama y con los rangos de
/// docs/protocolo_ble.md.
final _camposBle = <_Campo>[
  _Campo(_capacidad, 'Capacidad máxima', decimal: false, min: 1, max: 999999, valor: (c) => c.capacidadMaxima?.toInt()),
  _Campo('celdas', 'Total de celdas', decimal: false, min: 1, max: 999999, valor: (c) => c.totalCelda),
  _Campo('sensibilidad', 'Sensibilidad', decimal: false, min: 500, max: 5000, valor: (c) => c.sensibilidad),
  _Campo('division', 'División', decimal: true, min: 0.01, max: 999.9, valor: (c) => c.division),
  _Campo('ventanam', 'Ventana móvil', decimal: false, min: 1, max: 30, valor: (c) => c.ventanaMovil),
  // El maximo es la capacidad maxima del formulario.
  _Campo(_kgFiltro, 'Kg filtro', decimal: true, min: 1, max: 999999, valor: (c) => c.kgFiltro),
  _Campo('conversiones', 'Conversiones', decimal: false, min: 1, max: 80, valor: (c) => c.conversiones),
  _Campo('recortes', 'Recortes', decimal: false, min: 1, max: 40, valor: (c) => c.recortes),
  _Campo('tiempoestable', 'Tiempo estable', decimal: false, min: 100, max: 5000, valor: (c) => c.tiempoEstable),
];

const _capacidad = 'capacidad_maxima';
const _kgFiltro = 'gkfiltro';

/// Calibracion de un plato (ruta 'calibracion', el numero de plato va en los
/// `arguments`): lee la calibracion del indicador, deja editarla y la envia.
/// Con [bluetooth] va por BLE, con otros campos.
/// Los tests inyectan [servicio], [ipPlato], [leerBle] y [enviarBle].
class CalibracionPage extends StatefulWidget {
  const CalibracionPage({
    super.key,
    required this.plato,
    this.bluetooth = false,
    this.servicio,
    this.ipPlato,
    this.leerBle,
    this.enviarBle,
  });

  final int plato;
  final bool bluetooth;
  final CalibracionWifi? servicio;

  /// IP del plato o null si todavia no mando datos. Por defecto
  /// [ComandosPlato.ipPlato].
  final String? Function(int plato)? ipPlato;

  /// Por defecto [ComandosPlato.leerCalibracionBle].
  final Future<CalibracionModel?> Function(int plato)? leerBle;

  /// Por defecto [ComandosPlato.enviarCalibracionBle].
  final Future<EnvioCalibracionBle> Function(int plato, CalibracionModel calibracion)? enviarBle;

  @override
  State<CalibracionPage> createState() => _CalibracionPageState();
}

class _CalibracionPageState extends State<CalibracionPage> {
  late final CalibracionWifi _servicio = widget.servicio ?? CalibracionWifi();
  late final _camposPlato = widget.bluetooth ? _camposBle : _campos;
  late final _controllers = {for (final campo in _camposPlato) campo.clave: TextEditingController()};
  final _capacidadMaxima = TextEditingController();

  String? _ip;
  CalibracionModel? _leida;
  bool _cargando = true;
  bool _errorLectura = false;
  bool _enviando = false;
  Set<String> _invalidos = {};

  @override
  void initState() {
    super.initState();
    _leer();
  }

  @override
  void dispose() {
    // El servicio inyectado lo cierra quien lo creo.
    if (widget.servicio == null) _servicio.cerrar();
    for (final c in _controllers.values) {
      c.dispose();
    }
    _capacidadMaxima.dispose();
    super.dispose();
  }

  /// Por WiFi hace falta la IP; por Bluetooth no.
  bool get _sinIp => !widget.bluetooth && _ip == null;

  Future<void> _leer() async {
    final ip = widget.bluetooth ? null : (widget.ipPlato ?? ComandosPlato.ipPlato)(widget.plato);
    setState(() {
      _ip = ip;
      _cargando = !_sinIp;
      _errorLectura = false;
    });
    if (_sinIp) return;

    final calibracion = widget.bluetooth
        ? await (widget.leerBle ?? ComandosPlato.leerCalibracionBle)(widget.plato)
        : await _servicio.leer(ip!);
    if (!mounted) return;
    setState(() {
      _cargando = false;
      _errorLectura = calibracion == null;
      if (calibracion == null) return;
      _leida = calibracion;
      _invalidos = {};
      for (final campo in _camposPlato) {
        _controllers[campo.clave]!.text = _texto(campo.valor(calibracion));
      }
      _capacidadMaxima.text = _texto(calibracion.capacidadMaxima);
    });
  }

  /// Un campo que el firmware no mando queda vacio.
  String _texto(num? valor) => valor == null ? '' : '$valor';

  /// Acepta la coma como separador decimal.
  String _normalizar(String valor) => valor.trim().replaceAll(',', '.');

  num? _valor(_Campo campo) {
    final texto = _normalizar(_controllers[campo.clave]!.text);
    final valor = campo.decimal ? double.tryParse(texto) : int.tryParse(texto);
    if (valor == null || !valor.isFinite) return null;

    final (min, max) = _rango(campo);
    if (min == null || max == null) return valor;
    if (valor < min || valor > max) return null;
    // La trama BLE lleva 2 decimales: con mas se guardaria otro valor.
    return double.parse(valor.toStringAsFixed(2)) == valor ? valor : null;
  }

  (num?, num?) _rango(_Campo campo) {
    if (!widget.bluetooth || campo.clave != _kgFiltro) return (campo.min, campo.max);
    final capacidad = int.tryParse(_controllers[_capacidad]!.text);
    return (campo.min, capacidad != null && capacidad < campo.max! ? capacidad : campo.max);
  }

  String _textoInvalido(_Campo campo) {
    final (min, max) = _rango(campo);
    if (min == null || max == null) return 'Valor inválido';
    return 'Entre $min y $max${campo.decimal ? ', con 2 decimales como máximo' : ''}';
  }

  /// El modelo con lo que hay en el formulario. null (y los campos vacios o
  /// invalidos marcados) si falta alguno.
  CalibracionModel? _calibracionEditada() {
    final valores = {for (final campo in _camposPlato) campo.clave: _valor(campo)};
    setState(() => _invalidos = {
          for (final e in valores.entries)
            if (e.value == null) e.key,
        });
    if (_invalidos.isNotEmpty) return null;

    return CalibracionModel(
      firmware: _leida!.firmware,
      totalCelda: valores['celdas'] as int?,
      sensibilidad: valores['sensibilidad'] as int?,
      division: valores['division'] as double?,
      conversiones: valores['conversiones'] as int?,
      recortes: valores['recortes'] as int?,
      ventanaMovil: valores['ventanam'] as int?,
      kgFiltro: valores[_kgFiltro],
      correccion: valores['correccion'] as double?,
      tiempoEstable: valores['tiempoestable'] as int?,
      kgResetHold: valores['resethold'] as double?,
      capacidadMaxima: widget.bluetooth ? valores[_capacidad]?.toDouble() : _leida!.capacidadMaxima,
    );
  }

  Future<void> _enviar() async {
    FocusScope.of(context).unfocus();

    final calibracion = _calibracionEditada();
    if (calibracion == null) {
      final etiquetas = [
        for (final campo in _camposPlato)
          if (_invalidos.contains(campo.clave)) campo.etiqueta,
      ];
      _aviso('Revisá los campos: ${etiquetas.join(', ')}.', error: true);
      return;
    }
    if (!await _confirmarEnvio()) return;

    setState(() => _enviando = true);
    final (texto, error) =
        widget.bluetooth ? await _enviarBle(calibracion) : await _enviarWifi(calibracion);
    if (!mounted) return;
    setState(() => _enviando = false);
    _aviso(texto, error: error);

    // Con exito o con error, se muestra lo que realmente quedo en el equipo.
    await _leer();
  }

  /// El aviso para el usuario y si es un error.
  Future<(String, bool)> _enviarWifi(CalibracionModel calibracion) async =>
      await _servicio.enviar(_ip!, calibracion)
          ? ('Calibración enviada. El indicador se reinicia.', false)
          : ('No se pudo enviar la calibración.', true);

  Future<(String, bool)> _enviarBle(CalibracionModel calibracion) async {
    final enviar = widget.enviarBle ?? ComandosPlato.enviarCalibracionBle;
    return switch (await enviar(widget.plato, calibracion)) {
      EnvioCalibracionBle.guardada => ('Calibración guardada en ${nombrePlato(widget.plato)}.', false),
      EnvioCalibracionBle.noEnviada =>
        ('No se pudo enviar la calibración. Revisá que la celda esté conectada.', true),
      EnvioCalibracionBle.distinta =>
        ('El equipo no guardó los valores enviados. Revisá los que quedaron.', true),
      EnvioCalibracionBle.sinComprobar =>
        ('Se envió, pero no se pudo comprobar si se guardó.', true),
    };
  }

  Future<bool> _confirmarEnvio() async {
    final enviar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enviar calibración'),
        content: Text(
          'Se va a guardar la calibración en ${nombrePlato(widget.plato)}.'
          '${widget.bluetooth ? '' : '\nEl indicador se va a reiniciar.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    return enviar ?? false;
  }

  void _aviso(String texto, {required bool error}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: error ? ThemePlatos.errorColor : ThemePlatos.positiveColor,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Calibración ${nombrePlato(widget.plato)}'),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!_sinIp) _encabezado(),
            Expanded(child: _contenido()),
          ],
        ),
      ),
    );
  }

  Widget _encabezado() {
    final firmware = switch (_leida?.firmware) {
      FirmwareCalibracion.clasico => ' · Firmware clásico',
      FirmwareCalibracion.esp32 => ' · Firmware ESP32',
      FirmwareCalibracion.ble || null => '',
    };
    return Container(
      width: double.infinity,
      color: ThemeApp.colorTarjetaPesaadas,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        widget.bluetooth ? 'Bluetooth' : 'IP: $_ip$firmware',
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w600, color: ThemeApp.colorTituloPlatos),
      ),
    );
  }

  Widget _contenido() {
    if (_sinIp) {
      return _mensaje(
        icono: Icons.wifi_off,
        texto: 'El plato todavía no mandó datos: no se conoce su IP.',
        boton: 'Reintentar',
      );
    }
    if (_cargando) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Leyendo la calibración...'),
          ],
        ),
      );
    }
    if (_errorLectura) {
      return _mensaje(
        icono: Icons.error_outline,
        texto: widget.bluetooth
            ? 'No se pudo leer la calibración. Revisá que la celda esté conectada.'
            : 'No se pudo leer la calibración del plato.',
        boton: 'Leer de nuevo',
      );
    }
    return _formulario();
  }

  Widget _mensaje({required IconData icono, required String texto, required String boton}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 48, color: ThemePlatos.errorColor),
            const SizedBox(height: 12),
            Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _leer,
              icon: const Icon(Icons.refresh),
              label: Text(boton),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formulario() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final campo in _camposPlato) ...[
                _campoEditable(campo),
                const SizedBox(height: 12),
              ],
              // Por BLE es un campo mas.
              if (!widget.bluetooth)
                TextField(
                  key: const ValueKey('campo_capacidad_maxima'),
                  controller: _capacidadMaxima,
                  readOnly: true,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                    filled: true,
                    fillColor: ThemeApp.colorTarjetaPesaadas,
                    labelText: 'Capacidad máxima (solo lectura)',
                  ),
                ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _enviando ? null : _enviar,
                icon: _enviando
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send),
                label: const Text('Enviar calibración'),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _enviando ? null : _leer,
                icon: const Icon(Icons.refresh),
                label: const Text('Leer de nuevo'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _campoEditable(_Campo campo) {
    final invalido = _invalidos.contains(campo.clave);
    return TextField(
      key: ValueKey('campo_${campo.clave}'),
      controller: _controllers[campo.clave],
      enabled: !_enviando,
      maxLength: 12,
      keyboardType: TextInputType.numberWithOptions(decimal: campo.decimal),
      inputFormatters: [
        campo.decimal
            ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
            : FilteringTextInputFormatter.digitsOnly,
      ],
      onChanged: (_) {
        if (invalido) setState(() => _invalidos = {..._invalidos}..remove(campo.clave));
      },
      decoration: InputDecoration(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        counterText: '',
        labelText: campo.etiqueta,
        errorText: invalido ? _textoInvalido(campo) : null,
        errorStyle: TextStyle(color: ThemePlatos.errorColor),
      ),
    );
  }
}
