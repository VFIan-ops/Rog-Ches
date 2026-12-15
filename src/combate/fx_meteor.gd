class_name FxMeteor
extends Node2D

signal impacto(pieza: Sprite2D)

const TIRA := preload("res://assets/arte/tablero/gambit_meteoro.png")
const CAIDA := 0.55
const DESDE := Vector2(260, -360)
const COLUMNAS := 5
const FOTOGRAMAS := 10
const POR_SEGUNDO := 10.0
const TAMANO := 100.0

# La baja ya se ha resuelto. Su sprite espera aquí al impacto.
var pieza: Sprite2D
var _edad: float = 0.0


func _process(delta: float) -> void:
	_edad += delta
	if _edad >= CAIDA:
		impacto.emit(pieza)
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var avance: float = _edad / CAIDA
	var centro: Vector2 = DESDE * (1.0 - avance * avance)
	var i: int = int(_edad * POR_SEGUNDO) % FOTOGRAMAS
	var tam: Vector2 = Vector2.ONE * TAMANO
	Pixeles.fotograma(self, TIRA, i, COLUMNAS, Rect2(centro - tam * 0.5, tam))
