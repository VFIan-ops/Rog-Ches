extends RefCounted

# La run (fase 7a): tiradas de rivales y jefes, el estado de la run, la
# tienda del rival con sus favoritas y las dos pantallas montadas.

const COMBATE := preload("res://src/combate/combate.tscn")
const ENCRUCIJADA := preload("res://src/run/encrucijada.tscn")


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _limpiar() -> void:
	EstadoRun.actual = null
	EstadoRun.reyes_desbloqueados.assign(["estandar"])


# ------------------------------------------------------------ rivales

func prueba_misma_semilla_mismo_rival() -> String:
	var a: Dictionary = Rivales.rodar("horda", 2, 0, _rng(7))
	var b: Dictionary = Rivales.rodar("horda", 2, 0, _rng(7))
	return "bien" if a == b else "dos tiradas con la misma semilla salen distintas"


func prueba_favoritas_respetan_la_rareza_maxima() -> String:
	for id: String in Rivales.PLANTILLAS:
		for s: int in 30:
			var r: Dictionary = Rivales.rodar(id, 1, 0, _rng(s))
			if (r["favoritas"] as Array).is_empty():
				return "%s sin favoritas" % id
			for p: String in r["favoritas"]:
				if Rivales.rango(p) > int(r["rareza_max"]):
					return "%s (amenaza 1) trae %s, por encima de su rareza" % [id, p]
	return "bien"


func prueba_gambits_de_su_tema_y_sin_repetir() -> String:
	for id: String in Rivales.PLANTILLAS:
		for s: int in 30:
			var r: Dictionary = Rivales.rodar(id, 3, 0, _rng(s))
			var gs: Array = r["gambits"]
			if gs.size() > 2:
				return "%s con %d gambits" % [id, gs.size()]
			for g: String in gs:
				if not Rivales.PLANTILLAS[id]["gambits"].has(g) or gs.count(g) > 1:
					return "%s trae %s" % [id, g]
				if not g in Gambits.IMPLEMENTADOS:
					return "gambit %s no existe" % g
	return "bien"


func prueba_nivel_de_fuerza_da_la_dificultad() -> String:
	var facil: Dictionary = Rivales.rodar("avaro", 1, 0, _rng(1))
	var dificil: Dictionary = Rivales.rodar("avaro", 3, 0, _rng(1))
	if int(facil["dificultad"]) != IARival.Dificultad.FACIL or int(dificil["dificultad"]) != IARival.Dificultad.DIFICIL:
		return "amenaza 1 deberia ser facil y la 3 dificil"
	return "bien"


func prueba_jefe_elige_lo_fuerte() -> String:
	for s: int in 20:
		var j: Dictionary = Rivales.rodar_jefe("horda", 1, _rng(s))
		if not j["es_jefe"] or j["rey"] != "horda":
			return "el jefe no lleva su rey"
		if (j["favoritas"] as Array).size() != Rivales.JEFE_FAVORITAS:
			return "el jefe trae %d favoritas" % (j["favoritas"] as Array).size()
		if (j["gambits"] as Array).size() != 2:
			return "el jefe trae %d gambits" % (j["gambits"] as Array).size()
		for g: String in j["gambits"]:
			if g in Rivales.GAMBITS_FLOJOS:
				return "el jefe trae un gambit flojo (%s)" % g
	var m: Dictionary = Rivales.rodar_jefe("monarca", 3, _rng(1))
	if (m["gambits"] as Array).size() != 3:
		return "el Soberano deberia traer 3 gambits"
	return "bien"


# ------------------------------------------------------------ la run

func prueba_run_nueva_sortea_un_jefe_de_nivel_1() -> String:
	var r := EstadoRun.nueva("estandar", 3)
	var def: ReyDef = Catalogo.rey(r.jefe)
	return "bien" if def != null and def.nivel == 1 else "el jefe %s no es de nivel 1" % r.jefe


