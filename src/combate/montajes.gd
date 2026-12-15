class_name Montajes
extends RefCounted

# Posiciones de salida.


static func clasico() -> TableroEstado:
	var t := TableroEstado.new(8, 8)
	var fila: Array[String] = ["torre", "caballo", "alfil", "reina", "rey", "alfil", "caballo", "torre"]
	for x: int in 8:
		t.colocar(Vector2i(x, 7), fila[x], Bando.BLANCAS)
		t.colocar(Vector2i(x, 6), "peon", Bando.BLANCAS)
		t.colocar(Vector2i(x, 0), fila[x], Bando.NEGRAS)
		t.colocar(Vector2i(x, 1), "peon", Bando.NEGRAS)
	return t


# La de RogChess: cada rey solo, en el centro de su fila del fondo (la
# columna 3 en 8 de ancho, la central si es impar), en llanura de 8x8. Lo
# demas se compra.
static func inicio() -> TableroEstado:
	return campo({})


# El campo de un combate: {lado, forma, terreno, variante} (lo que falte,
# llanura de 8x8), con los reyes en su sitio.
static func campo(c: Dictionary) -> TableroEstado:
	var lado: int = int(c.get("lado", 8))
	var forma: String = String(c.get("forma", Forma.CUADRADO))
	var m: Vector2i = Forma.medidas(forma, lado)
	var t := TableroEstado.new(m.x, m.y)
	for h: Vector2i in Forma.huecos(forma, lado):
		t.huecos[h] = true
	var col: int = floori((m.x - 1) / 2.0)
	t.colocar(Vector2i(col, m.y - 1), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(col, 0), "rey", Bando.NEGRAS)
	Terreno.poner(t, String(c.get("terreno", Terreno.LLANURA)), int(c.get("variante", 0)))
	return t
