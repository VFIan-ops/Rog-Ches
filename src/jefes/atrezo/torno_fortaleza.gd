class_name TornoFortaleza
extends AtrezoJefe

# =========================================================
#  EL TORNO DE LA FORTALEZA: cuando protege a una pieza, la manivela gira,
#  la cadena se tensa y el contrapeso sube hasta que el trinquete cierra con
#  un chispazo.
# =========================================================

const SHADER := preload("res://src/jefes/shaders/torno_fortaleza.gdshader")
const CIERRE := 0.48
const TRINQUETE := Vector2(198, 83)
const CHISPA := Color(1.0, 0.75, 0.42)

var _cerrado: bool = false


func _preparar() -> void:
	_con_shader(SHADER)


func _empezar(_casilla: Vector2i) -> void:
	_cerrado = false


func _animar() -> void:
	if not _cerrado and _edad >= CIERRE:
		_cerrado = true
		Sonido.efecto("cerrojo", "", 0.43)
	var desde: float = maxf(_edad - CIERRE, 0.0)
	_parametro("tension", _pulso(0.0, CIERRE, 0.86, 1.55))
	_parametro("golpe", sin(desde * 47.0) * exp(-desde * 13.0))
	_parametro("luz_cierre", exp(-desde * 12.0) if _cerrado else 0.0)


func _draw() -> void:
	var t: float = _edad - CIERRE
	if t < 0.0 or t >= 0.36:
		return
	for i: int in 8:
		var vel: Vector2 = Vector2(66.0 + i % 3 * 24.0, -68.0 - i * 10.0).rotated((i - 3) * 0.29)
		var p: Vector2 = TRINQUETE + vel * t + Vector2(0, 115) * t * t
		draw_rect(Rect2(p.round(), Vector2(4, 3)), Color(CHISPA, 1.0 - smoothstep(0.0, 0.19 + i * 0.024, t)))
