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
#  Cada pareja de portales lleva su color; las casillas que van a arder, el
#  dibujo del volcan, y su zona, un tinte rojizo. La niebla va encima de
#  todo lo que tapa (niebla()).
# =========================================================

const TAM := 32.0
const COLORES := {
	"agua": Color("276478"),
	"puente": Color("86613c"),
	"muro": Color("655d50"),
	"pantano": Color("465734"),
	"templo": Color("a99b73"),
	"oro": Color("a06a32"),
	"hielo": Color("80abbb"),
	"portal": Color("40374c"),
	"volcan": Color("572e2a"),
}
const ORILLAS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const PORTALES: Array[Color] = [Color("c49af9"), Color("7bddc2")]
const ZONA_VOLCAN := Color(0.85, 0.3, 0.12, 0.16)
const NIEBLA := Color("383c56")
# La niebla: una loseta por cada combinacion de lados que dan a lo que se ve
# (N 1, E 2, S 4, O 8), que alli se deshilacha. Ver niebla().
const LOSETAS_NIEBLA: Array[Texture2D] = [
	preload("res://assets/arte/tablero/niebla_0.png"), preload("res://assets/arte/tablero/niebla_1.png"),
	preload("res://assets/arte/tablero/niebla_2.png"), preload("res://assets/arte/tablero/niebla_3.png"),
	preload("res://assets/arte/tablero/niebla_4.png"), preload("res://assets/arte/tablero/niebla_5.png"),
	preload("res://assets/arte/tablero/niebla_6.png"), preload("res://assets/arte/tablero/niebla_7.png"),
	preload("res://assets/arte/tablero/niebla_8.png"), preload("res://assets/arte/tablero/niebla_9.png"),
	preload("res://assets/arte/tablero/niebla_10.png"), preload("res://assets/arte/tablero/niebla_11.png"),
	preload("res://assets/arte/tablero/niebla_12.png"), preload("res://assets/arte/tablero/niebla_13.png"),
	preload("res://assets/arte/tablero/niebla_14.png"), preload("res://assets/arte/tablero/niebla_15.png"),
]
const JIRON := Color("5a6182")


# Que se pinta en cada casilla: el terreno del tablero, los puentes y lo
# que va a arder.
static func casillas(t: TableroEstado) -> Dictionary:
	var out: Dictionary = t.terreno.duplicate()
	for c: Vector2i in t.calientes:
		out[c] = "volcan"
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


# El numero de pareja de cada portal (para su color).
static func parejas(t: TableroEstado) -> Dictionary:
	var out: Dictionary = {}
	for c: Vector2i in t.portales:
		if not out.has(c):
			var n: int = floori(out.size() / 2.0)
			out[c] = n
			out[t.portales[c]] = n
	return out


static func pintar(lienzo: CanvasItem, r: Rect2, tipo: String, c: Vector2i, bordes: int = 15, pareja: int = 0, tiempo: float = 0.0) -> void:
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
		"hielo":
			_hielo(lienzo, fase, bordes)
		"portal":
			_portal(lienzo, pareja, tiempo)
		"volcan":
			_volcan(lienzo, fase, tiempo)
	lienzo.draw_set_transform(Vector2.ZERO)


# La zona del volcan, que puede arder.
static func zona(lienzo: CanvasItem, r: Rect2) -> void:
	lienzo.draw_rect(r, ZONA_VOLCAN)


