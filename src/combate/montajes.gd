class_name Montajes
extends RefCounted

# Posiciones de salida. PROVISIONAL: en RogChess empiezas con el rey y
# despliegas lo que compras (tienda e inventario llegan en la fase 4b). Hasta
# entonces, para poder jugar, se sale con el ejercito clasico.


static func clasico() -> TableroEstado:
	var t := TableroEstado.new(8, 8)
	var fila: Array[String] = ["torre", "caballo", "alfil", "reina", "rey", "alfil", "caballo", "torre"]
	for x: int in 8:
		t.colocar(Vector2i(x, 7), fila[x], Bando.BLANCAS)
		t.colocar(Vector2i(x, 6), "peon", Bando.BLANCAS)
		t.colocar(Vector2i(x, 0), fila[x], Bando.NEGRAS)
		t.colocar(Vector2i(x, 1), "peon", Bando.NEGRAS)
	return t
