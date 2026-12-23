class_name MedidorPasiva
extends Control

# =========================================================
#  EL MEDIDOR DE LA PASIVA DEL REY: un deposito en su columna de gambits que
#  se llena hacia lo que hace la pasiva de su rey (Reyes.medidor): la sed de
#  sangre del Verdugo, la evolucion del Alquimista y el peon que vuelve del
#  Nigromante. Al llenarse se enciende y se vacia; el de la sed de sangre
#  manda ademas un hilo hasta los movimientos de la barra.
#
#  Encima pone de quien es: TU REY o RIVAL. Un jefe con su objeto en ese
#  sitio de la mesa lleva solo la cuenta, debajo de el (bajo_objeto).
#
#  El del Caballero es una herradura (MedidorHerradura): solo cambia la forma.
# =========================================================

const FUENTE := preload("res://assets/fuentes/rogchess_jersey.ttf")
# Reyes que lo llevan: rotulo, si da movimientos y sus colores.
const REYES := {
	"verdugo": {"rotulo": "SED DE SANGRE", "enlace": true, "liquido": Color("c12d46"), "brillo": Color("ff926d"),
		"metal": Color("6e4650"), "filo": Color("b78381"), "texto": Color("f4d0b1"), "hueco": Color("421d2b"),
		"hondo": Color("85192e"), "fondo": Color("2a121b"), "sombra": Color("160a10")},
	"caballeria": {"rotulo": "CARGA", "enlace": true, "liquido": Color("d39a3a"), "brillo": Color("ffd77a"),
		"metal": Color("6b5236"), "filo": Color("b99a6a"), "texto": Color("f6e2b8"), "hueco": Color("2b241d"),
		"hondo": Color("8a5f22"), "fondo": Color("271c11"), "sombra": Color("120c06")},
	"alquimista": {"rotulo": "EVOLUCIÓN", "enlace": false, "liquido": Color("4fb35a"), "brillo": Color("b6f07a"),
		"metal": Color("3f5a46"), "filo": Color("88b08f"), "texto": Color("dff2cf"), "hueco": Color("1d3324"),
		"hondo": Color("2c7a3c"), "fondo": Color("142319"), "sombra": Color("08110b")},
	"nigromante": {"rotulo": "RESURRECCIÓN", "enlace": false, "liquido": Color("8b5ad6"), "brillo": Color("d2a8ff"),
		"metal": Color("4f3f66"), "filo": Color("9c88bf"), "texto": Color("eadcff"), "hueco": Color("2a1f3d"),
		"hondo": Color("5a3596"), "fondo": Color("1c152b"), "sombra": Color("0c0814")},
}
const CENTRO := {"blancas": Vector2(70, 204), "negras": Vector2(739, 172)}
const A_MOVIMIENTOS := Vector2(262, 28)      # donde dice la barra los movimientos
const ROTULO := Rect2(-47, -70, 94, 33)
const DEPOSITO := Rect2(-23, -38, 46, 83)
const LECTURA := Rect2(-25, 41, 50, 20)
# Sin deposito, bajo el objeto del jefe: el rotulo y la cuenta.
const CENTRO_OBJETO := Vector2(739, 214)
const ROTULO_OBJETO := Rect2(-47, -10, 94, 20)
const LECTURA_OBJETO := Rect2(-25, 13, 50, 20)

var bando: String
var bajo_objeto: bool = false
var combate: Combate
var _p: Dictionary
var _total: int = 1
var _cargas: int = 0
var _nivel: float = 0.0      # lo que se ve lleno
var _de: float = 0.0
var _edad: float = INF       # desde que salto la pasiva


# El medidor de ese rey, o null si su pasiva no cuenta nada.
static func crear(rey: String, p_bando: String, p_bajo_objeto: bool = false) -> MedidorPasiva:
	if not REYES.has(rey):
		return null
	var m: MedidorPasiva = MedidorHerradura.new() if rey == "caballeria" and not p_bajo_objeto else MedidorPasiva.new()
	m.bajo_objeto = p_bajo_objeto
	m.bando = p_bando
	m._p = REYES[rey]
	m.name = ("Cuenta_" if p_bajo_objeto else "Medidor_") + p_bando
	return m


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Disposicion.PANTALLA


