class_name ArteCampo
extends RefCounted

# =========================================================
#  EL DIBUJO DEL TERRENO, a mano y sin imagenes: cada motivo esta pensado
#  en una rejilla de 32 px y se escala a la casilla. Lo usan el tablero del
#  combate y el mapa pequeno de la ficha del rival (en el camino), asi que
#  los dos se ven igual.
#
#  Las orillas son una mascara de 4 bits (arriba, derecha, abajo,
#  izquierda): el lado que NO toca otra casilla del mismo tipo lleva ribete,
#  para que un rio o una plaza se lean como una sola mancha.
#  Los puentes no son terreno: son las casillas de al lado del agua en su
#  fila, que se pintan como tablones para que se vea por donde se cruza.
# =========================================================

const TAM := 32.0
const COLORES := {
	"agua": Color("276478"),
	"puente": Color("86613c"),
	"muro": Color("655d50"),
	"pantano": Color("465734"),
	"templo": Color("a99b73"),
	"oro": Color("a06a32"),
}
const ORILLAS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]


# Que se pinta en cada casilla: el terreno del tablero mas los puentes.
static func casillas(t: TableroEstado) -> Dictionary:
	var out: Dictionary = t.terreno.duplicate()
	for c: Vector2i in t.terreno:
		if t.terreno[c] != "agua":
			continue
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
			if t.dentro(c + d) and not out.has(c + d):
				out[c + d] = "puente"
	return out


static func orillas(celdas: Dictionary, c: Vector2i) -> int:
	var mascara: int = 0
	for i: int in ORILLAS.size():
		if celdas.get(c + ORILLAS[i], "") != celdas[c]:
			mascara |= 1 << i
	return mascara


static func pintar(lienzo: CanvasItem, r: Rect2, tipo: String, c: Vector2i, bordes: int = 15) -> void:
	if not COLORES.has(tipo):
		return
	lienzo.draw_set_transform(r.position, 0.0, r.size / TAM)
	var base: Color = COLORES[tipo]
	var claro: bool = (c.x + c.y) % 2 == 0
	if tipo == "pantano":
		# tapa casi toda la casilla: si no se marca mas, no se ve el escaque
		base = base.lightened(0.30) if claro else base.darkened(0.30)
	elif not claro:
		base = base.darkened(0.13)
	lienzo.draw_rect(Rect2(0, 0, TAM, TAM), base)
	var fase: int = posmod(c.x * 17 + c.y * 11, 23)
	_grano(lienzo, base, fase)
	match tipo:
		"agua":
			_agua(lienzo, fase, bordes)
		"puente":
			_puente(lienzo, bordes)
		"muro":
			_muro(lienzo)
		"pantano":
			_pantano(lienzo, fase, claro)
		"templo":
			_templo(lienzo)
		"oro":
			_oro(lienzo, bordes)
	lienzo.draw_set_transform(Vector2.ZERO)


static func _grano(lienzo: CanvasItem, base: Color, fase: int) -> void:
	for i: int in 12:
		var x: int = 2 + posmod(fase * 3 + i * 7, 27)
		var y: int = 2 + posmod(fase + i * 11, 27)
		var color: Color = base.lightened(0.11) if i % 3 == 0 else base.darkened(0.10)
		lienzo.draw_rect(Rect2(x, y, 2 + i % 3, 1 + i % 2), color)


static func _ribete(lienzo: CanvasItem, mascara: int, ancho: float, color: Color, margen: float = 0.0) -> void:
	var largo: float = TAM - margen * 2.0
	var extremo: float = TAM - margen - ancho
	var franjas: Array[Rect2] = [
		Rect2(margen, margen, largo, ancho), Rect2(extremo, margen, ancho, largo),
		Rect2(margen, extremo, largo, ancho), Rect2(margen, margen, ancho, largo),
	]
	for i: int in franjas.size():
		if mascara & (1 << i):
			lienzo.draw_rect(franjas[i], color)


static func _agua(lienzo: CanvasItem, fase: int, bordes: int) -> void:
	for i: int in 5:
		var x: int = 3 + posmod(fase + i * 13, 17)
		var y: int = 5 + i * 5
		lienzo.draw_rect(Rect2(x + 2, y + 1, 10, 2), Color("1e4c5c"))
		lienzo.draw_rect(Rect2(x, y, 8, 1), Color("529aa5"))
		lienzo.draw_rect(Rect2(x + 9, y, 3, 1), Color("73b9b8"))
	_ribete(lienzo, bordes, 4, Color("173a43"))
	_ribete(lienzo, bordes, 1, Color("788279"), 1)


