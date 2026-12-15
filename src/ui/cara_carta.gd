class_name CaraCarta
extends Control

# =========================================================
#  LA CARA DE UNA CARTA, compuesta por el juego: no hay un PNG por carta e
#  idioma, solo la ilustracion (Arte.carta). Lo demas se dibuja aqui con la
#  letra del juego, asi el ingles sale de las traducciones.
#
#  Comunes, raras y epicas: marco con dos escalones en cada esquina y el
#  borde del color de su rareza; arriba el nombre y la rareza, en medio la
#  ilustracion en su ventana, la duracion en una franja y el texto abajo.
#  Legendarias: marco granate con bisel dorado, cantoneras labradas y la
#  ilustracion a sangre; los rotulos van con contorno encima del dibujo,
#  sobre dos degradados oscuros.
#
#  Si tu rey la mejora (CartaDef.de_rey), lleva el texto de la mejora y pone
#  MEJORADA al lado de la rareza.
#
#  RESUMIDA, para verla en pequeno (la coleccion): solo el marco, la
#  ilustracion y el nombre debajo, que lo demas no se podria leer.
#
#  Se dibuja en coordenadas de una carta de 384x576 y se escala a 'escala'
#  (0.625 en la carta grande, a la que esta hecha la ilustracion).
# =========================================================

const TAM := Vector2(384, 576)
const ESCALA_ARTE := 0.625
const LETRA := preload("res://assets/fuentes/rogchess_jersey.ttf")
const VENTANA := Rect2(37, 128, 310, 265)
const VENTANA_RESUMIDA := Rect2(37, 37, 310, 265)
const ARTE_LEGENDARIO := Rect2(20, 20, 344, 536)
const ESCALON_ARTE_LEGENDARIO := 3.0
const ORO_SOMBRA := Color("875021")
const ORO_MEDIO := Color("d79a45")
const ORO_CLARO := Color("ffd87a")
const ORO_LUZ := Color("fff0b3")
const CONTORNO := Color("1b0d17")

var escala: float = ESCALA_ARTE
var resumida: bool = false
var id: String = ""
var _def: CartaDef
var _arte: Texture2D
var _emblema: Texture2D


func _init(p_escala: float = ESCALA_ARTE, p_resumida: bool = false) -> void:
	escala = p_escala
	resumida = p_resumida
	custom_minimum_size = (TAM * escala).round()
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# a la escala de la ilustracion, pixel a pixel; a otra, suavizada
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if is_equal_approx(escala, ESCALA_ARTE) else CanvasItem.TEXTURE_FILTER_LINEAR


# 'rey': el del que la juega, por si la mejora.
func poner(p_id: String, rey: String = "") -> void:
	id = p_id
	_def = Catalogo.carta(p_id).de_rey(Catalogo.rey(rey))
	_arte = Arte.carta(p_id)
	_emblema = Arte.sinergia(rey) if _def.mejorada and not resumida else null
	queue_redraw()


func _draw() -> void:
	if _def == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(escala, escala))
	var borde := Rect2(Vector2(1, 1), TAM - Vector2(2, 2))
	if _def.rareza == Rareza.LEGENDARIA:
		_dibujar_legendaria(borde)
	else:
		_dibujar_normal(borde)
	if _emblema != null:
		var caja := Rect2(309, 83, 34, 34)
		if _def.rareza == Rareza.LEGENDARIA:
			caja.position = Vector2(307, 108)
		draw_texture_rect(_emblema, caja, false)
	draw_set_transform(Vector2.ZERO)


func _titulo() -> String:
	return tr(_def.nombre).to_upper()


func _rareza() -> String:
	return (tr(Rareza.NOMBRE[_def.rareza]) + (" · " + tr("Mejorada") if _def.mejorada else "")).to_upper()


func _dibujar_normal(borde: Rect2) -> void:
	var c: Color = Rareza.COLOR[_def.rareza]
	var crema := Color("f2e4c4")
	var tinta := Color("2c201a")
	_placa(borde, 6, Color("151116"))
	_placa(borde.grow(-4), 5, c.lerp(Color("fff4d5"), 0.48))
	_placa(borde.grow(-7), 5, c.darkened(0.26))
	_placa(Rect2(8, 8, 368, 555), 5, c)
	_placa(borde.grow(-14), 4, Color("2c231e"))
	_placa(borde.grow(-18), 4, Color("9c8057"))
	_placa(borde.grow(-21), 3, Color("e8d7b0"))
	if resumida:
		_placa(VENTANA_RESUMIDA.grow(4), 3, Color("22191a"))
		_pintar_ilustracion(VENTANA_RESUMIDA, 2)
		_texto(_titulo(), Rect2(26, 310, 332, 236), 48, 32, tinta, true)
		return
	_placa(Rect2(26, 26, 332, 54), 3, Color("20191a"))
	_placa(Rect2(29, 29, 326, 44), 2, Color("3c2c27"))
	_placa(Rect2(26, 81, 332, 39), 2, Color("49352c"))
	_texto(_titulo(), Rect2(36, 29, 312, 44), 22, 12, crema, true)
	_texto(_rareza(), Rect2(29, 81, 326, 37), 14, 12, c)
	_placa(VENTANA.grow(4), 3, Color("624a35"))
	_placa(VENTANA.grow(2), 3, Color("22191a"))
	_pintar_ilustracion(VENTANA, 2)
	_placa(Rect2(35, 417, 314, 38), 3, Color("271d1a"))
	_placa(Rect2(38, 420, 308, 31), 2, Color("4b362b"))
	_texto(_def.duracion_texto().to_upper(), Rect2(44, 420, 296, 31), 15, 11, crema)
	_texto(tr(_def.texto), Rect2(40, 458, 304, 90), 16, 11, tinta, true)


