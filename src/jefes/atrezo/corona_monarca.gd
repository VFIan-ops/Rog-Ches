class_name CoronaMonarca
extends AtrezoJefe

# =========================================================
#  LA CORONA DEL MONARCA: al empezar el combate se enciende y de ella salen
#  tres destellos, uno a cada gambit que lleva, que quedan sellados.
# =========================================================

const SHADER := preload("res://src/jefes/shaders/corona_monarca.gdshader")
const ORO := Color("e6ad48")
const CLARO := Color("fff0b2")
const AZUL := Color("669af0")
const CENTRO := Vector2(739, 98)
const LADO_MESA := 74.0
const SALIDA := 0.12
const INTERVALO := 0.28
const VUELO := 0.26

# Los centros de sus ranuras, en la pantalla.
var destinos: Array[Vector2] = []


func _preparar() -> void:
	_con_shader(SHADER)
	position = Vector2.ZERO
	scale = Vector2.ONE
	dibujo.scale = Vector2.ONE * LADO_MESA / LADO
	dibujo.position = CENTRO - Vector2.ONE * LADO_MESA / 2.0
	for y: float in Disposicion.GAMBITS_Y:
		destinos.append(Vector2(Disposicion.GAMBITS_X[Bando.NEGRAS], y))


func _empezar(_casilla: Vector2i) -> void:
	Sonido.efecto("coronar", "", 0.63)


func _animar() -> void:
	_parametro("golpe", sin(_edad * TAU * 5.2) * exp(-_edad * 10.0))
	_parametro("pulso", _pulso(0.0, 0.12, 0.7, 1.42))
	_parametro("barrido", clampf(_edad / 0.63, 0.0, 1.0))


func _draw() -> void:
	if not animando():
		return
	for i: int in destinos.size():
		var desde: float = _edad - (SALIDA + i * INTERVALO)
		var vuelo: float = VUELO + i * 0.07
		if desde >= vuelo:
			_sello(destinos[i], desde - vuelo, i == destinos.size() - 1)
		elif desde >= 0.0:
			_rastro(destinos[i], desde / vuelo, i)


func _rastro(destino: Vector2, avance: float, i: int) -> void:
	var de: Vector2 = CENTRO + Vector2(0, 9)
	var lado: float = -1.0 if i == 1 else 1.0
	var puntos := PackedVector2Array()
	for k: int in 12:
		var t: float = lerpf(maxf(0.0, avance - 0.34), avance, float(k) / 11.0)
		puntos.append(de.bezier_interpolate(de + Vector2(lado * 42, 18), destino + Vector2(lado * 43, -30 - i * 27), destino, t).round())
	draw_polyline(puntos, Color(AZUL, 0.34), 5.0)
	draw_polyline(puntos, ORO, 2.0)
	var p: Vector2 = puntos[-1]
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -4), p + Vector2(3, 0), p + Vector2(0, 4), p + Vector2(-3, 0)]), CLARO)


func _sello(centro: Vector2, edad: float, ultimo: bool) -> void:
	var fin: float = 0.54 if ultimo else 0.40
	if edad >= fin:
		return
	var brillo: float = 1.0 - smoothstep(0.10, fin, edad)
	var radio: float = lerpf(22, 31, smoothstep(0.0, 0.16, edad))
	_hexagono(centro, radio, Color(ORO, brillo), 2.0)
	if ultimo:
		_hexagono(centro, radio + 5.0, Color(AZUL, brillo * 0.82), 1.0)
	for i: int in 6:
		var p: Vector2 = centro + Vector2.from_angle(i * TAU / 6.0 - PI / 2.0) * (radio + 42.0 * edad)
		draw_rect(Rect2(p.round() - Vector2.ONE, Vector2(3, 3)), Color(CLARO, brillo))


func _hexagono(centro: Vector2, radio: float, color: Color, grosor: float) -> void:
	var puntos := PackedVector2Array()
	for i: int in 7:
		puntos.append((centro + Vector2.from_angle(i * TAU / 6.0 - PI / 2.0) * radio).round())
	draw_polyline(puntos, color, grosor)
