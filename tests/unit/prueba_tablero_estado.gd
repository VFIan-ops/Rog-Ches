extends RefCounted


func prueba_mover_deja_la_casilla_vacia() -> String:
	var t := TableroEstado.new()
	t.poner(Vector2i(4, 6), {"tipo": "PEON", "bando": "blancas"})
	t.mover(Vector2i(4, 6), Vector2i(4, 4))
	if not t.pieza_en(Vector2i(4, 6)).is_empty():
		return "la casilla de salida sigue ocupada"
	if t.pieza_en(Vector2i(4, 4)).get("tipo", "") != "PEON":
		return "el peon no ha llegado"
	return ""


func prueba_tablero_6x6() -> String:
	var t := TableroEstado.new(6, 6)
	if t.dentro(Vector2i(6, 0)):
		return "la columna 6 no existe en un 6x6"
	return ""