static func _puente(lienzo: CanvasItem, bordes: int) -> void:
	lienzo.draw_rect(Rect2(0, 0, 32, 32), (COLORES["agua"] as Color).darkened(0.22))
	lienzo.draw_rect(Rect2(2, 0, 28, 32), Color("36231c"))
	for i: int in 6:
		var y: int = i * 5
		lienzo.draw_rect(Rect2(4, y, 24, 5), Color("bd8c53") if i % 2 == 0 else Color("ad7946"))
		lienzo.draw_rect(Rect2(5, y, 22, 1), Color("d2a773"))
		lienzo.draw_rect(Rect2(5, y + 4, 22, 1), Color("66422b"))
	for x: int in [3, 26]:
		lienzo.draw_rect(Rect2(x, 0, 3, 32), Color("78492e"))
		lienzo.draw_rect(Rect2(x, 1, 1, 30), Color("e1b580"))
		for y: int in [4, 27]:
			lienzo.draw_rect(Rect2(x - 1, y - 1, 4, 3), Color("3c2922"))
			lienzo.draw_rect(Rect2(x, y - 1, 2, 1), Color("cfb58b"))
	_ribete(lienzo, bordes & 5, 2, Color("cca373"))


static func _muro(lienzo: CanvasItem) -> void:
	lienzo.draw_rect(Rect2(0, 0, 32, 32), Color("3b362e"))
	lienzo.draw_rect(Rect2(2, 3, 28, 25), Color("211f1a"))
	for fila: int in 3:
		var y: int = 10 + fila * 5
		lienzo.draw_rect(Rect2(3, y, 26, 4), Color("756b59").darkened(fila * 0.08))
		lienzo.draw_rect(Rect2(9 + 12 * (fila % 2), y, 1, 4), Color("423a31"))
		lienzo.draw_rect(Rect2(4, y, 24, 1), Color("9c907a").darkened(fila * 0.1))
	for x: int in [3, 13, 23]:
		lienzo.draw_rect(Rect2(x, 3, 6, 8), Color("a29680"))
		lienzo.draw_rect(Rect2(x + 1, 4, 4, 2), Color("c2b49a"))
		lienzo.draw_rect(Rect2(x + 4, 7, 2, 4), Color("6c6252"))
	lienzo.draw_rect(Rect2(2, 26, 28, 2), Color("50483c"))


static func _pantano(lienzo: CanvasItem, fase: int, claro: bool) -> void:
	lienzo.draw_colored_polygon(PackedVector2Array([
		Vector2(3, 13), Vector2(8, 7), Vector2(19, 5), Vector2(27, 8), Vector2(29, 17),
		Vector2(25, 24), Vector2(19, 28), Vector2(8, 26), Vector2(3, 22),
	]), Color("3d5640") if claro else Color("1b2820"))
	for i: int in 4:
		var o := Vector2(7 + posmod(fase + i * 7, 16), 10 + i * 4)
		lienzo.draw_rect(Rect2(o, Vector2(4, 2)), Color("7e9a47"))
		lienzo.draw_rect(Rect2(o + Vector2(1, -2), Vector2(2, 2)), Color("b0c563"))
	for x: float in [4.0, 26.0]:
		lienzo.draw_rect(Rect2(x, 18, 1, 9), Color("ac9b5b"))
		lienzo.draw_rect(Rect2(x - 1, 16, 3, 4), Color("695334"))


static func _templo(lienzo: CanvasItem) -> void:
	lienzo.draw_rect(Rect2(5, 5, 22, 22), Color("71634c"))
	lienzo.draw_rect(Rect2(6, 6, 20, 20), Color("d9cba5"))
	lienzo.draw_rect(Rect2(8, 8, 16, 16), Color("91825f"))
	lienzo.draw_rect(Rect2(13, 9, 6, 14), Color("fff3cf"))
	lienzo.draw_rect(Rect2(9, 13, 14, 6), Color("fff3cf"))
	lienzo.draw_rect(Rect2(14, 10, 2, 12), Color("fffcdf"))


static func _oro(lienzo: CanvasItem, bordes: int) -> void:
	_ribete(lienzo, 15, 1, Color("79532c"))
	_ribete(lienzo, bordes, 2, Color("e1b75c"), 1)
	var centro := Vector2(16, 16)
	_rombo(lienzo, centro + Vector2(0, 1), 9, Color("56321b"))
	_rombo(lienzo, centro, 8, Color("f6ce68"))
	_rombo(lienzo, centro, 6, Color("b2823b"))
	_rombo(lienzo, centro, 3, Color("ffe396"))


static func _rombo(lienzo: CanvasItem, centro: Vector2, radio: float, color: Color) -> void:
	lienzo.draw_colored_polygon(PackedVector2Array([
		centro + Vector2.UP * radio, centro + Vector2.RIGHT * radio,
		centro + Vector2.DOWN * radio, centro + Vector2.LEFT * radio,
	]), color)
