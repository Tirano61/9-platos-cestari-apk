/// Disposicion de los platos de la tolva: el plato 1 es el enganche y
/// los platos 2..9 son 4 juegos de celdas izq/der (J1 = 2/3 ... J4 = 8/9).
///
/// Es el maximo: los que se usan dependen de la cantidad de celdas elegida en
/// la configuracion (ver [platosDeCantidad] y ConfigController.platosActivos).
const int cantidadPlatos = 9;

/// Cantidad de celdas mas chica que se puede elegir.
const int minimoCeldas = 4;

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

/// Dibujo de la tolva vista desde arriba, con la lanza y el enganche arriba.
const String imagenTolva = 'assets/tolva.png';

/// Ancho / alto de [imagenTolva] (1000 x 2868 px).
const double proporcionTolva = 1000 / 2868;

/// Donde va el campo de cada plato sobre [imagenTolva], en fracciones del
/// ancho (x) y del alto (y) de la imagen. El indice 0 es el plato 1.
///
/// En el enganche y el lado izq el campo termina en x (queda a la izquierda);
/// en el lado der empieza en x (queda a la derecha). En y queda centrado.
/// Los izq/der van al borde exterior de las ruedas, asi el campo no tapa el
/// dibujo. Se ajustan viendolas en el telefono.
const List<({double x, double y})> posicionesCeldas = [
  (x: 0.40, y: 0.12), // ENGANCHE, junto a la lanza
  (x: 0.06, y: 0.43), (x: 0.94, y: 0.43), // J1
  (x: 0.06, y: 0.57), (x: 0.94, y: 0.57), // J2
  (x: 0.06, y: 0.70), (x: 0.94, y: 0.70), // J3
  (x: 0.06, y: 0.84), (x: 0.94, y: 0.84), // J4
];

/// Posicion del campo del plato [plato] (1..cantidadPlatos) sobre [imagenTolva].
({double x, double y}) posicionCelda(int plato) => posicionesCeldas[plato - 1];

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

/// Cantidad de equipos BLE que hacen falta para todos los platos.
final int cantidadEquiposBle = equipoBle(cantidadPlatos);
