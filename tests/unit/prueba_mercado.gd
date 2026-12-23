extends RefCounted

# Los eventos de la tienda (caido y desertor) y el mercado negro.

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _combate() -> Combate:
	var c := Combate.new(Montajes.inicio())
	c.tienda = Tienda.new(1)
	c.empezar()
	return c


func _poner_trueque(c: Combate, recibes: String, entregas: String, n: int) -> void:
	c.tienda.mercado = true
	c.tienda.trueque = {"recibes": recibes, "entregas": entregas, "cuantas": n}


func prueba_la_baja_mas_cara_vuelve_a_mitad_de_precio() -> String:
	var c := _combate()
	c.tienda.tomar_eventos({"caido": ["peon", "torre", "caballo"], "desertor": ["alfil"]}, 1.0)
	c.tienda.tirar(1)
	if c.tienda.huecos[0] != "torre" or c.tienda.precio(0) != 30:
		return "el caido es %s a %d" % [c.tienda.huecos[0], c.tienda.precio(0)]
	if c.tienda.huecos[1] != "alfil" or c.tienda.precio(1) != 23 or c.tienda.evento_en(1) != "desertor":
		return "el desertor es %s a %d" % [c.tienda.huecos[1], c.tienda.precio(1)]
	c.economia.oro[B] = 100
	c.tienda.reroll(c.economia, B, 1)
	if c.tienda.huecos[0] != "torre":
		return "el cambio de escaparate se lo lleva"
	c.tienda.comprar(0, c.economia, B)
	c.tienda.reroll(c.economia, B, 1)
	return "bien" if c.tienda.evento_en(0) == "" else "vuelve despues de comprarlo"


func prueba_lo_que_no_se_vende_no_vuelve() -> String:
	var c := _combate()
	c.tienda.tomar_eventos({"caido": ["arconte", "caballo_torre"], "desertor": []}, 1.0)
	return "bien" if c.tienda.ofertas.is_empty() else "sale %s" % c.tienda.ofertas


func prueba_las_bajas_duran_una_ronda() -> String:
	var c := _combate()
	c.call("_al_perder_pieza", Vector2i(0, 1), Pieza.new("torre", N))
	if (c.bajas_ronda[N] as Array).size() != 1:
		return "no apunta la baja"
	c.terminar_turno()
	c.terminar_turno()
	return "bien" if (c.bajas_ronda[N] as Array).is_empty() else "la baja sigue apuntada"


func prueba_abre_cuatro_rondas_de_cada_seis() -> String:
	var abiertos: Array[int] = []
	for turno: int in range(1, 16):
		if Mercado.toca(turno):
			abiertos.append(turno)
	return "bien" if abiertos == ([4, 5, 6, 7, 10, 11, 12, 13] as Array[int]) else "abre en %s" % [abiertos]


func prueba_abre_con_un_trueque_y_se_cierra() -> String:
	var c := _combate()
	for turno: int in [4, 5, 6, 7, 8]:
		c.turno.numero = turno
		Mercado.al_empezar_turno(c)
		if c.tienda.mercado != (turno < 8):
			return "en el turno %d, mercado %s" % [turno, c.tienda.mercado]
		if turno < 8 and c.tienda.trueque.is_empty():
			return "sin trueque en el turno %d" % turno
	return "bien" if c.tienda.trueque.is_empty() else "se cierra con el trueque puesto"


func prueba_se_entrega_una_rareza_menos() -> String:
	var casos: Dictionary = {
		["arconte", "torre"]: 2, ["caballo_torre", "grillete"]: 2, ["alfil", "bruja"]: 2,
		["baby_alfil", "peon"]: 2,     # 12 de 21, el 57 %
		["caballo", "peon"]: 0,        # 12 de 30 no llega
		["reina", "caballo"]: 0,       # dos rarezas de golpe
	}
	for caso: Array in casos:
		var n: int = Mercado.cuantas(caso[0], caso[1])
		if n != casos[caso]:
			return "%s por %s: %d" % [caso[0], caso[1], n]
	return "bien"


func prueba_los_trueques_son_posibles() -> String:
	for semilla: int in 40:
		var c := Combate.new(Montajes.inicio())
		c.tienda = Tienda.new(semilla)
		c.empezar()
		var t: Dictionary = Mercado.buscar(c)
		if t.is_empty():
			return "sin trueque con la semilla %d" % semilla
		if Mercado.cuantas(t["recibes"], t["entregas"]) != t["cuantas"] or not Catalogo.pieza(t["entregas"]).en_tienda:
			return "trueque imposible: %s" % t
	return "bien"


func prueba_paga_primero_con_el_inventario() -> String:
	var c := _combate()
	c.tablero.colocar(Vector2i(0, 5), "bruja", B)
	c.tablero.colocar(Vector2i(0, 4), "bruja", B)
	c.economia.guardar(B, "bruja")
	_poner_trueque(c, "caballo_torre", "bruja", 2)
	var motivo: String = c.cambiar_en_mercado()
	if motivo != "":
		return motivo
	if c.economia.items(B) != ["caballo_torre"]:
		return "inventario %s" % [c.economia.items(B)]
	if c.tablero.hay_pieza(Vector2i(0, 5)) or not c.tablero.hay_pieza(Vector2i(0, 4)):
		return "no quita la mas atrasada"
	if not (c.cementerio[B] as Array).is_empty() or not (c.bajas_ronda[B] as Array).is_empty():
		return "cuenta como baja"
	return "bien" if c.tienda.trueque.is_empty() and c.tienda.mercado else "el trueque sigue ahi"


func prueba_sin_piezas_o_sin_hueco_no_se_cambia() -> String:
	var c := _combate()
	_poner_trueque(c, "caballo_torre", "bruja", 2)
	if not c.cambiar_en_mercado().begins_with("NECESITAS 2"):
		return "deja cambiar sin piezas"
	c.tablero.colocar(Vector2i(0, 5), "bruja", B)
	c.tablero.colocar(Vector2i(0, 4), "bruja", B)
	for i: int in Economia.HUECOS:
		c.economia.guardar(B, "peon")
	if c.cambiar_en_mercado() != "INVENTARIO LLENO":
		return "deja cambiar con el inventario lleno"
	return "bien" if c.tablero.hay_pieza(Vector2i(0, 5)) else "se queda las piezas sin dar nada"


func prueba_dice_cuantos_turnos_le_quedan() -> String:
	var quedan: Array[int] = []
	for turno: int in [4, 5, 6, 7]:
		quedan.append(Mercado.quedan(turno))
	return "bien" if quedan == ([4, 3, 2, 1] as Array[int]) else "quedan %s" % [quedan]


# Con una reina, el arconte sale en uno de cada dos mercados.
func prueba_el_arconte_se_puede_conseguir() -> String:
	var sale: int = 0
	for semilla: int in 60:
		var c := Combate.new(Montajes.inicio())
		c.tienda = Tienda.new(semilla)
		c.empezar()
		c.economia.guardar(B, "reina")
		var t: Dictionary = Mercado.buscar(c)
		if t["recibes"] == "arconte" and t["entregas"] == "reina":
			sale += 1
			if t["cuantas"] != 1:
				return "pide %d reinas" % t["cuantas"]
	return "bien" if sale >= 15 else "sale %d de 60 veces" % sale
