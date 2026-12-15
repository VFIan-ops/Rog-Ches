class_name FxVeneno
extends Node2D

# =========================================================
#  AL ENVENENAR: una gota verde cae sobre la pieza, se aplasta a sus pies en
#  un charco, le salen vetas como raices y suben burbujas. Pixel art en una
#  rejilla de LADO/48, centrado en la casilla.
# =========================================================

const CONTACTO := 0.21
const DURACION := 0.92
const SOMBRA := Color("172717")
const VERDE := Color("80bf39")
const LUZ := Color("dbf58a")
const VETAS := [
	[Vector2(0, 0), Vector2(-4, 1), Vector2(-8, -1), Vector2(-13, 1), Vector2(-18, -1)],
	[Vector2(0, 0), Vector2(4, -2), Vector2(8, -1), Vector2(12, -4), Vector2(17, -3)],
	[Vector2(2, 0), Vector2(5, 3), Vector2(10, 4), Vector2(14, 3)],
	[Vector2(-1, -1), Vector2(-3, -5), Vector2(-7, -6), Vector2(-10, -9)],
]

var _t: float = 0.0
var _u: float = TableroVista.LADO / 48.0


static func crear(capa: Node2D, centro: Vector2) -> FxVeneno:
	var fx := FxVeneno.new()
	fx.name = "Veneno"
	fx.position = centro
	capa.add_child(fx)
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURACION:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	if _t < CONTACTO:
		var f: float = _t / CONTACTO
		_gota(Vector2(-11.0 + 5.0 * f, lerpf(-26.0, 13.0, f * f)), lerpf(0.8, 1.12, f), smoothstep(0.0, 0.32, f))
		return
	var e: float = _t - CONTACTO
	var alfa: float = 1.0 - smoothstep(0.20, DURACION - CONTACTO, e)
	var base := Vector2(-3, 13)
	var frente: float = smoothstep(0.0, 0.29, e)
	_charco(base, frente, alfa)
	for i: int in VETAS.size():
		_veta(base, VETAS[i], clampf(frente * 1.18 - i * 0.055, 0.0, 1.0), alfa)
	_burbujas(base, e, alfa)


func _gota(centro: Vector2, tam: float, alfa: float) -> void:
	var forma := PackedVector2Array([Vector2(0, -6), Vector2(1, -3), Vector2(3, 0), Vector2(3, 2),
		Vector2(1, 4), Vector2(-1, 4), Vector2(-3, 2), Vector2(-3, 0), Vector2(-1, -3)])
	for i: int in forma.size():
		forma[i] = _punto(centro + forma[i] * tam)
	draw_colored_polygon(forma, Color(VERDE, alfa))
	forma.append(forma[0])
	draw_polyline(forma, Color(SOMBRA, alfa), _u)
	draw_rect(Rect2(_punto(centro + Vector2(-2, 0) * tam), Vector2(_u, 2.0 * _u)), Color(LUZ, alfa))


func _charco(base: Vector2, frente: float, alfa: float) -> void:
	for fila: int in range(-2, 4):
		var ancho: float = (15.0 - float(absi(fila - 1)) * 3.0) * frente
		var borde: Vector2 = base + Vector2(-ancho * 0.47 - fila * 0.65, fila)
		draw_rect(Rect2(_punto(borde), Vector2(ancho, 1) * _u), Color(SOMBRA, alfa * 0.77))
		if fila == -1 or fila == 2:
			draw_rect(Rect2(_punto(borde + Vector2(2, 0)), Vector2(ancho * 0.68, 1) * _u), Color(VERDE, alfa * 0.65))


func _veta(base: Vector2, puntos: Array, avance: float, alfa: float) -> void:
	if avance <= 0.0:
		return
	var tramos: float = avance * float(puntos.size() - 1)
	var trazo := PackedVector2Array([_punto(base + Vector2(puntos[0]))])
	for i: int in range(1, puntos.size()):
		var parte: float = clampf(tramos - float(i - 1), 0.0, 1.0)
		if parte <= 0.0:
			break
		trazo.append(_punto(base + (puntos[i - 1] as Vector2).lerp(puntos[i], parte)))
	if trazo.size() >= 2:
		draw_polyline(trazo, Color(SOMBRA, alfa * 0.92), 2.5 * _u)
		draw_polyline(trazo, Color(VERDE.lerp(LUZ, (1.0 - avance) * 0.55), alfa), _u)


func _burbujas(base: Vector2, edad: float, alfa: float) -> void:
	for i: int in 12:
		var f: float = (edad - float(i % 6) * 0.06) / (0.32 + float(i % 4) * 0.035)
		if f < 0.0 or f > 1.0:
			continue
		var lado: float = -1.0 if i % 2 == 0 else 1.0
		var pos: Vector2 = _punto(base + Vector2(lado * (5.0 + float((i * 3) % 8) + sin(f * PI) * 5.0), -f * (14.0 + float((i * 5) % 12))))
		var a: float = (1.0 - smoothstep(0.58, 1.0, f)) * alfa
		draw_rect(Rect2(pos, Vector2.ONE * _u * (3.0 if i % 4 == 0 else 2.0)), Color(VERDE, a * 0.83))
		draw_rect(Rect2(pos, Vector2.ONE * _u), Color(LUZ, a))


func _punto(pos: Vector2) -> Vector2:
	return pos.round() * _u
