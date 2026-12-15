extends RefCounted

# Las cartas que mejora cada rey (ReyDef.sinergia_cartas).

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _combate(rey: String, semilla: int = 1) -> Combate:
	var t := TableroEstado.new(8, 8)
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(4, 0), "rey", N)
	var c := Combate.new(t)
	c.tienda = Tienda.new(semilla)
	c.poner_rey(B, rey)
	c.empezar()
	c.azar.seed = semilla
	return c


func _usar(c: Combate, id: String, objetivo: Vector2i = Vector2i(-1, -1), objetivo2: Vector2i = Vector2i(-1, -1)) -> bool:
	c.economia.guardar_carta(B, id)
	return c.usar_carta(c.economia.cartas[B].size() - 1, objetivo, objetivo2)


func _contar(c: Combate, tipo: String) -> int:
	var n: int = 0
	for casilla: Vector2i in c.tablero.casillas_de(B):
		n += int(c.tablero.pieza_en(casilla).tipo == tipo)
	return n


func prueba_cada_mejora_tiene_su_texto() -> String:
	for id: String in Catalogo.todos("reyes"):
		var rey: ReyDef = Catalogo.rey(id)
		for carta: String in rey.sinergia_cartas:
			var def: CartaDef = Catalogo.carta(carta)
			if def == null or not rey.sinergia_textos.has(carta):
				return "%s: falta %s" % [id, carta]
			var mejor: CartaDef = def.de_rey(rey)
			if not mejor.mejorada or mejor.texto == def.texto or def.mejorada:
				return "%s no cambia el texto de %s" % [id, carta]
			if Cartas.TURNOS.has(carta) and int(Cartas.TURNOS[carta][1]) > 0 and mejor.turnos != int(Cartas.TURNOS[carta][1]):
				return "%s dice %d turnos" % [carta, mejor.turnos]
	return "bien"


func prueba_las_que_duran_duran_mas() -> String:
	for caso: Array in [["horda", "peon_rapido", 5], ["vidente", "campo_encantado", 5], ["avaro", "regateador_magistral", 4],
			["nigromante", "ultimo_aliento", 5], ["emperador", "dominio_imperial", -1], ["estandar", "peon_rapido", 3]]:
		var c := _combate(caso[0])
		if not _usar(c, caso[1]):
			return "%s no se usa" % caso[1]
		var turnos: int = c.tablero.efectos[B][caso[1]]["turnos"]
		if turnos != caso[2]:
			return "%s con %s dura %d" % [caso[1], caso[0], turnos]
	return "bien"


func prueba_la_horda_trae_mas_gente() -> String:
	var c := _combate("horda")
	_usar(c, "peloton_peon")
	if _contar(c, "peon") != 4:
		return "%d peones" % _contar(c, "peon")
	c = _combate("horda")
	_usar(c, "hermandad")
	if _contar(c, "asesino") != 3:
		return "%d asesinos" % _contar(c, "asesino")
	c = _combate("horda")
	c.economia.oro[B] = 50
	_usar(c, "mercenarios")
	return "bien" if _contar(c, "asesino") == 4 else "%d mercenarios" % _contar(c, "asesino")


func prueba_eliges_que_evoluciona() -> String:
	for caso: Array in [["monarca", "evolucion"], ["alquimista", "mejora_aleatoria"], ["caballeria", "mejora_de_caballo"]]:
		var c := _combate(caso[0])
		c.tablero.colocar(Vector2i(0, 6), "caballo", B)
		c.tablero.colocar(Vector2i(1, 6), "peon", B)
		c.economia.guardar_carta(B, caso[1])
		if not Vector2i(0, 6) in c.objetivos_carta(0):
			return "%s no deja elegir" % caso[1]
		c.usar_carta(0, Vector2i(0, 6))
		if not c.tablero.pieza_en(Vector2i(0, 6)).tipo in Reyes.CABALLOS_EVOLUCIONADOS:
			return "%s no evoluciona la elegida" % caso[1]
	var normal := _combate("estandar")
	normal.tablero.colocar(Vector2i(0, 6), "caballo", B)
	return "bien" if _usar(normal, "mejora_de_caballo") and _contar(normal, "caballo") == 0 else "sin mejora no va al azar"


