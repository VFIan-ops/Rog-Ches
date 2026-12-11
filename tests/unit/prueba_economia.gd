extends RefCounted

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _combate() -> Combate:
	var c := Combate.new(Montajes.inicio())
	c.tienda = Tienda.new(1)
	c.empezar()
	return c


func prueba_el_primer_turno_no_cobra() -> String:
	var c := _combate()
	if c.economia.oro[B] != 15:
		return "empiezas con %d" % c.economia.oro[B]
	c.terminar_turno()
	c.terminar_turno()
	return "bien" if c.economia.oro[B] == 30 else "en la ronda 2 tienes %d (15 + 15)" % c.economia.oro[B]


func prueba_comprar_paga_y_guarda() -> String:
	var c := _combate()
	c.economia.oro[B] = 100
	c.tienda.huecos = ["caballo", "peon", "alfil"]
	if not c.tienda.comprar(0, c.economia, B):
		return "no deja comprar"
	if c.economia.oro[B] != 70 or c.economia.items(B) != ["caballo"]:
		return "oro %d, inventario %s" % [c.economia.oro[B], c.economia.items(B)]
	if c.tienda.huecos[0] != "" or c.tienda.comprar(0, c.economia, B):
		return "el hueco comprado se puede volver a comprar"
	return "bien"


func prueba_sin_oro_no_se_compra() -> String:
	var c := _combate()
	c.tienda.huecos = ["reina", "", ""]
	return "bien" if not c.tienda.comprar(0, c.economia, B) else "ha comprado una reina con 15"


func prueba_inventario_de_seis() -> String:
	var e := Economia.new()
	for i: int in 6:
		e.guardar(B, "peon")
	return "bien" if not e.guardar(B, "peon") else "caben 7"


func prueba_vender_da_la_mitad() -> String:
	var e := Economia.new()
	e.guardar(B, "caballo")
	var antes: int = e.oro[B]
	var cobro: int = e.vender(B, 0)
	return "bien" if cobro == 15 and e.oro[B] == antes + 15 and e.items(B).is_empty() else "cobro %d" % cobro


func prueba_reroll_dobla_y_vuelve_a_la_base() -> String:
	var c := _combate()
	c.economia.oro[B] = 1000
	var precios: Array[int] = []
	for i: int in 3:
		precios.append(c.tienda.precio_reroll())
		c.tienda.reroll(c.economia, B, 1)
	if precios != [10, 20, 40]:
		return "precios %s" % [precios]
	c.terminar_turno()
	c.terminar_turno()
	return "bien" if c.tienda.precio_reroll() == 10 else "no vuelve a 10: %d" % c.tienda.precio_reroll()


func prueba_escaparate_sin_repetidas_y_con_movimiento() -> String:
	var t := Tienda.new(3)
	for i: int in 50:
		t.tirar(1 + i % 40)
		var vistos: Array[String] = []
		for id: String in t.huecos:
			if id in vistos:
				return "repetida: %s" % [t.huecos]
			if not id in Movimientos.TIPOS:
				return "ofrece %s, que aun no se mueve" % id
			vistos.append(id)
	return "bien"


func prueba_al_final_salen_mas_caras() -> String:
	var t := Tienda.new()
	var p1: Dictionary = t.pesos(1)
	var p30: Dictionary = t.pesos(30)
	if float(p1["comun"]) <= float(p30["comun"]):
		return "las comunes no bajan"
	return "bien" if float(p30["legendaria"]) > float(p1["legendaria"]) else "las legendarias no suben"


func prueba_despliegue_alrededor_del_rey() -> String:
	var c := _combate()
	c.economia.guardar(B, "caballo")
	var cs: Array[Vector2i] = c.casillas_despliegue(0)
	# rey en (3,7): 5 casillas libres a su alrededor
	if cs.size() != 5:
		return "%d casillas: %s" % [cs.size(), cs]
	if not c.desplegar(0, Vector2i(3, 6)):
		return "no despliega"
	var p: Pieza = c.tablero.pieza_en(Vector2i(3, 6))
	if p == null or p.tipo != "caballo" or p.bando != B:
		return "no ha aparecido el caballo"
	return "bien" if c.economia.items(B).is_empty() else "sigue en el inventario"


func prueba_recien_desplegada_no_se_mueve() -> String:
	var c := _combate()
	c.economia.guardar(B, "caballo")
	c.desplegar(0, Vector2i(3, 6))
	if not c.jugadas(Vector2i(3, 6)).is_empty():
		return "se mueve el mismo turno"
	c.terminar_turno()
	c.terminar_turno()
	return "bien" if not c.jugadas(Vector2i(3, 6)).is_empty() else "tampoco se mueve el turno siguiente"


func prueba_dos_despliegues_por_turno() -> String:
	var c := _combate()
	for i: int in 3:
		c.economia.guardar(B, "caballo")
	c.desplegar(0, Vector2i(2, 6))
	c.desplegar(0, Vector2i(4, 6))
	if c.desplegar(0, Vector2i(3, 6)):
		return "ha desplegado un tercero"
	c.terminar_turno()
	c.terminar_turno()
	return "bien" if c.desplegar(0, Vector2i(3, 6)) else "no puede desplegar el turno siguiente"


func prueba_no_se_despliega_en_casilla_amenazada() -> String:
	var c := _combate()
	c.tablero.colocar(Vector2i(2, 2), "torre", N)
	c.economia.guardar(B, "caballo")
	return "bien" if not Vector2i(2, 6) in c.casillas_despliegue(0) else "deja desplegar donde ataca la torre"


func prueba_peon_solo_en_su_mitad() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(3, 4), "rey", B)
	t.colocar(Vector2i(7, 0), "rey", N)
	for c: Vector2i in Economia.casillas_despliegue(t, B, "peon"):
		if c.y < 4:
			return "peon desplegable en la fila %d" % c.y
	return "bien" if Vector2i(3, 3) in Economia.casillas_despliegue(t, B, "torre") else "la torre tampoco va delante"


func prueba_no_despliega_en_turno_ajeno() -> String:
	var c := _combate()
	c.economia.guardar(B, "caballo")
	c.terminar_turno()
	return "bien" if not c.desplegar(0, Vector2i(3, 6)) else "las blancas despliegan en turno negro"