func montar(p_combate: Combate) -> void:
	combate = p_combate
	_edad = INF
	_leer()
	_nivel = float(_cargas)
	combate.rey_actua.connect(func(b: String, _c: Vector2i) -> void:
		if b == bando:
			_de = _nivel
			_edad = 0.0)
	queue_redraw()


func _leer() -> void:
	var cuenta: Array = Reyes.medidor(combate, bando)
	if not cuenta.is_empty():
		_cargas = int(cuenta[0])
		_total = int(cuenta[1])


# Segundos en encenderse (lleno), en quedar vacio y en acabar del todo.
func _tiempos() -> Vector3:
	return Vector3(0.12, 0.4, 0.95)


func _process(delta: float) -> void:
	if combate == null:
		return
	_leer()
	if _edad == INF and _nivel == float(_cargas):
		return
	var t: Vector3 = _tiempos()
	_edad += delta
	if _edad < t.x:
		_nivel = lerpf(_de, float(_total), smoothstep(0.0, t.x, _edad))
	elif _edad < t.y:
		_nivel = lerpf(float(_total), float(_cargas), smoothstep(t.x, t.y, _edad))
	else:
		_nivel = move_toward(_nivel, float(_cargas), 6.0 * delta)
		if _edad > t.z:
			_edad = INF
	queue_redraw()


# Lo encendido que esta, de 0 a 1.
func _pulso() -> float:
	var t: Vector3 = _tiempos()
	return smoothstep(0.03, t.x, _edad) * (1.0 - smoothstep(t.x, t.y + 0.1, _edad)) if _edad != INF else 0.0


func _centro() -> Vector2:
	return CENTRO_OBJETO if bajo_objeto else CENTRO[bando]


func _draw() -> void:
	if combate == null:
		return
	var pulso: float = _pulso()
	if bajo_objeto:
		_texto(ROTULO_OBJETO, tr(_p["rotulo"]), 9, pulso)
	else:
		_deposito(pulso)
		_rotulo(pulso)
	_texto(LECTURA_OBJETO if bajo_objeto else LECTURA, "%d/%d" % [_total if _edad < _tiempos().x else _cargas, _total], 11, pulso)
	if _p["enlace"] and not bajo_objeto and _edad != INF:
		_enlace()


# De quien es y, debajo, que cuenta.
func _rotulo(pulso: float) -> void:
	var caja := Rect2(ROTULO.position + _centro(), ROTULO.size)
	_placa(caja, pulso)
	draw_string(FUENTE, caja.position + Vector2(0, 13), tr("TU REY" if bando == Bando.BLANCAS else "RIVAL"),
		HORIZONTAL_ALIGNMENT_CENTER, caja.size.x, 10, _p["brillo"])
	draw_string(FUENTE, caja.position + Vector2(0, 26), tr(_p["rotulo"]),
		HORIZONTAL_ALIGNMENT_CENTER, caja.size.x, 9, Color(_p["texto"]).lerp(_p["brillo"], pulso))


func _texto(caja: Rect2, texto: String, tam: int, pulso: float) -> void:
	caja.position += _centro()
	_placa(caja, pulso)
	draw_string(FUENTE, caja.position + Vector2(0, (caja.size.y + tam * 0.8) / 2.0).round(), texto,
		HORIZONTAL_ALIGNMENT_CENTER, caja.size.x, tam, Color(_p["texto"]).lerp(_p["brillo"], pulso))