# Una casilla con niebla: su loseta segun los lados que dan a lo que se ve
# ('orillas', mascara N 1, E 2, S 4, O 8) y, por encima, jirones mas claros
# que la cruzan despacio y se cortan en el borde de la casilla. 'alfa' la
# hace entrar y salir suave.
static func niebla(lienzo: CanvasItem, r: Rect2, c: Vector2i, bordes: int, alfa: float, tiempo: float = 0.0) -> void:
	lienzo.draw_texture_rect(LOSETAS_NIEBLA[bordes & 15], r, false, Color(1, 1, 1, alfa))
	lienzo.draw_set_transform(r.position, 0.0, r.size / TAM)
	var fase: int = posmod(c.x * 17 + c.y * 11, 23)
	for i: int in 3:
		var y: float = 5.0 + i * 9.0 + posmod(fase + i, 3)
		var x: float = fposmod(fase * 3.0 + i * 11.0 + tiempo * (2.0 + i * 0.7), 46.0) - 14.0
		_jiron(lienzo, x, y, 14.0, 2.0, Color(JIRON, 0.45 * alfa))
		_jiron(lienzo, x + 4.0, y + 2.0, 8.0, 1.0, Color(JIRON.darkened(0.15), 0.35 * alfa))
	lienzo.draw_set_transform(Vector2.ZERO)


# Una tira horizontal recortada a la casilla (0..TAM).
static func _jiron(lienzo: CanvasItem, x: float, y: float, ancho: float, alto: float, color: Color) -> void:
	var a: float = maxf(x, 1.0)
	var b: float = minf(x + ancho, TAM - 1.0)
	if b > a:
		lienzo.draw_rect(Rect2(a, y, b - a, alto), color)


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


static func _hielo(lienzo: CanvasItem, fase: int, bordes: int) -> void:
	var y: float = 7.0 + fase * 0.55
	var fisura := PackedVector2Array([
		Vector2(3, y), Vector2(9, y + 3), Vector2(16, y + 1), Vector2(21, y + 5), Vector2(29, y + 7),
	])
	lienzo.draw_polyline(fisura, Color("486f89"), 2.0)
	lienzo.draw_polyline(fisura, Color("c1e3e5"), 1.0)
	lienzo.draw_line(fisura[2], Vector2(19, y - 4), Color("d1eeee"), 1.0)
	lienzo.draw_line(Vector2(7, 26), Vector2(14, 21), Color("bddce4"), 2.0)
	_ribete(lienzo, bordes, 3, Color("3b6479"))
	_ribete(lienzo, bordes, 1, Color("cee9e4"), 1)


static func _portal(lienzo: CanvasItem, pareja: int, tiempo: float) -> void:
	var centro := Vector2(16, 16)
	var color: Color = PORTALES[pareja % PORTALES.size()]
	lienzo.draw_circle(centro, 13, Color("251f30"))
	lienzo.draw_arc(centro, 11, 0.0, TAU, 16, color.darkened(0.31), 2)
	lienzo.draw_arc(centro, 8, tiempo * 1.7, tiempo * 1.7 + PI * 1.5, 12, color, 2)
	if pareja % 2 == 0:
		lienzo.draw_circle(centro, 3, color.lightened(0.27))
	else:
		_rombo(lienzo, centro, 4, color.lightened(0.27))
	for v: Vector2i in ORILLAS:
		_rombo(lienzo, centro + Vector2(v) * 11, 2, color)


static func _volcan(lienzo: CanvasItem, fase: int, tiempo: float) -> void:
	var altas: float = 5.0 + fase * 0.35
	var grieta := PackedVector2Array([
		Vector2(7, 28), Vector2(11, 21), Vector2(19, 18), Vector2(15, altas), Vector2(22, 4),
	])
	var brasa: Color = Color("f29039").lerp(Color("ffe292"), 0.35 + 0.35 * sin(tiempo * 6.0))
	lienzo.draw_polyline(grieta, Color("371b18"), 6)
	lienzo.draw_polyline(grieta, Color("bc4e2e"), 4)
	lienzo.draw_polyline(grieta, brasa, 2)
	lienzo.draw_line(grieta[2], Vector2(30, 21), Color("bc4e2e"), 2)
	_ribete(lienzo, 15, 1, brasa, 2)


static func _rombo(lienzo: CanvasItem, centro: Vector2, radio: float, color: Color) -> void:
	lienzo.draw_colored_polygon(PackedVector2Array([
		centro + Vector2.UP * radio, centro + Vector2.RIGHT * radio,
		centro + Vector2.DOWN * radio, centro + Vector2.LEFT * radio,
	]), color)
