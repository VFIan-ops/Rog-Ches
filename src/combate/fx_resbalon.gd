class_name FxResbalon
extends Node2D

# =========================================================
#  EL RESBALON EN EL HIELO (Lago helado): la pieza que acaba en el hielo
#  derrapa hasta donde se para, con un vaiven de lado a lado y un frenazo
#  al final. Deja dos rayas rotas de escarcha bajo ella y salta escarcha de
#  sus pies al arrancar y al frenar. Va debajo de las piezas (en HieloVista)
#  y mueve el sprite de la pieza mientras dura.
# =========================================================

const FRIO := Color("71cad7")
const LUZ := Color("e6ffff")
const SOMBRA := Color("25465c")
const DISIPA := 0.30

var _s: Sprite2D
var _tramo := Vector2.ZERO
var _dir := Vector2.RIGHT
var _lado := Vector2.DOWN
var _paso: float = TableroVista.LADO
var _px: float = 2.0
var _duracion: float = 0.4
var _avance: float = 0.0
var _t: float = 0.0
var _reposo: float = 0.0
var _parado: bool = false
var _ultimo := Vector2.ZERO


# 'desde' y 'hasta' son donde apoya la pieza (TableroVista._pos_pieza);
# empieza tras 'retraso' (lo que tarda en llegar al hielo).
static func crear(capa: Node2D, s: Sprite2D, desde: Vector2, hasta: Vector2, retraso: float) -> FxResbalon:
	var fx := FxResbalon.new()
	fx.name = "Resbalon"
	fx._s = s
	fx._tramo = hasta - desde
	fx._dir = fx._tramo.normalized()
	fx._lado = Vector2(-fx._dir.y, fx._dir.x)
	fx._duracion = clampf(0.20 + 0.12 * fx._tramo.length() / fx._paso, 0.32, 0.72)
	fx.position = desde
	capa.add_child(fx)
	var tw := fx.create_tween()
	tw.tween_interval(retraso)
	tw.tween_method(fx._deslizar, 0.0, 1.0, fx._duracion)
	tw.tween_callback(func() -> void:
		fx._parado = true
		if is_instance_valid(s):
			s.position = hasta)
	return fx


func _deslizar(v: float) -> void:
	if not is_instance_valid(_s):
		return
	_t = v * _duracion
	_avance = ease(v, 0.48)
	var vaiven: float = sin(v * TAU) * sin(v * PI)
	var pasada: float = sin(smoothstep(0.60, 1.0, v) * PI)
	_ultimo = _tramo * _avance + (_lado * vaiven * 0.15 + _dir * pasada * 0.09) * _paso
	_s.position = position + _ultimo


func _process(delta: float) -> void:
	if _parado:
		_reposo += delta
		if _reposo >= DISIPA:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	if _t <= 0.0:
		return
	var alfa: float = 1.0 - smoothstep(0.0, DISIPA, _reposo)
	var recorrido: float = _tramo.length() * _avance
	for i: int in 2:
		var borde: Vector2 = _ultimo + _lado * (i * 0.16 - 0.08) * _paso
		var largo: float = minf(recorrido, (0.53 - i * 0.14) * _paso)
		for j: int in 8:
			var f: float = float(j) / 8.0
			var punto: Vector2 = borde - _dir * largo * f
			var brillo: float = (1.0 - f) * minf(1.0, largo / (4.0 * _px)) * alfa
			draw_rect(Rect2(((punto + Vector2.DOWN * _px) / _px).round() * _px, Vector2.ONE * _px * 2.0), Color(SOMBRA, brillo * 0.75))
			draw_rect(Rect2((punto / _px).round() * _px, Vector2.ONE * _px * 2.0), Color(LUZ if j % 3 == 0 else FRIO, brillo))
	_escarcha(Vector2.ZERO, _t + _reposo, -_dir)
	if _parado:
		_escarcha(_ultimo, _reposo, _dir)


func _escarcha(centro: Vector2, edad: float, impulso: Vector2) -> void:
	for i: int in 9:
		var f: float = (edad - (i % 3) * 0.024) / (0.19 + (i % 4) * 0.026)
		if f < 0.0 or f > 1.0:
			continue
		var abertura: float = (i - 4.0) * 0.08
		var punto: Vector2 = centro + (impulso * (0.14 + (i % 4) * 0.06) + _lado * abertura) * (_paso * f)
		punto.y -= sin(f * PI) * _paso * (0.08 + (i % 3) * 0.04)
		var alfa: float = 1.0 - smoothstep(0.35, 1.0, f)
		punto = (punto / _px).round() * _px
		var radio: float = _px * (1.0 if i % 3 == 0 else 0.75)
		draw_rect(Rect2(punto + Vector2.DOWN * _px, Vector2.ONE * _px), Color(SOMBRA, alfa * 0.7))
		draw_colored_polygon(PackedVector2Array([punto + Vector2.UP * radio, punto + Vector2.RIGHT * radio,
			punto + Vector2.DOWN * radio, punto + Vector2.LEFT * radio]), Color(LUZ if i % 2 == 0 else FRIO, alfa))
