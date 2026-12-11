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
# columna 3 en 8x8, la central si el lado es impar). Lo demas se compra.
static func inicio(lado: int = 8) -> TableroEstado:
	var t := TableroEstado.new(lado, lado)
	var col: int = (lado - 1) / 2
	t.colocar(Vector2i(col, lado - 1), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(col, 0), "rey", Bando.NEGRAS)
	return t
