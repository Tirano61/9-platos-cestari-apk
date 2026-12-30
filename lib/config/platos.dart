/// Disposicion de los platos de la tolva: el plato 1 es el enganche y
/// los platos 2..9 son 4 juegos de celdas izq/der (J1 = 2/3 ... J4 = 8/9).
///
/// Es el maximo: los que se usan dependen de la cantidad de celdas elegida en
/// la configuracion (ver [platosDeCantidad] y ConfigController.platosActivos).
const int cantidadPlatos = 9;

/// Cantidad de celdas mas chica que se puede elegir.
const int minimoCeldas = 3;

/// Platos que se usan con [cantidad] celdas (minimoCeldas..cantidadPlatos). Las
/// impares llevan una celda sola en la lanza (plato 1); el resto va de a pares.
///
/// Cada plato conserva su numero: con 4 son 2..5, no 1..4. Asi no se mezclan
/// los puertos, los equipos, las capacidades ni el historial.
List<int> platosDeCantidad(int cantidad) => [
      if (cantidad.isOdd) 1,
      for (var n = 2; n <= cantidad ~/ 2 * 2 + 1; n++) n,
    ];

/// Plato izq de cada juego de [platos]; el der es el siguiente.
Iterable<int> platosIzq(Iterable<int> platos) => platos.where((n) => n.isEven);

/// Nombre de cada plato: el indice 0 es el plato 1.
const List<String> nombresPlatos = [
  'ENGANCHE',
  'J1 IZQ',
  'J1 DER',
  'J2 IZQ',
  'J2 DER',
  'J3 IZQ',
  'J3 DER',
  'J4 IZQ',
  'J4 DER',
];

/// Nombre del plato [plato] (1..cantidadPlatos).
String nombrePlato(int plato) => nombresPlatos[plato - 1];

/// Dibujo de la tolva vista desde arriba, con la lanza y el enganche arriba, y
/// donde va el campo de cada plato, en fracciones del ancho (x) y del alto (y).
class DibujoTolva {
  const DibujoTolva._(this.imagen, this.alto, this._yJuegos);

  /// El dibujo para [platos] (ver [platosDeCantidad]): cambia con los juegos.
  factory DibujoTolva.para(Iterable<int> platos) => switch (platosIzq(platos).length) {
        1 => _unJuego,
        2 => _dosJuegos,
        3 => _tresJuegos,
        _ => _cuatroJuegos,
      };

  // El de 1 juego es el de una tolva de un eje y el de 4, el de una de 3. Los
  // otros van sin ruedas: los juegos no siempre corresponden a los ejes.
  static const _unJuego = DibujoTolva._('assets/tolva_1_juego.png', 1692, [1233]);
  static const _dosJuegos = DibujoTolva._('assets/tolva_2_juegos.png', 2084, [1233, 1625]);
  static const _tresJuegos =
      DibujoTolva._('assets/tolva_3_juegos.png', 2476, [1233, 1625, 2017]);
  static const _cuatroJuegos = DibujoTolva._('assets/tolva.png', 2868, [1233, 1635, 2008, 2409]);

  final String imagen;

  /// Alto de [imagen] en px; el ancho es siempre [_ancho].
  final double alto;
  static const double _ancho = 1000;

  /// Altura en px de cada juego.
  final List<double> _yJuegos;

  /// Ancho / alto de [imagen].
  double get proporcion => _ancho / alto;

  /// Posicion del campo de [plato]. En el enganche y el lado izq el campo
  /// termina en x (queda a la izquierda); en el lado der empieza en x (queda a
  /// la derecha). En y queda centrado. Van al borde exterior, para no tapar el
  /// dibujo.
  ({double x, double y}) posicion(int plato) => plato == 1
      ? (x: 0.40, y: 344 / alto) // junto a la lanza
      : (x: esLadoDerecho(plato) ? 0.94 : 0.06, y: _yJuegos[plato ~/ 2 - 1] / alto);
}

/// true en los platos del lado derecho (3, 5, 7, 9).
bool esLadoDerecho(int plato) => plato > 1 && plato.isOdd;

/// Equipo BLE que trae al plato [plato]: el enganche va solo en el equipo 1 y
/// cada juego en uno (platos 2/3 = equipo 2, 4/5 = equipo 3...).
int equipoBle(int plato) => plato ~/ 2 + 1;

/// Canal del plato [plato] dentro de su equipo BLE: 1 = enganche o izq, 2 = der.
int canalBle(int plato) => esLadoDerecho(plato) ? 2 : 1;

/// Platos que trae el equipo BLE [equipo], por canal.
List<int> platosDelEquipo(int equipo) => [
      for (var n = 1; n <= cantidadPlatos; n++)
        if (equipoBle(n) == equipo) n,
    ];

/// Nombre del lugar del equipo BLE [equipo]: 'Enganche', 'Juego 1'...
String nombreEquipoBle(int equipo) => equipo == 1 ? 'Enganche' : 'Juego ${equipo - 1}';

/// Equipos BLE que hacen falta para [platos], en orden.
Set<int> equiposDe(Iterable<int> platos) => {for (final n in platos) equipoBle(n)};
