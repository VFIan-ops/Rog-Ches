class_name FxCura
extends Node2D

# =========================================================
#  LA LUZ DE CURAR una pieza: un anillo verde y oro se abre a sus pies, dos
#  cintas de luz suben por los lados dejando libre el centro y unos
#  destellos en cruz suben con ellas. Dibujado en una casilla de 64 que se
#  escala a la del tablero; no toca la pieza.
# =========================================================

const DURACION := 1.12
const VERDE := Color("77d99b")
const MARFIL := Color("fff3bd")
const ORO := Color("e4bd63")

var _t: float = 0.0
var _retraso: float = 0.0


static func crear(capa: Node2D, casilla: Rect2, retraso: float = 0.0) -> FxCura:
	var fx := FxCura.new()
	fx.name = "Cura"
	fx.position = casilla.position
	fx.scale = casilla.size / 64.0
	fx._retraso = retraso
	capa.add_child(fx)
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURACION + _retraso:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var t: float = (_t - _retraso) / DURACION
	if t <= 0.0:
		return
	var a: float = minf(t * 6.0, 1.0) * pow(1.0 - t, 0.7)
	var radio: float = lerpf(5.0, 27.0, 1.0 - pow(1.0 - minf(t * 2.0, 1.0), 3.0))
	for i: int in 32:
		var ang: float = TAU * float(i) / 32.0
		var p: Vector2 = (Vector2(32, 47) + Vector2(cos(ang) * radio, sin(ang) * radio * 0.35)).round()
		draw_rect(Rect2(p, Vector2(2, 1)), Color(VERDE if i % 3 else ORO, a))
	for lado: float in [-1.0, 1.0]:
		for i: int in 13:
			var u: float = t * 1.45 - float(i) * 0.022
			if u < 0.0 or u > 1.0:
				continue
			var x: float = 32.0 + lado * (18.0 + sin(u * TAU) * 6.0)
			var y: float = 52.0 - u * 43.0
			draw_rect(Rect2(Vector2(x, y).round(), Vector2(3, 3)), Color(MARFIL if i < 2 else VERDE, a * (1.0 - float(i) / 15.0)))
	for i: int in 7:
		var u: float = t * 1.3 - float(i) * 0.07
		if u <= 0.0 or u >= 1.0:
			continue
		var p: Vector2 = Vector2(9.0 + float((i * 19) % 46), 53.0 - u * 37.0).round()
		var brillo: float = sin(u * PI) * a
		draw_rect(Rect2(p - Vector2(2, 0), Vector2(5, 1)), Color(MARFIL, brillo))
		draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 5)), Color(MARFIL, brillo))
