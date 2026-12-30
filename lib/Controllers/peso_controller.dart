
import 'dart:async';
import 'package:nueve_platos_cestari/Controllers/config_controller.dart';
import 'package:nueve_platos_cestari/config/platos.dart';
import 'package:nueve_platos_cestari/data/ble/fuente_ble.dart';
import 'package:nueve_platos_cestari/data/fuente_configurada.dart';
import 'package:nueve_platos_cestari/data/udp/fuente_udp.dart';
import 'package:nueve_platos_cestari/domain/entities/registro_max_min.dart';
import 'package:nueve_platos_cestari/domain/entities/scale_reading.dart';
import 'package:nueve_platos_cestari/domain/ports/fuente_peso.dart';
import 'package:nueve_platos_cestari/models/recibir_peso_model.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';


/// Peso de un plato (1..N): estado para la UI, desconexion y registro de max /
/// min. Las lecturas llegan de una [FuentePeso].
///
/// Se registra con `Get.put(PesoController(plato: n), tag: 'plato$n')`
/// y se busca con `Get.find<PesoController>(tag: 'plato$n')`.
class PesoController extends GetxController{

  /// [fuente] por defecto es la configurada: WiFi UDP en el puerto del plato o
  /// BLE con su equipo. Los tests pasan la suya.
  PesoController({required this.plato, FuentePeso? fuente})
      : _fuente = fuente ?? _fuenteConfigurada(plato);

  static FuentePeso _fuenteConfigurada(int plato) {
    ConfigController config() => Get.find<ConfigController>();
    return FuenteConfigurada(
      tipo: () => config().tipoConexion.value,
      udp: FuenteUdp(
        plato: plato,
        puerto: () => config().puerto(plato).value,
      ),
      ble: FuenteBle(
        plato: plato,
        direccion: () => config().vinculadoBle(equipoBle(plato))?.direccion,
      ),
    );
  }

  final int plato;
  final FuentePeso _fuente;
  final RecibirPesoModel pesoModel = RecibirPesoModel();

  /// Empieza a recibir, o vuelve a empezar si cambio la configuracion.
  Future<void> recibirPeso() {
    _recibiendo = true;
    return _fuente.iniciar(_aplicarLectura);
  }

  /// Corta la conexion y olvida el ultimo peso (la celda no se usa con la
  /// cantidad elegida). No se reconecta hasta el proximo [recibirPeso].
  Future<void> dejarDeRecibir() {
    _recibiendo = false;
    estadoConexion = false;
    contador = 0;
    pesoModel.reiniciar();
    return _fuente.detener();
  }

  bool _recibiendo = false;

  void _aplicarLectura(ScaleReading lectura) {
    // Una lectura que ya venia en camino cuando se dejo de recibir.
    if (!_recibiendo) return;
    pesoModel.setPeso = lectura.peso;
    pesoModel.setEstable = lectura.estable;
    pesoModel.setTension = lectura.tension;
    pesoModel.setAdreess = lectura.sourceId;
    pesoModel.setConexion = true;
    registrarLectura(lectura.peso);

    estadoConexion = true;
    contador = 0;
  }

  // Maximo y minimo de la maniobra en curso (lo usa EnsayoController).
  bool registrando = false;
  RegistroMaxMin registro = RegistroMaxMin();

  // Estado del registro para la UI: pesos con 2 decimales ('' sin datos).
  final maximo = ''.obs;
  final minimo = ''.obs;
  final lecturas = 0.obs;

  /// Empieza un registro nuevo de maximo y minimo.
  void iniciarRegistro() {
    // Un objeto nuevo, asi el que devolvio detenerRegistro no cambia.
    registro = RegistroMaxMin();
    registrando = true;
    _actualizarRxRegistro();
  }

  /// Corta el registro y lo devuelve. El estado Rx queda con los ultimos valores.
  RegistroMaxMin detenerRegistro() {
    registrando = false;
    return registro;
  }

  /// Corta el registro y lo vacia (maniobra descartada): la UI deja de
  /// mostrar su max / min.
  void limpiarRegistro() {
    registrando = false;
    registro = RegistroMaxMin();
    _actualizarRxRegistro();
  }

  /// Suma [peso] al registro si se esta registrando. Se llama con cada
  /// lectura, no solo con las que llega a dibujar la pantalla. Un peso invalido se
  /// saltea.
  @visibleForTesting
  void registrarLectura(String peso) {
    if (!registrando) return;
    final valor = double.tryParse(peso);
    if (valor == null) return;
    registro.registrar(valor);
    _actualizarRxRegistro();
  }

  void _actualizarRxRegistro() {
    maximo.value = registro.hayDatos ? registro.maximo.toStringAsFixed(2) : '';
    minimo.value = registro.hayDatos ? registro.minimo.toStringAsFixed(2) : '';
    lecturas.value = registro.lecturas;
  }

  int contador = 0;
  bool estadoConexion = false;
  bool _isReconnecting = false;
  Timer? timerDato;

  Future<void> _tryReconnect() async {
    if (_isReconnecting || !_recibiendo) return;
    // La fuente sigue lista: el plato esta apagado, no hay que reconectar.
    if (!_fuente.necesitaReconexion) return;

    _isReconnecting = true;
    try {
      await recibirPeso();
    } finally {
      _isReconnecting = false;
      // Los 5 s sin datos se cuentan desde que termina el intento.
      contador = 0;
    }
  }

  void startTimerDatoRecibido() {
    const oneSecPeso = Duration(milliseconds: 1000);
    timerDato?.cancel();
    timerDato = Timer.periodic(oneSecPeso, (timerPeso) async{
      if( contador < 5 ){
        contador ++;
      }
      if( contador == 5 ){
        if(estadoConexion){
          estadoConexion = false;
          pesoModel.setConexion = false;
          contador = 0;
        } else {
          contador = 0;
          await _tryReconnect();
        }
      }
    });
  }

  @override
  void onInit() {
    super.onInit();
    startTimerDatoRecibido();
  }

  @override
  void onClose() {
    timerDato?.cancel();
    _fuente.detener();
    super.onClose();
  }

}
