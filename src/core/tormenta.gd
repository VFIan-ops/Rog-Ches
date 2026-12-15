class_name Tormenta
extends RefCounted

# =========================================================
#  TORMENTA: la muerte subita.
#  Desde la ronda 'ronda_inicio' el tablero se cierra por anillos, del borde
#  al centro. La primera ronda solo avisa (una ronda de gracia). Despues, cada
#  'rondas_por_anillo' rondas cae un anillo: lo que haya encima muere, el rey
#  tambien (nadie se salva ni se empuja hacia dentro), y la casilla queda
#  bloqueada. Se cuenta al empezar el turno de las blancas.
#
#  rondas_por_anillo = 3: con 2 el final es una picadora (ocho turnos del aviso
#  al tablero vacio); con 3 hay doce, con margen para replegarse y rematar.
# =========================================================

signal aviso(anillo: int)
signal anillo_caido(anillo: int, casillas: Array[Vector2i])

var ronda_inicio: int = 30
var rondas_por_anillo: int = 3

var activa: bool = false
var siguiente_anillo: int = 0
var _espera: int = 0


static func anillo_de(t: TableroEstado, c: Vector2i) -> int:
	return mini(mini(c.x, t.ancho - 1 - c.x), mini(c.y, t.alto - 1 - c.y))


static func ultimo_anillo(t: TableroEstado) -> int:
	return floori((mini(t.ancho, t.alto) - 1) / 2.0)


static func casillas_del_anillo(t: TableroEstado, anillo: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in t.alto:
		for x: int in t.ancho:
			if t.dentro(Vector2i(x, y)) and anillo_de(t, Vector2i(x, y)) == anillo:
				out.append(Vector2i(x, y))
	return out


# Llamar al empezar cada turno de blancas. Devuelve true si ha caido un anillo.
func al_empezar_ronda(t: TableroEstado, ronda: int) -> bool:
	if ronda < ronda_inicio or siguiente_anillo > ultimo_anillo(t):
		return false
	if not activa:
		activa = true
		aviso.emit(siguiente_anillo)
		return false
	_espera += 1
	if _espera < rondas_por_anillo:
		return false
	_espera = 0
	var casillas: Array[Vector2i] = casillas_del_anillo(t, siguiente_anillo)
	for c: Vector2i in casillas:
		t.quitar(c)
		t.bloquear(c)
	anillo_caido.emit(siguiente_anillo, casillas)
	siguiente_anillo += 1
	if siguiente_anillo <= ultimo_anillo(t):
		aviso.emit(siguiente_anillo)
	return true