func _dibujar_legendaria(borde: Rect2) -> void:
	_placa(borde, 7, Color("190b16"))
	_placa(borde.grow(-2), 7, ORO_SOMBRA)
	_placa(borde.grow(-4), 6, ORO_CLARO)
	_placa(borde.grow(-7), 6, ORO_MEDIO)
	_placa(borde.grow(-9), 5, Color("461127"))
	_placa(borde.grow(-11), 5, Color("7e2944"))
	_placa(borde.grow(-15), 4, Color("3b1024"))
	_placa(borde.grow(-17), 4, ORO_MEDIO)
	_pintar_ilustracion(ARTE_LEGENDARIO, ESCALON_ARTE_LEGENDARIO)
	var sombra := Color("190c18b3")
	var transparente := Color(sombra, 0.0)
	_degradado(ARTE_LEGENDARIO.position.y, 171.0, sombra, transparente)
	_degradado(383.0, ARTE_LEGENDARIO.end.y, transparente, sombra)
	_cantonera(Vector2(10, 10), Vector2(1, 1))
	_cantonera(Vector2(TAM.x - 10, 10), Vector2(-1, 1))
	_cantonera(TAM - Vector2(10, 10), Vector2(-1, -1))
	_cantonera(Vector2(10, TAM.y - 10), Vector2(1, -1))
	# reflejos de arista sobre el bisel de fuera
	draw_rect(Rect2(64, 5, 147, 2), ORO_LUZ)
	draw_rect(Rect2(5, 74, 2, 128), ORO_LUZ)
	draw_rect(Rect2(228, 569, 98, 2), ORO_CLARO)
	draw_rect(Rect2(377, 343, 2, 150), ORO_CLARO)
	_joya(Vector2(TAM.x * 0.5, 9), Vector2(12, 6))
	_joya(Vector2(TAM.x * 0.5, TAM.y - 9), Vector2(12, 6))
	if resumida:
		_texto(_titulo(), Rect2(26, 350, 332, 196), 48, 32, ORO_LUZ, true, 12)
		return
	_texto(_titulo(), Rect2(65, 26, 254, 87), 38, 22, ORO_LUZ, true, 6)
	_rotulo(_rareza(), Rect2(50, 111, 284, 28), 19)
	_rotulo(_def.duracion_texto().to_upper(), Rect2(35, 428, 314, 28), 18)
	_texto(tr(_def.texto), Rect2(38, 462, 308, 81), 19, 11, Color("fff3db"), true, 4)


# ------------------------------------------------------------ piezas del dibujo

# Un rectangulo con dos escalones de lado s en cada esquina.
func _escalones(caja: Rect2, s: float) -> PackedVector2Array:
	var x := caja.position.x
	var y := caja.position.y
	var r := caja.end.x
	var b := caja.end.y
	return PackedVector2Array([
		Vector2(x + 2 * s, y), Vector2(r - 2 * s, y), Vector2(r - 2 * s, y + s), Vector2(r - s, y + s),
		Vector2(r - s, y + 2 * s), Vector2(r, y + 2 * s), Vector2(r, b - 2 * s), Vector2(r - s, b - 2 * s),
		Vector2(r - s, b - s), Vector2(r - 2 * s, b - s), Vector2(r - 2 * s, b), Vector2(x + 2 * s, b),
		Vector2(x + 2 * s, b - s), Vector2(x + s, b - s), Vector2(x + s, b - 2 * s), Vector2(x, b - 2 * s),
		Vector2(x, y + 2 * s), Vector2(x + s, y + 2 * s), Vector2(x + s, y + s), Vector2(x + 2 * s, y + s),
	])


func _placa(caja: Rect2, s: float, color: Color) -> void:
	draw_colored_polygon(_escalones(caja, s), color)


func _pintar_ilustracion(caja: Rect2, escalon: float) -> void:
	if _arte == null:
		_placa(caja, escalon, Color("22191a"))
		return
	var vertices := _escalones(caja, escalon)
	var trozo: Rect2 = CasillaRareza.cubrir(_arte.get_size(), caja.size)
	var uv := PackedVector2Array()
	for v: Vector2 in vertices:
		uv.append((trozo.position + (v - caja.position) / caja.size * trozo.size) / _arte.get_size())
	draw_polygon(vertices, PackedColorArray([Color.WHITE]), uv, _arte)