func prueba_encrucijada_ofrece_tres_rivales_distintos() -> String:
	var r := EstadoRun.nueva("estandar", 5)
	var ops: Array = r.opciones()
	if ops.size() != 3:
		return "salen %d rivales" % ops.size()
	var ids: Array = []
	for o: Dictionary in ops:
		if o["id"] in ids:
			return "rival repetido"
		ids.append(o["id"])
	if int(ops[0]["amenaza"]) != r.amenaza_minima():
		return "no hay ninguno a la amenaza minima"
	if r.opciones() != ops:
		return "volver a mirar cambia los rivales"
	return "bien"


func prueba_tres_victorias_y_toca_el_jefe() -> String:
	var r := EstadoRun.nueva("estandar", 9)
	for k: int in 3:
		if r.toca_jefe():
			return "el jefe llega antes de tiempo"
		r.elegir(0)
		r.ganar()
	if not r.toca_jefe():
		return "tras 3 victorias no toca el jefe"
	var ops: Array = r.opciones()
	if ops.size() != 1 or not ops[0]["es_jefe"] or ops[0]["rey"] != r.jefe:
		return "la Encrucijada no ofrece al jefe solo"
	return "bien"


func prueba_vencer_al_jefe_desbloquea_su_rey() -> String:
	_limpiar()
	var r := EstadoRun.nueva("estandar", 11)
	var jefe: String = r.jefe
	for k: int in 3:
		r.elegir(0)
		r.ganar()
	r.elegir(0)
	var out: Dictionary = r.ganar()
	var motivo: String = "bien"
	if out["jefe"] != jefe or out["desbloqueado"] != jefe:
		motivo = "no avisa del jefe vencido"
	elif not jefe in EstadoRun.reyes_desbloqueados:
		motivo = "el rey del jefe no se ha desbloqueado"
	elif r.nivel_jefe != 2 or r.combates != 0 or r.combates_por_jefe() != 2:
		motivo = "no se sube de escalon"
	elif Catalogo.rey(r.jefe).nivel != 2:
		motivo = "el siguiente jefe no es de nivel 2"
	_limpiar()
	return motivo


func prueba_la_amenaza_minima_sube() -> String:
	var r := EstadoRun.nueva("estandar", 2)
	var vistas: Array = []
	for k: int in 5:
		vistas.append(r.amenaza_minima())
		r.elegir(0)
		r.ganar()
	_limpiar()
	# jefe 1: 1, 1, 2 ; jefe: 3 (toca jefe) ; jefe 2, primer combate: 2
	return "bien" if vistas == [1, 1, 2, 3, 2] else "amenazas minimas %s" % str(vistas)


func prueba_perder_acaba_la_run() -> String:
	var r := EstadoRun.nueva("estandar", 4)
	r.elegir(1)
	r.perder()
	if r.activa:
		return "la run sigue tras perder"
	return "bien" if not r.elegir(0) else "se puede elegir rival con la run acabada"


func prueba_cuatro_jefes_y_run_completada() -> String:
	var r := EstadoRun.nueva("estandar", 21)
	var tope: int = 40
	while r.activa and tope > 0:
		tope -= 1
		r.elegir(0)
		r.ganar()
	var motivo: String = "bien"
	if not r.ganada or r.jefes_vencidos.size() != EstadoRun.NIVEL_MAX:
		motivo = "la run no se completa (%d jefes)" % r.jefes_vencidos.size()
	_limpiar()
	return motivo


# ------------------------------------------------------------ tienda del rival

func prueba_tienda_no_pasa_de_su_rareza() -> String:
	var t := Tienda.new(3)
	t.rareza_max = 0
	for k: int in 30:
		t.tirar(20)
		for id: String in t.huecos:
			if id != "" and Rivales.rango(id) > 0:
				return "la tienda comun ofrece %s" % id
	return "bien"


func prueba_tienda_ofrece_mas_sus_favoritas() -> String:
	var con := Tienda.new(5)
	con.favoritas.assign(["reina"])
	var sin := Tienda.new(5)
	var n_con: int = 0
	var n_sin: int = 0
	for k: int in 200:
		con.tirar(15)
		sin.tirar(15)
		n_con += con.huecos.count("reina")
		n_sin += sin.huecos.count("reina")
	return "bien" if n_con > n_sin * 2 else "la reina sale %d veces con favorita y %d sin" % [n_con, n_sin]


