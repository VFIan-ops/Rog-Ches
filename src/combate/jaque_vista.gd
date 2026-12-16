class_name JaqueVista
extends Node2D

## El aviso cabe en la casilla del rey para dejar libres sus rutas de escape.

var vista: TableroVista
var _tiempo: float = 0.0


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	var paso: int = int(_tiempo * MarcasCasilla.FPS)
	_tiempo += delta
	if int(_tiempo * MarcasCasilla.FPS) != paso:
		queue_redraw()


func _draw() -> void:
	if vista == null or vista.combate == null or vista.combate.acabado:
		return
	var tablero: TableroEstado = vista.combate.tablero
	for bando: String in [Bando.BLANCAS, Bando.NEGRAS]:
		var rey: Vector2i = tablero.rey_de(bando)
		if rey == TableroVista.SIN_CASILLA or vista.oculta(rey) or not Movimientos.en_jaque(tablero, bando):
			continue
		_aviso(Rect2(vista.origen(rey), Vector2.ONE * TableroVista.LADO))


func _aviso(celda: Rect2) -> void:
	var pulso: float = 0.5 - 0.5 * cos(_tiempo * TAU)
	var luz: Color = MarcasCasilla.ROJO.lerp(Color("ff8371"), pulso)
	var borde: Rect2 = celda.grow(-2)
	draw_rect(borde, Color("651026"), false, 4)
	draw_rect(borde, luz, false, 2)
	draw_rect(celda.grow(-5), Color(MarcasCasilla.ROJO, 0.10 + pulso * 0.23), false, 2)
	# Rombo de alarma con la exclamacion dibujada a escala de pixel.
	var centro: Vector2 = celda.position + Vector2(celda.size.x - 10, 10)
	for fila: int in range(-4, 5):
		var mitad: int = 10 - 2 * absi(fila)
		var y: float = centro.y + fila * 2 - 1
		draw_rect(Rect2(centro.x - mitad, y, mitad * 2, 2), MarcasCasilla.TINTA)
		if mitad > 2:
			draw_rect(Rect2(centro.x - mitad + 2, y, mitad * 2 - 4, 2), Color("b30630"))
	draw_rect(Rect2(centro - Vector2(1, 5), Vector2(2, 6)), MarcasCasilla.LUZ)
	draw_rect(Rect2(centro + Vector2(-1, 3), Vector2(2, 2)), MarcasCasilla.LUZ)