func _degradado(y_arriba: float, y_abajo: float, arriba: Color, abajo: Color) -> void:
	var arte := ARTE_LEGENDARIO
	var franja := PackedVector2Array([
		Vector2(arte.position.x, y_arriba), Vector2(arte.end.x, y_arriba),
		Vector2(arte.end.x, y_abajo), Vector2(arte.position.x, y_abajo),
	])
	for poligono: PackedVector2Array in Geometry2D.intersect_polygons(_escalones(arte, ESCALON_ARTE_LEGENDARIO), franja):
		var colores := PackedColorArray()
		for punto: Vector2 in poligono:
			colores.append(arriba.lerp(abajo, inverse_lerp(y_arriba, y_abajo, punto.y)))
		draw_polygon(poligono, colores)


func _cantonera(origen: Vector2, direccion: Vector2) -> void:
	draw_set_transform(origen * escala, 0.0, direccion * escala)
	var silueta := PackedVector2Array([
		Vector2(0, 68), Vector2(0, 17), Vector2(6, 17), Vector2(6, 9),
		Vector2(14, 9), Vector2(14, 0), Vector2(69, 0), Vector2(69, 5),
		Vector2(60, 5), Vector2(60, 11), Vector2(50, 11), Vector2(50, 18),
		Vector2(42, 18), Vector2(42, 29), Vector2(34, 29), Vector2(34, 37),
		Vector2(26, 37), Vector2(26, 45), Vector2(18, 45), Vector2(18, 52),
		Vector2(11, 52), Vector2(11, 61), Vector2(5, 61), Vector2(5, 68),
	])
	draw_colored_polygon(silueta, Color("47132a"))
	silueta.append(silueta[0])
	draw_polyline(silueta, ORO_MEDIO, 3.0)
	# el filete claro marca el bisel de fuera
	draw_polyline(PackedVector2Array([
		Vector2(4, 51), Vector2(4, 20), Vector2(10, 20), Vector2(10, 13),
		Vector2(18, 13), Vector2(18, 4), Vector2(52, 4),
	]), ORO_LUZ, 2.0)
	_joya(Vector2(23, 23), Vector2(8, 8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(escala, escala))


func _joya(centro: Vector2, radio: Vector2) -> void:
	var norte := centro - Vector2(0, radio.y)
	var este := centro + Vector2(radio.x, 0)
	var sur := centro + Vector2(0, radio.y)
	var oeste := centro - Vector2(radio.x, 0)
	draw_colored_polygon(PackedVector2Array([norte, este, sur, oeste]), ORO_SOMBRA)
	draw_colored_polygon(PackedVector2Array([norte, oeste, centro]), ORO_LUZ)
	draw_colored_polygon(PackedVector2Array([norte, centro, este]), ORO_CLARO)
	draw_colored_polygon(PackedVector2Array([oeste, sur, centro]), ORO_MEDIO)


# Rotulo de legendaria: oro con contorno y una raya con joya a cada lado.
func _rotulo(texto: String, caja: Rect2, puntos: int) -> void:
	var ancho: float = _texto(texto, caja, puntos, 12, ORO_CLARO, false, 4)
	var centro := caja.get_center()
	for lado: float in [-1.0, 1.0]:
		var inicio := centro + Vector2(lado * (ancho * 0.5 + 13), 1)
		var fin := inicio + Vector2(lado * 15, 0)
		draw_line(inicio, fin, ORO_MEDIO, 2)
		_joya(fin, Vector2(5, 5))


# El texto se compone a la medida real (no escalado: se leeria borroso) y
# baja de tamano hasta caber, sin partir palabras. Devuelve su ancho, en medidas de la carta.
func _texto(texto: String, caja: Rect2, inicial: int, minimo: int, color: Color, varias_lineas: bool = false, contorno: int = 0) -> float:
	var real := Rect2(caja.position * escala, caja.size * escala)
	var parrafo := CaraCarta.componer(texto, real.size, maxi(8, roundi(inicial * escala)), maxi(6 if resumida else 8, roundi(minimo * escala)), varias_lineas)
	var pos := real.position + Vector2(0, maxf(0.0, (real.size.y - parrafo.get_size().y) * 0.5))
	draw_set_transform(Vector2.ZERO)
	if contorno > 0:
		parrafo.draw_outline(get_canvas_item(), pos.round(), maxi(2, roundi(contorno * escala)), CONTORNO)
	parrafo.draw(get_canvas_item(), pos.round(), color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(escala, escala))
	return parrafo.get_line_width(0) / escala


static func componer(texto: String, espacio: Vector2, inicial: int, minimo: int, varias_lineas: bool) -> TextParagraph:
	var parrafo := TextParagraph.new()
	parrafo.width = espacio.x
	parrafo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	parrafo.break_flags = TextServer.BREAK_MANDATORY | (TextServer.BREAK_WORD_BOUND if varias_lineas else 0)
	for puntos: int in range(inicial, minimo - 1, -1):
		parrafo.clear()
		parrafo.add_string(texto, LETRA, puntos, TranslationServer.get_locale())
		var medida := parrafo.get_size()
		if (medida.x <= espacio.x and medida.y <= espacio.y) or puntos == minimo:
			break
	return parrafo
