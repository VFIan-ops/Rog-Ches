class_name Disposicion
extends RefCounted

# =========================================================
#  DONDE VA CADA COSA en la pantalla de combate (1152x640). Lo comparten la
#  escena, el HUD, la tienda, la ficha, el inventario y el tutorial.
#
#  Arriba, la barra de lado a lado. A la izquierda, el tablero con su marco
#  y, debajo, la pestana del inventario. A la derecha, la tienda, la ficha y
#  PASAR TURNO en la esquina. Los gambits van en la mesa, en columna: los
#  tuyos a la izquierda del tablero y los del rival entre el tablero y la
#  tienda. Arriba a la izquierda, los reyes (partida libre) o el rival (run);
#  abajo a la izquierda, el terreno y el tablero (partida libre).
# =========================================================

const PANTALLA := Vector2(1152, 640)
const BARRA := Rect2(6, 5, 1140, 42)
# Las casillas de un tablero de 8x8. Uno de otra medida se centra aqui.
const TABLERO := Rect2(165, 89, 480, 480)
const TIENDA := Rect2(814, 54, 326, 258)
const FICHA := Rect2(818, 318, 322, 266)
const PASAR := Rect2(940, 596, 200, 36)
# Las cartas que no caben: a la derecha del tablero, bajo los gambits rivales.
const BANDEJA := Rect2(670, 466, 142, 130)
# La pestana del inventario y, abierto, su cajon: mas ancho, la tapa y llega
# justo hasta la ultima fila de casillas.
const PESTANA := Rect2(150, 600, 500, 34)
const CAJON := Rect2(50, 570, 692, 64)
const INFO := Rect2(8, 54, 116, 116)
# Abajo a la izquierda, el terreno y el tablero (partida libre).
const CAMPO := Rect2(8, 464, 116, 110)
# Centro de cada columna de gambits y del hueco de cada ranura, en el centro
# de un tablon de la mesa: con dos huecos van en los dos de abajo; con tres
# (el Soberano), en los tres.
const GAMBITS_X := {"blancas": 70.0, "negras": 739.0}
const GAMBITS_Y: Array[float] = [180.0, 300.0, 424.0]
# Donde nace el surco de tus gambits: el borde de dentro de la mesa.
const SURCO_DESDE_X := 10.0


# Donde van las casillas de un tablero de ancho x alto.
static func tablero(tam: Vector2) -> Rect2:
	return Rect2((TABLERO.get_center() - tam / 2.0).round(), tam)
