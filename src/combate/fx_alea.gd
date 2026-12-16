class_name FxAlea
extends Node2D

## Moneda del gambit. El resultado llega del combate y el giro solo lo revela.
const GIRO := 0.46
const DURACION := 1.45
const RADIO := 20.0
const LETRA := preload("res://assets/fuentes/rogchess_jersey.ttf")
const ORO := Color("ffdb82")
const COBRE := Color("ffbb99")
const SOMBRA := Color("27151a")

var _cara: bool
var _texto: String
var _edad: float = 0.0
var _ancho_tablero: float


static func crear(padre: Node2D, centro: Vector2, ancho: float, cara: bool, oro_perdido: int) -> FxAlea:
	var fx := FxAlea.new()
	fx.name = "Alea"
	fx._cara = cara
	fx._ancho_tablero = ancho
	fx._texto = String(TranslationServer.translate("ALEA: CARA, +1 MOVIMIENTO")) if cara else String(TranslationServer.translate("ALEA: CRUZ, -%d DE ORO")) % oro_perdido
	fx.position = centro
	padre.add_child(fx, true)
	Sonido.efecto("moneda_lanzar")
	return fx


func _process(delta: float) -> void:
	if _edad < GIRO and _edad + delta >= GIRO:
		Sonido.efecto("moneda_caer")
	_edad += delta
	if _edad >= DURACION:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var progreso: float = minf(_edad / GIRO, 1.0)
	var fase: float = TAU * 2.0 * (1.0 - pow(1.0 - progreso, 1.65))
	var salto: float = 4.0 * progreso * (1.0 - progreso)
	var cara_visible: bool = _cara if cos(fase) >= 0.0 else not _cara
	var color: Color = ORO if cara_visible else COBRE
	var alfa: float = clampf((DURACION - _edad) / 0.27, 0.0, 1.0)
	var ancho: float = maxf(absf(cos(fase)), 0.08)
	var centro := Vector2(0, -42.0 * salto)
	draw_circle(Vector2(0, 2), 14.0 - salto * 5.0, Color(SOMBRA, alfa * (0.26 - salto * 0.15)))
	draw_set_transform(centro, 0.18 * sin(fase), Vector2(ancho, 1.0))
	_moneda(cara_visible, color, alfa)
	draw_set_transform(Vector2.ZERO)
	if _edad >= GIRO:
		_resultado(color, alfa)


func _moneda(cara: bool, color: Color, alfa: float) -> void:
	draw_circle(Vector2(0, 3), RADIO + 2.0, Color(SOMBRA, alfa), true, -1.0, true)
	draw_circle(Vector2.ZERO, RADIO, Color(color.darkened(0.52), alfa), true, -1.0, true)
	draw_arc(Vector2.ZERO, RADIO - 1.0, 0.0, TAU, 28, Color(color, alfa), 2.0, true)
	draw_arc(Vector2.ZERO, RADIO - 5.0, 0.0, TAU, 24, Color(color.darkened(0.23), alfa), 1.0, true)
	if cara:
		var corona := PackedVector2Array([
			Vector2(-9, -5), Vector2(-4, 0), Vector2(0, -8),
			Vector2(4, 0), Vector2(9, -5), Vector2(7, 7), Vector2(-7, 7),
		])
		draw_colored_polygon(corona, Color(color, alfa))
	else:
		draw_line(Vector2(-6, -6), Vector2(6, 6), Color(color, alfa), 3.0, true)
		draw_line(Vector2(6, -6), Vector2(-6, 6), Color(color, alfa), 3.0, true)


func _resultado(color: Color, alfa: float) -> void:
	var f: float = clampf((_edad - GIRO) / 0.22, 0.0, 1.0)
	if f < 1.0:
		draw_arc(Vector2.ZERO, RADIO + 17.0 * f, 0.0, TAU, 32, Color(color, (1.0 - f) * 0.75), 2.0, true)
	var medida: Vector2 = LETRA.get_string_size(_texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	var ancho: float = ceilf(medida.x) + 18.0
	var x: float = clampf(position.x - ancho / 2.0, 4.0, maxf(4.0, _ancho_tablero - ancho - 4.0)) - position.x
	var caja := Rect2(x, 26, ancho, 25)
	draw_rect(caja, Color(SOMBRA, alfa * 0.94))
	draw_rect(caja, Color(color, alfa), false, 1.0)
	draw_string(LETRA, caja.position + Vector2(9, 17), _texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(color, alfa))
