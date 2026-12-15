class_name HogueraHorda
extends AtrezoJefe

# =========================================================
#  EL CAMPAMENTO DE LA HORDA: cuando despliega tropa suena el tambor, dos
#  golpes; con cada uno tiemblan las estacas y la tela y saltan chispas de
#  las brasas.
# =========================================================

const SHADER := preload("res://src/jefes/shaders/estandarte_horda.gdshader")
const SEGUNDO := 0.39
const BRASAS := Vector2(167, 130)
const BRASA := Color("fb7a2c")
const AMBAR := Color("ffcb73")


func _preparar() -> void:
	dura = 1.63
	_con_shader(SHADER)


func _empezar(_casilla: Vector2i) -> void:
	Sonido.efecto("tambor_horda", "", 0.65)


func _animar() -> void:
	_parametro("golpe", _impacto(_edad) * 0.83 + _impacto(_edad - SEGUNDO))
	_parametro("fase", _edad)


func _impacto(edad: float) -> float:
	return exp(-8.0 * edad) if edad >= 0.0 else 0.0


func _draw() -> void:
	if not animando():
		return
	var fuego: float = _impacto(_edad) * 0.72 + _impacto(_edad - SEGUNDO)
	_luz(Rect2(BRASAS - Vector2(59, 52), Vector2(118, 98)), Color(AMBAR, fuego * 0.48))
	for golpe: int in 2:
		for i: int in 17:
			_chispa(i * 19 + golpe * 11, _edad - golpe * SEGUNDO - float(i % 4) * 0.018)


func _chispa(semilla: int, edad: float) -> void:
	var vida: float = 0.53 + float(semilla % 11) * 0.052
	if edad < 0.0 or edad >= vida:
		return
	var vel := Vector2(float(semilla % 99) - 30.0, -89.0 - float(semilla % 52))
	var p: Vector2 = BRASAS + Vector2(semilla % 31 - 15, semilla % 17 - 8) + vel * edad + Vector2(21.0, 62.0) * edad * edad
	var alfa: float = 1.0 - smoothstep(0.08, vida, edad)
	var tam := float(2 + semilla % 4)
	draw_line(p - vel * (0.016 + semilla % 3 * 0.008), p, Color(BRASA, alfa * 0.46), tam * 0.62)
	draw_rect(Rect2((p - Vector2.ONE * tam * 0.5).round(), Vector2.ONE * tam), Color(BRASA.lerp(AMBAR, alfa), alfa))
