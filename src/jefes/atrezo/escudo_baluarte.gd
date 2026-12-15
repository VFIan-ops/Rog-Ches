class_name EscudoBaluarte
extends AtrezoJefe

# =========================================================
#  EL ESCUDO DEL BALUARTE: cuando una torre suya queda en guardia, el escudo
#  se levanta de la mesa y un brillo recorre el acero; se queda alzado
#  mientras le quede alguna torre protegida.
# =========================================================

const SHADER := preload("res://src/jefes/shaders/escudo_baluarte.gdshader")
const SUBE := 4.6
const BAJA := 3.2
const CIERRA := 0.8

var _altura: float = 0.0


func _preparar() -> void:
	_con_shader(SHADER)


func _process(delta: float) -> void:
	_edad += delta
	var antes: float = _altura
	var guardia: bool = ambiente.hay_torre_en_guardia()
	_altura = move_toward(_altura, 1.0 if guardia else 0.0, delta * (SUBE if guardia else BAJA))
	if guardia and antes < CIERRA and _altura >= CIERRA:
		Sonido.efecto("cerrojo", "", 0.42)
	_animar()
	if not guardia and _altura == 0.0:
		dibujo.material = null
		set_process(false)


func _animar() -> void:
	_parametro("alzado", smoothstep(0.0, 1.0, _altura))
	_parametro("pulso", _pulso(0.05, 0.20, 0.28, 0.74) * _altura)
	_parametro("barrido", clampf((_edad - 0.06) / 0.52, 0.0, 1.0))