func _deposito(pulso: float) -> void:
	var caja := Rect2(_centro() + DEPOSITO.position, DEPOSITO.size)
	_placa(caja, pulso)
	var barra: Rect2 = caja.grow(-7)
	draw_rect(barra.grow(1), _p["metal"])
	draw_rect(barra, _p["sombra"])
	for lado: int in [-1, 1]:
		for y: int in [-20, 2, 24]:
			draw_rect(Rect2(_centro() + Vector2(lado * 19 - 1, y), Vector2(3, 3)), _p["metal"])
			draw_rect(Rect2(_centro() + Vector2(lado * 19 - 1, y), Vector2(2, 1)), _p["filo"])
	var paso: float = floorf((barra.size.y - 3.0) / float(_total))
	for i: int in _total:
		var hueco := Rect2(barra.position.x + 2, barra.end.y - 1 - paso * (i + 1), 28, paso - 1)
		draw_rect(hueco, _p["hueco"])
		var alto: float = roundf(hueco.size.y * clampf(_nivel - i, 0.0, 1.0))
		if alto <= 0.0:
			continue
		var nivel := Rect2(hueco.position.x, hueco.end.y - alto, hueco.size.x, alto)
		draw_rect(nivel, Color(_p["liquido"]).lerp(_p["brillo"], pulso * 0.66))
		draw_rect(Rect2(nivel.end.x - 6, nivel.position.y, 6, alto), Color(_p["hondo"]).lerp(_p["liquido"], pulso))
		draw_rect(Rect2(nivel.position, Vector2(nivel.size.x, minf(alto, 2))), Color(_p["brillo"]).lerp(_p["texto"], pulso))


# Las placas de los textos y la del deposito, con los cantos cortados.
func _placa(caja: Rect2, pulso: float) -> void:
	for capa: Array in [[2.0, _p["sombra"], 7.0], [0.0, Color(_p["metal"]).lerp(_p["brillo"], pulso * 0.66), 6.0],
			[-2.0, Color(_p["filo"]).lerp(_p["brillo"], pulso), 5.0], [-3.0, _p["fondo"], 4.0]]:
		var r: Rect2 = caja.grow(capa[0])
		var c: float = capa[2]
		draw_colored_polygon(PackedVector2Array([
			r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c),
			r.end - Vector2(0, c), r.end - Vector2(c, 0), Vector2(r.position.x + c, r.end.y),
			Vector2(r.position.x, r.end.y - c), r.position + Vector2(0, c)]), capa[1])


# El hilo hasta los movimientos de la barra y, al llegar, su chispazo.
func _enlace() -> void:
	var t: Vector3 = _tiempos()
	var avance: float = clampf(inverse_lerp(t.x, t.y, _edad), 0.0, 1.0)
	if avance <= 0.0:
		return
	var queda: float = 1.0 - smoothstep(t.y, t.y + 0.27, _edad)
	var de: Vector2 = _centro() + Vector2(0, ROTULO.position.y - 2)
	var puntos := PackedVector2Array()
	for i: int in 29:
		puntos.append(de.bezier_interpolate(Vector2(de.x, 66), Vector2(A_MOVIMIENTOS.lerp(de, 0.4).x, 84), A_MOVIMIENTOS, avance * i / 28.0).round())
	for trazo: Array in [[_p["liquido"], 0.25, 7.0], [_p["liquido"], 0.83, 3.0], [_p["brillo"], 0.92, 1.0]]:
		draw_polyline(puntos, Color(trazo[0], trazo[1] * queda), trazo[2])
	if avance < 1.0:
		draw_rect(Rect2(puntos[-1] - Vector2(3, 3), Vector2(7, 7)), Color(_p["brillo"], 0.85))
		draw_rect(Rect2(puntos[-1] - Vector2.ONE, Vector2(3, 3)), _p["texto"])
	else:
		_chispazo(t.y, queda)


func _chispazo(desde: float, alfa: float) -> void:
	var radio: float = lerpf(4.0, 25.0, smoothstep(desde, desde + 0.27, _edad))
	for i: int in 9:
		draw_rect(Rect2((A_MOVIMIENTOS + Vector2.from_angle(i * TAU / 9.0) * radio).round(), Vector2(3, 2)), Color(_p["brillo"], alfa))