func prueba_el_avaro_negocia() -> String:
	var c := _combate("avaro")
	var antes: int = c.economia.oro[B]
	_usar(c, "tributo_forzoso")
	Cartas.al_expirar(c, B, "tributo_forzoso")
	if c.economia.oro[B] != antes:
		return "el tributo cuesta %d" % (antes - int(c.economia.oro[B]))
	_usar(c, "moneda_antigua")
	var gana: int = int(c.economia.oro[B]) - antes
	return "bien" if gana >= 14 and gana <= 28 else "la moneda da %d" % gana


func prueba_la_fortaleza_envenena_tres_por_tres() -> String:
	var c := _combate("fortaleza")
	c.tablero.colocar(Vector2i(2, 2), "torre", N)
	c.tablero.colocar(Vector2i(3, 2), "peon", N)
	c.tablero.colocar(Vector2i(6, 2), "peon", N)
	_usar(c, "casilla_trampa", Vector2i(2, 2))
	if c.tablero.pieza_en(Vector2i(3, 2)).veneno <= 0 or c.tablero.pieza_en(Vector2i(6, 2)).veneno > 0:
		return "no es de 3x3"
	_usar(c, "broche_del_constructor")
	return "bien" if c.tienda.rebaja == 5 else "el broche quita %d" % c.tienda.rebaja


func prueba_el_soberano_corona_antes() -> String:
	var c := _combate("monarca")
	_usar(c, "promocion_exclusiva")
	c.tablero.colocar(Vector2i(0, 2), "peon", B)
	if not c.jugar(Vector2i(0, 2), Vector2i(0, 1)):
		return "el peon no avanza"
	return "bien" if c.tablero.pieza_en(Vector2i(0, 1)).tipo == "arconte" else "no corona en la septima"


func prueba_el_hereje_infiltra_a_todos() -> String:
	var c := _combate("heresiarca")
	c.tablero.colocar(Vector2i(0, 7), "emperador", B)
	c.tablero.colocar(Vector2i(1, 6), "peon", B)
	c.tablero.colocar(Vector2i(7, 7), "baby_alfil", B)
	c.tablero.colocar(Vector2i(6, 6), "peon", B)
	if Vector2i(2, 5) in c.jugadas(Vector2i(0, 7)):
		return "el emperador atraviesa sin la carta"
	_usar(c, "infiltracion_del_alfil")
	if not Vector2i(2, 5) in c.jugadas(Vector2i(0, 7)) or not Vector2i(5, 5) in c.jugadas(Vector2i(7, 7)):
		return "no atraviesan"
	return "bien" if not Vector2i(4, 4) in c.jugadas(Vector2i(7, 7)) else "el baby alfil anda de mas"


func prueba_el_nigromante_revive_dos() -> String:
	var c := _combate("nigromante")
	c.cementerio[B] = ["torre", "caballo", "alfil"]
	_usar(c, "lazaro")
	if _contar(c, "alfil") != 1 or _contar(c, "caballo") != 1 or c.cementerio[B] != ["torre"]:
		return "quedan %s" % [c.cementerio[B]]
	c = _combate("nigromante")
	c.cementerio[N] = ["reina"]
	_usar(c, "la_marcha_de_los_caidos")
	return "bien" if _contar(c, "reina") == 1 else "no alza a la rival"


func prueba_la_guardia_dura_dos_turnos() -> String:
	var c := _combate("baluarte")
	c.tablero.colocar(Vector2i(0, 5), "torre", B)
	var torre: Pieza = c.tablero.pieza_en(Vector2i(0, 5))
	_usar(c, "torre_inamovible", Vector2i(0, 5))
	var dura: Array[bool] = []
	for i: int in 3:
		dura.append(torre.protegida)
		c.terminar_turno()
		c.terminar_turno()
	return "bien" if dura == ([true, true, false] as Array[bool]) else "protegida: %s" % [dura]
