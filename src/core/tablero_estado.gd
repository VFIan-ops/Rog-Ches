class_name TableroEstado
extends RefCounted

# =========================================================
#  Estado del tablero SIN nodos.
#  Las reglas trabajan sobre esto y la vista solo lo dibuja. Asi se puede
#  probar en headless (en el proyecto viejo montar Partida.tscn sin ventana
#  daba segfault) y el servidor 1 contra 1 podra arbitrar con el mismo codigo.
# =========================================================

signal pieza_movida(desde: Vector2i, hasta: Vector2i)

var ancho: int
var alto: int
# casilla -> datos de la pieza ({"tipo": "PEON", "bando": "blancas", ...})
var _piezas: Dictionary = {}


func _init(p_ancho: int = 8, p_alto: int = 8) -> void:
	ancho = p_ancho
	alto = p_alto


func dentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < ancho and c.y < alto


func pieza_en(c: Vector2i) -> Dictionary:
	return _piezas.get(c, {})


func poner(c: Vector2i, pieza: Dictionary) -> void:
	assert(dentro(c), "casilla fuera del tablero: %s" % c)
	_piezas[c] = pieza


func mover(desde: Vector2i, hasta: Vector2i) -> void:
	var p: Dictionary = _piezas.get(desde, {})
	assert(not p.is_empty(), "no hay pieza en %s" % desde)
	_piezas.erase(desde)
	_piezas[hasta] = p
	pieza_movida.emit(desde, hasta)
