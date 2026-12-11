extends Node2D

# =========================================================
#  Vista del tablero: dibuja el estado del core y recoge el raton.
#  Las reglas NO van aqui, van en src/core/.
# =========================================================

const TAM_CASILLA: int = 32

var estado: TableroEstado = TableroEstado.new()


func _ready() -> void:
	estado.pieza_movida.connect(_al_mover_pieza)
	queue_redraw()


func _draw() -> void:
	for y: int in estado.alto:
		for x: int in estado.ancho:
			var color: Color = Color("#eeeed2") if (x + y) % 2 == 0 else Color("#769656")
			draw_rect(Rect2(x * TAM_CASILLA, y * TAM_CASILLA, TAM_CASILLA, TAM_CASILLA), color)


func _al_mover_pieza(_desde: Vector2i, _hasta: Vector2i) -> void:
	queue_redraw()
