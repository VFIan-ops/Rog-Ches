class_name Pixeles
extends RefCounted

# =========================================================
#  DIBUJO PIXEL A PIXEL para los efectos del tablero (cadenas, hilos...).
#  Todo cae en una rejilla de 'px' pixeles de pantalla: los dibujos no se
#  parten ni tiemblan al moverse. Los dibujos pequenos (un eslabon, un
#  carrete) se escriben como filas de letras, cada letra un color de la
#  paleta ('.' = nada), y se preparan una vez como textura (sello).
# =========================================================


static func imagen(filas: Array, colores: Dictionary) -> Image:
	var ancho: int = String(filas[0]).length()
	var img := Image.create_empty(ancho, filas.size(), false, Image.FORMAT_RGBA8)
	for y: int in filas.size():
		var fila: String = filas[y]
		for x: int in ancho:
			img.set_pixel(x, y, colores.get(fila[x], Color.TRANSPARENT))
	return img


static func sello(filas: Array, colores: Dictionary) -> ImageTexture:
	return ImageTexture.create_from_image(imagen(filas, colores))


static func estampar(lienzo: CanvasItem, tex: Texture2D, centro: Vector2, px: float, color := Color.WHITE) -> void:
	var celda: Vector2 = (centro / px).round() - (tex.get_size() * 0.5).floor()
	lienzo.draw_texture_rect(tex, Rect2(celda * px, tex.get_size() * px), false, color)


static func pixel(lienzo: CanvasItem, punto: Vector2, px: float, color: Color) -> void:
	lienzo.draw_rect(Rect2((punto / px).round() * px, Vector2.ONE * px), color)


# El fotograma 'i' de una tira de dibujos cuadrados con 'columnas' por fila.
static func fotograma(lienzo: CanvasItem, tira: Texture2D, i: int, columnas: int, donde: Rect2, color := Color.WHITE) -> void:
	var lado: float = tira.get_width() / float(columnas)
	lienzo.draw_texture_rect_region(tira, donde, Rect2(Vector2(i % columnas, floori(float(i) / columnas)) * lado, Vector2.ONE * lado), color)


# Los pixeles de la recta de p a q (Bresenham), en celdas de la rejilla.
static func recta(p: Vector2, q: Vector2, px: float) -> Array[Vector2i]:
	var a := Vector2i((p / px).round())
	var b := Vector2i((q / px).round())
	var dx: int = absi(b.x - a.x)
	var dy: int = -absi(b.y - a.y)
	var sx: int = 1 if a.x < b.x else -1
	var sy: int = 1 if a.y < b.y else -1
	var error: int = dx + dy
	var trazo: Array[Vector2i] = []
	while true:
		trazo.append(a)
		if a == b:
			break
		var doble: int = 2 * error
		if doble >= dy:
			error += dy
			a.x += sx
		if doble <= dx:
			error += dx
			a.y += sy
	return trazo


# Cuatro esquinas en L alrededor de 'centro' (marcan una pieza elegible).
static func esquinas(lienzo: CanvasItem, centro: Vector2, radio: Vector2, px: float, base: Color, luz: Color) -> void:
	var c: Vector2 = (centro / px).round()
	var r: Vector2 = (radio / px).round()
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			var vertical: Vector2 = c + r * Vector2(x, y) - Vector2(1 if x > 0 else 0, 4 if y > 0 else 0)
			var horizontal: Vector2 = c + r * Vector2(x, y) - Vector2(4 if x > 0 else 0, 1 if y > 0 else 0)
			lienzo.draw_rect(Rect2(vertical * px, Vector2(2, 5) * px), base)
			lienzo.draw_rect(Rect2(horizontal * px, Vector2(5, 2) * px), base)
			pixel(lienzo, (horizontal + Vector2(1, 0)) * px, px, luz)
