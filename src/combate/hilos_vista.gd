class_name HilosVista
extends Node2D

# =========================================================
#  LOS HILOS DEL MARIONETISTA (dentro de TableroVista, encima de las piezas).
#  Pixel a pixel, en violeta:
#   - abajo a la izquierda de cada marionetista, 3 carretes: tantos
#     encendidos como turnos de carga lleva (Pieza.hilos). Con los 3, una
#     chispa salta a su lado: los hilos estan listos
#   - con el marionetista elegido y cargado, un hilo que cuelga hasta cada
#     pieza rival que puede mover, con esquinas alrededor; elegida la
#     marioneta, solo queda el suyo, tenso
#   - al usarlos, un tiron: el hilo tenso y brillante sigue a la marioneta
#     hasta donde va y se apaga
#  Por el hilo corre una luz, para que se vea vivo.
# =========================================================

const VIOLETA := Color("a477ca")
const VIOLETA_CLARO := Color("f0daff")
const SOMBRA := Color("281934")
const CARRETE := [".xxx.", "xlllx", ".xbx.", ".xbx.", "xbbbx", ".xxx."]
const CHISPA := ["..l..", "..l..", "llbll", "..l..", "..l.."]
const PX := 2.0
const TIRON := 0.54

var vista: TableroVista
var _t: float = 0.0
var _carrete: Texture2D
var _chispa: Texture2D
var _tirones: Array = []          # [desde (casilla), marioneta (Pieza), vida]
var _ultima: Array = []           # el ultimo movimiento: [desde, hasta]


func _ready() -> void:
	_carrete = Pixeles.sello(CARRETE, {"x": SOMBRA, "b": VIOLETA, "l": VIOLETA_CLARO})
	_chispa = Pixeles.sello(CHISPA, {"b": VIOLETA, "l": VIOLETA_CLARO})


func montar(c: Combate) -> void:
	_tirones.clear()
	c.tablero.pieza_movida.connect(func(desde: Vector2i, hasta: Vector2i) -> void: _ultima = [desde, hasta])
	c.accion_hecha.connect(_al_accion)


# La marioneta ya se ha movido: el tiron va a donde esta ahora.
func _al_accion(desde: Vector2i, objetivo: Vector2i, tipo: String) -> void:
	if tipo != Habilidades.HILOS or _ultima.is_empty() or _ultima[0] != objetivo:
		return
	var marioneta: Pieza = vista.combate.tablero.pieza_en(_ultima[1])
	if marioneta != null:
		_tirones.append([desde, marioneta, TIRON])


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	_t += delta
	for ti: Array in _tirones:
		ti[2] -= delta
	_tirones = _tirones.filter(func(ti: Array) -> bool: return float(ti[2]) > 0.0)
	queue_redraw()


func _centro(c: Vector2i) -> Vector2:
	return vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0


func _draw() -> void:
	if vista == null or vista.combate == null:
		return
	var t: TableroEstado = vista.combate.tablero
	var lado: float = TableroVista.LADO
	var fotograma: int = floori(_t * 14.0)
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for c: Vector2i in t.casillas_de(b):
			var p: Pieza = t.pieza_en(c)
			if p.tipo != "marionetista" or vista.oculta(c):
				continue
			_carretes(_centro(c), p.hilos)
			if p.hilos >= Habilidades.HILOS_CARGA:
				var signo: int = 1 if posmod(fotograma, 16) < 8 else -1
				var alto: float = -lado * 0.37 - (posmod(fotograma, 8) / 3.0) * PX
				Pixeles.estampar(self, _chispa, _centro(c) + Vector2(signo * lado * 0.22, alto), PX)
	for ti: Array in _tirones:
		var vida: float = clampf(float(ti[2]) / TIRON, 0.0, 1.0)
		var donde: Vector2i = t.casilla_de(ti[1])
		if donde == TableroVista.SIN_CASILLA:
			continue
		var s: Sprite2D = vista.sprite_en(donde)
		var fin: Vector2 = (s.position if s != null else _centro(donde) + Vector2(0, lado * 0.45)) - Vector2(0, lado * 0.72)
		_hilo(_centro(ti[0]) - Vector2(0, lado * 0.42), fin, true, fotograma, minf(1.0, vida * 2.8))
		if vida > 0.63:
			Pixeles.estampar(self, _chispa, fin, PX)
	# el marionetista elegido: a quien puede mover
	var marioneta: Vector2i = vista.marioneta()
	var origen: Vector2 = _centro(vista.seleccion) - Vector2(0, lado * 0.42)
	for c: Vector2i in vista.objetivos(Habilidades.HILOS):
		if marioneta != TableroVista.SIN_CASILLA and c != marioneta:
			continue
		var tenso: bool = c == marioneta
		_hilo(origen, _centro(c) - Vector2(0, lado * 0.3), tenso, fotograma)
		Pixeles.esquinas(self, _centro(c), lado * Vector2(0.34, 0.37), PX, SOMBRA, VIOLETA_CLARO if tenso else VIOLETA)


# Un hilo que cuelga (en curva) o tenso (recto y mas brillante), con su
# sombra y una luz que lo recorre.
func _hilo(a: Vector2, b: Vector2, tenso: bool, fotograma: int, alfa: float = 1.0) -> void:
	var caida: float = 0.0 if tenso else TableroVista.LADO * (0.16 + 0.04 * sin(float(fotograma) * 0.38))
	var pts: Array[Vector2i] = []
	var previo: Vector2 = a
	for i: int in range(1, 9):
		var f: float = float(i) / 8.0
		var sig: Vector2 = a.lerp(b, f) + Vector2(0, sin(f * PI) * caida)
		var tramo: Array[Vector2i] = Pixeles.recta(previo, sig, PX)
		if i > 1:
			tramo.pop_front()
		pts.append_array(tramo)
		previo = sig
	for punto: Vector2i in pts:
		draw_rect(Rect2(Vector2(punto + Vector2i(1, 0)) * PX, Vector2.ONE * PX), Color(SOMBRA, alfa * 0.8))
	for i: int in pts.size():
		var luz: bool = posmod(i - fotograma * 2, 22) < 4
		draw_rect(Rect2(Vector2(pts[i]) * PX, Vector2.ONE * PX), Color(VIOLETA_CLARO if luz or tenso else VIOLETA, alfa))
		if tenso and i % 2 == 0:
			draw_rect(Rect2(Vector2(pts[i] + Vector2i(-1, 0)) * PX, Vector2.ONE * PX), Color(VIOLETA, alfa * 0.72))


func _carretes(centro: Vector2, carga: int) -> void:
	var base: Vector2 = centro + Vector2(-TableroVista.LADO * 0.36, TableroVista.LADO * 0.37)
	for i: int in Habilidades.HILOS_CARGA:
		var tono: Color = Color.WHITE if i < carga else Color(0.58, 0.52, 0.63, 0.68)
		Pixeles.estampar(self, _carrete, base + Vector2(i * 4.0 * PX, 0.0), PX, tono)