# ------------------------------------------------------------ pantallas

func _run_contra_jefe() -> EstadoRun:
	var r := EstadoRun.nueva("estandar", 13)
	for k: int in 3:
		r.elegir(0)
		r.ganar()
	r.elegir(0)
	return r


func prueba_combate_de_la_run_usa_al_rival() -> String:
	EstadoRun.actual = _run_contra_jefe()
	var r: EstadoRun = EstadoRun.actual
	var esc: Node = COMBATE.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var c: Combate = esc.get("combate")
	var motivo: String = "bien"
	if c.reyes[Bando.NEGRAS] != r.jefe:
		motivo = "el rival no lleva el rey del jefe"
	elif esc.get_node_or_null("HUD/Reyes") != null:
		motivo = "en la run no debe salir el selector de reyes"
	elif esc.get_node_or_null("HUD/InfoRun") == null:
		motivo = "falta el cartel de contra quien juegas"
	elif (esc.get("ia") as IARival).tienda.favoritas.size() != Rivales.JEFE_FAVORITAS:
		motivo = "la tienda del rival no lleva sus favoritas"
	else:
		for g: String in r.rival["gambits"]:
			if not g in (c.tablero.gambits.get(Bando.NEGRAS, []) as Array) and not g in (c.gambits_anulados[Bando.NEGRAS] as Array):
				motivo = "falta el gambit %s del jefe" % g
	if motivo == "bien":
		var jefe: String = r.jefe
		esc.call("_al_terminar", Bando.BLANCAS, Combate.MOTIVO_MATE)
		if r.nivel_jefe != 2 or not jefe in EstadoRun.reyes_desbloqueados:
			motivo = "ganar el combate no cuenta en la run"
	esc.free()
	_limpiar()
	return motivo


func prueba_perder_en_combate_acaba_la_run() -> String:
	EstadoRun.actual = EstadoRun.nueva("estandar", 17)
	EstadoRun.actual.elegir(0)
	var esc: Node = COMBATE.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	esc.call("_al_terminar", Bando.NEGRAS, Combate.MOTIVO_MATE)
	var motivo: String = "bien" if not EstadoRun.actual.activa else "la run sigue tras perder"
	esc.free()
	_limpiar()
	return motivo


func prueba_tablas_repiten_el_mismo_rival() -> String:
	EstadoRun.actual = EstadoRun.nueva("estandar", 19)
	EstadoRun.actual.elegir(1)
	var rival: Dictionary = EstadoRun.actual.rival
	var esc: Node = COMBATE.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	esc.call("_al_terminar", "", Combate.MOTIVO_TABLAS)
	esc.call("_al_pulsar_final")
	var r: EstadoRun = EstadoRun.actual
	var motivo: String = "bien"
	if not r.activa or r.rival != rival or r.combates != 0:
		motivo = "las tablas cambian la run"
	elif (esc.get("combate") as Combate).acabado:
		motivo = "no ha empezado otra partida"
	esc.free()
	_limpiar()
	return motivo


func prueba_pantalla_de_encrucijada() -> String:
	_limpiar()
	var esc: Encrucijada = ENCRUCIJADA.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var motivo: String = "bien"
	if esc.find_child("Empezar", true, false) == null or esc.find_child("Rey_estandar", true, false) == null:
		motivo = "sin run no sale la eleccion de rey"
	else:
		esc.empezar_run()
		var fila: Node = esc.find_child("Rivales", true, false)
		if EstadoRun.actual == null or fila == null or fila.get_child_count() != 3:
			motivo = "al empezar no salen 3 rivales"
		else:
			esc.abandonar()
			if EstadoRun.actual.activa or esc.find_child("Empezar", true, false) == null:
				motivo = "abandonar no vuelve a la eleccion de rey"
	esc.free()
	_limpiar()
	return motivo
