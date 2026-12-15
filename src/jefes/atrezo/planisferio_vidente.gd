class_name PlanisferioVidente
extends AtrezoJefe

# =========================================================
#  EL PLANISFERIO DEL VIDENTE: cuando su rey dispara, la carta celeste gira
#  hasta apuntar a donde ha ido el disparo, la amatista se enciende y debajo
#  se dibuja una constelacion.
# =========================================================

const SHADER := preload("res://src/jefes/shaders/planisferio_vidente.gdshader")
const ANGULO_AGUJA := -0.64                 # a donde apunta la aguja en el dibujo
const AMATISTA := Vector2(201, 39)
const VIOLETA := Color("a592f8")
const ESTRELLA := Color("ebe1ff")
const CONSTELACION: Array[Vector2] = [
	Vector2(192, 282), Vector2(147, 272), Vector2(113, 312), Vector2(62, 324), Vector2(30, 291), Vector2(51, 264),
]

var _giro: float = 0.0


func _preparar() -> void:
	dura = 1.55
	_con_shader(SHADER)


func _empezar(casilla: Vector2i) -> void:
	var hacia: Vector2 = ambiente.centro_de(casilla) - ambiente.centro_de(ambiente.casilla_rey())
	_giro = wrapf(hacia.angle() - ANGULO_AGUJA, -PI, PI)


func _animar() -> void:
	_parametro("angulo", _giro * _pulso(0.0, 0.27, 0.83, 1.52))
	_parametro("pulso", _pulso(0.0, 0.16, 0.45, dura))


func _draw() -> void:
	if not animando():
		return
	var brillo: float = _pulso(0.0, 0.16, 0.45, dura)
	_luz(Rect2(AMATISTA - Vector2(47, 42), Vector2(94, 84)), Color(VIOLETA, brillo * 0.46))
	_estrella(AMATISTA - Vector2(6, 6), 8.0, brillo)
	var bruma: float = _pulso(0.12, 0.43, 0.8, dura)
	_luz(Rect2(0, 243, 224, 110), Color(VIOLETA, bruma * 0.32))
	for i: int in CONSTELACION.size():
		var avance: float = smoothstep(0.18 + i * 0.065, 0.31 + i * 0.065, _edad)
		var alfa: float = avance * bruma
		if i > 0 and alfa > 0.0:
			var punta: Vector2 = CONSTELACION[i - 1].lerp(CONSTELACION[i], avance).round()
			draw_line(CONSTELACION[i - 1], punta, Color(VIOLETA, alfa * 0.29), 5.0)
			draw_line(CONSTELACION[i - 1], punta, Color(VIOLETA, alfa * 0.87), 2.0)
		_estrella(CONSTELACION[i], 7.0 if i % 2 == 0 else 5.0, alfa)


func _estrella(p: Vector2, radio: float, alfa: float) -> void:
	draw_line(p - Vector2(radio, 0), p + Vector2(radio, 0), Color(VIOLETA, alfa), 2.0)
	draw_line(p - Vector2(0, radio), p + Vector2(0, radio), Color(VIOLETA, alfa), 2.0)
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(ESTRELLA, alfa))
