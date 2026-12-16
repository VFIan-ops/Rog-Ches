extends RefCounted

# La run (fase 7a): tiradas de rivales y jefes, el estado de la run, la
# tienda del rival con sus favoritas y las dos pantallas montadas.

const COMBATE := preload("res://src/combate/combate.tscn")
const ENCRUCIJADA := preload("res://src/run/encrucijada.tscn")


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


# Elige el primero, gana y cobra el premio (los primeros del draft).
func _ganar(r: EstadoRun) -> Dictionary:
	r.elegir(0)
	var out: Dictionary = r.ganar()
	if not r.premio.is_empty():
		r.cobrar(range(int(r.premio["elegir"])))
	return out


func _limpiar() -> void:
	Encrucijada.abrir_en_tienda = false
	EstadoRun.actual = null
	Progreso.reiniciar()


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
		_ganar(r)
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
		_ganar(r)
	var out: Dictionary = _ganar(r)
	var motivo: String = "bien"
	if out["jefe"] != jefe or out["desbloqueado"] != jefe:
		motivo = "no avisa del jefe vencido"
	elif not jefe in Progreso.reyes_desbloqueados:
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
		_ganar(r)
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
		_ganar(r)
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
	var sin_favoritas := Tienda.new(5)
	var n_con: int = 0
	var n_sin: int = 0
	for k: int in 200:
		con.tirar(15)
		sin_favoritas.tirar(15)
		n_con += con.huecos.count("reina")
		n_sin += sin_favoritas.huecos.count("reina")
	return "bien" if n_con > n_sin * 2 else "la reina sale %d veces con favorita y %d sin" % [n_con, n_sin]


# ------------------------------------------------------------ pantallas

func _run_contra_jefe() -> EstadoRun:
	var r := EstadoRun.nueva("estandar", 13)
	for k: int in 3:
		_ganar(r)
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
		if r.nivel_jefe != 2 or not jefe in Progreso.reyes_desbloqueados:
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


func prueba_las_tablas_se_pagan_para_repetir() -> String:
	_limpiar()
	var r := EstadoRun.nueva("estandar", 19)
	EstadoRun.actual = r
	r.elegir(1)
	var rival: Dictionary = r.rival
	var esc: Node = COMBATE.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	esc.call("_al_terminar", "", Combate.MOTIVO_TABLAS)
	esc.free()
	var enc: Encrucijada = ENCRUCIJADA.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(enc)
	var motivo: String = "bien"
	if not r.activa or not r.en_tablas or r.rival != rival:
		motivo = "las tablas cambian la run"
	elif enc.find_child("Acabar", true, false) == null or enc.find_child("Repetir", true, false) != null:
		motivo = "sin medallas solo se puede acabar"
	elif r.pagar_tablas():
		motivo = "repite sin pagar"
	else:
		Progreso.medallas = 7
		if not r.pagar_tablas() or Progreso.medallas != 5 or r.en_tablas or r.rival != rival:
			motivo = "pagar no deja repetir contra el mismo"
		elif r.coste_tablas() != 2 * EstadoRun.COSTE_TABLAS:
			motivo = "las segundas no cuestan mas"
		else:
			r.en_tablas = true
			enc.acabar_en_tablas()
			if r.activa or r.final != "tablas" or enc.find_child("Resumen", true, false) == null:
				motivo = "dejarlo en tablas no acaba la run"
	enc.free()
	_limpiar()
	return motivo


func prueba_el_primer_premio_es_un_gambit() -> String:
	var r := EstadoRun.nueva("estandar", 21)
	for o: Dictionary in r.opciones():
		if o["recompensa"]["tipo"] != "gambit" or not o["recompensa"].has("medallas"):
			return "un rival no promete el primer gambit"
	r.elegir(0)
	r.ganar()
	if (r.premio["items"] as Array).size() != 2:
		return "no da a elegir entre 2"
	for it: Dictionary in r.premio["items"]:
		if not it["id"] in Rivales.GAMBITS_FLOJOS:
			return "ofrece %s, que no es flojo" % it["id"]
	r.cobrar([0])
	for o: Dictionary in r.opciones():
		if (o["recompensa"] as Dictionary).has("de"):
			return "con un gambit ya, el premio sigue siendo el primero"
	return "bien"


func prueba_el_combate_se_cuenta_en_el_resumen() -> String:
	_limpiar()
	var r := EstadoRun.nueva("estandar", 23)
	EstadoRun.actual = r
	r.elegir(0)
	var esc: CombateEscena = COMBATE.instantiate()
	esc.rival_al_azar = false
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var c: Combate = esc.combate
	c.economia.ganar(Bando.BLANCAS, 20)
	c.economia.pagar(Bando.BLANCAS, 15)
	c.tablero.colocar(Vector2i(0, 3), "peon", Bando.NEGRAS)
	c.tablero.capturar(Vector2i(0, 3))
	c.tablero.colocar(Vector2i(0, 4), "peon", Bando.BLANCAS)
	c.tablero.capturar(Vector2i(0, 4))
	esc.call("_al_terminar", Bando.NEGRAS, Combate.MOTIVO_MATE)
	var cierre: bool = esc.cierre != null and esc.cierre.find_child("Seguir", true, false) != null
	esc.free()
	var motivo: String = "bien"
	var filas: Array = VistaResumen.filas(r)
	if not cierre:
		motivo = "no sale el cartel del final"
	elif int(r.cuentas["oro"]) != 20 or int(r.cuentas["capturas"]) != 1 or int(r.cuentas["bajas"]) != 1:
		motivo = "cuenta %s" % r.cuentas
	elif r.final != "derrota" or not ["RIVAL ALCANZADO", r.ultimo_rival.to_upper()] in filas:
		motivo = "el resumen no dice contra quien has caido: %s" % [filas]
	elif filas.any(func(f: Array) -> bool: return f[0] == "CARTAS JUGADAS"):
		motivo = "ensena una cuenta a cero"
	_limpiar()
	return motivo


func prueba_los_gambits_se_explican_al_empezar() -> String:
	EstadoRun.actual = _run_contra_jefe()
	var r: EstadoRun = EstadoRun.actual
	var esc: CombateEscena = COMBATE.instantiate()
	esc.rival_al_azar = false
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var motivo: String = "bien"
	if esc.gambits_activos == null:
		motivo = "no sale el cartel de los gambits"
	else:
		for g: String in r.rival["gambits"]:
			if esc.gambits_activos.find_child("Ficha_" + g, true, false) == null:
				motivo = "falta %s" % g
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
		var maquina: bool = esc.find_child("Maquina", true, false) != null and esc.find_child("Rodillo4", true, false) != null
		esc.continuar()
		var fila: Node = esc.find_child("Rivales", true, false)
		if not maquina:
			motivo = "al empezar no sale la maquina del equipo inicial"
		elif EstadoRun.actual == null or fila == null or fila.get_child_count() != 3:
			motivo = "tras el equipo inicial no salen 3 rivales"
		else:
			esc.abandonar()
			if not EstadoRun.actual.activa:
				motivo = "abandona a la primera, sin preguntar"
			esc.abandonar()
			if motivo != "bien":
				pass
			elif EstadoRun.actual.activa or esc.find_child("Resumen", true, false) == null:
				motivo = "abandonar no ensena el resumen de la run"
			else:
				esc.nueva_run()
				if esc.find_child("Empezar", true, false) == null:
					motivo = "NUEVA RUN no vuelve a la eleccion de rey"
	esc.free()
	_limpiar()
	return motivo


# ------------------------------------------------------------ equipo y premios (7b)

func prueba_equipo_inicial() -> String:
	var r := EstadoRun.nueva("estandar", 31)
	var rarezas_piezas: Array[String] = []
	for id: String in r.sorteo_piezas():
		rarezas_piezas.append(Catalogo.pieza(id).rareza)
	if rarezas_piezas != [Rareza.COMUN, Rareza.COMUN, Rareza.RARA, Rareza.EPICA, Rareza.LEGENDARIA]:
		return "rarezas de las piezas sorteadas: %s" % str(rarezas_piezas)
	for id: String in r.mazo:
		if not Catalogo.carta(id).encaja_en_equipo(r.piezas, r.rey):
			return "%s necesita una pieza que no ha salido" % id
	for rareza: String in Rareza.ORDEN:
		var m: int = 0
		for c: String in r.mazo:
			if Catalogo.carta(c).rareza == rareza:
				m += 1
		if m != int(EstadoRun.MAZO_INICIAL[rareza]):
			return "%d cartas %s en el mazo" % [m, rareza]
	if r.cartas.size() != 20 or r.mazo.size() != 20:
		return "se empieza con %d cartas y %d en el mazo" % [r.cartas.size(), r.mazo.size()]
	return "bien" if r.gambits.is_empty() and r.equipados.is_empty() else "se empieza con gambits"


func prueba_las_cartas_de_premio_no_pasan_el_mazo() -> String:
	var r := EstadoRun.nueva("estandar", 51)
	for rareza: String in Rareza.ORDEN:
		var nueva: String = ""
		for id: String in Catalogo.todos("cartas"):
			var cd: CartaDef = Catalogo.carta(id)
			if cd.id in Cartas.IMPLEMENTADAS and cd.rareza == rareza and not id in r.mazo:
				nueva = id
				break
		if nueva == "":
			return "no hay %s libres para la prueba" % rareza
		for k: int in 3:
			r.anadir("carta", nueva)
		var n: int = 0
		for id: String in r.mazo:
			if Catalogo.carta(id).rareza == rareza:
				n += 1
		if n > int(EstadoRun.MAZO_INICIAL[rareza]):
			return "el mazo admite %d %s" % [n, rareza]
	if r.mazo.size() > 20:
		return "el mazo admite %d cartas" % r.mazo.size()
	return "bien"


func prueba_se_cambian_cartas_en_el_mazo_con_su_cupo() -> String:
	var r := EstadoRun.nueva("estandar", 53)
	if not r.mazo_completo() or r.mazo.size() != 20:
		return "el mazo inicial no esta completo"
	var comun_fuera: String = ""
	for id: String in r.mazo:
		if Catalogo.carta(id).rareza == Rareza.COMUN:
			comun_fuera = id
			break
	var nueva: String = ""
	for id: String in Catalogo.todos("cartas"):
		var cd: CartaDef = Catalogo.carta(id)
		if cd.id in Cartas.IMPLEMENTADAS and cd.rareza == Rareza.COMUN and not id in r.cartas:
			nueva = id
			break
	if nueva == "":
		return "no hay una comun libre para la prueba"
	r.anadir("carta", nueva)
	if not nueva in r.cartas or nueva in r.mazo:
		return "la carta nueva debe entrar en la coleccion y no en el mazo lleno"
	if r.marcar_carta(nueva):
		return "entra una novena comun en el mazo"
	if not r.marcar_carta(comun_fuera) or comun_fuera in r.mazo:
		return "no se saca una comun del mazo"
	if r.mazo_completo() or r.cartas_en_mazo(Rareza.COMUN) != 7:
		return "sacar una carta debe dejar el mazo incompleto"
	if not r.marcar_carta(nueva) or not nueva in r.mazo:
		return "no entra la comun nueva en el hueco"
	for rareza: String in Rareza.ORDEN:
		if r.cartas_en_mazo(rareza) != int(EstadoRun.MAZO_INICIAL[rareza]):
			return "el cupo de %s no se respeta" % rareza
	return "bien" if r.mazo.size() == 20 else "el mazo no tiene 20 cartas"


func prueba_un_mazo_de_mas_se_queda_con_20_cartas() -> String:
	var r := EstadoRun.nueva("estandar", 55)
	# Un guardado sin la lista de cartas y con un mazo de mas: las 20 y
	# los premios. Todas son tuyas, pero el mazo solo puede llevar 20.
	var extra: Array[String] = []
	for id: String in Catalogo.todos("cartas"):
		var cd: CartaDef = Catalogo.carta(id)
		if cd.id in Cartas.IMPLEMENTADAS and cd.rareza == Rareza.COMUN and not id in r.mazo:
			extra.append(id)
			if extra.size() == 3:
				break
	r.mazo.append_array(extra)
	var d: Dictionary = r.a_dict()
	d.erase("cartas")
	var otra: EstadoRun = EstadoRun.desde_dict(d)
	if otra.mazo.size() != 20 or not otra.mazo_completo():
		return "el mazo de mas no se recorta a 20: %d" % otra.mazo.size()
	for id: String in extra:
		if not id in otra.cartas:
			return "la carta %s se pierde al recortar" % id
	return "bien"


func prueba_ganar_deja_un_premio_sin_repetidos() -> String:
	var r := EstadoRun.nueva("estandar", 33)
	r.elegir(0)
	r.ganar()
	if r.premio.is_empty():
		return "ganar a un rival no deja premio"
	if r.elegir(0):
		return "se puede elegir rival con el premio sin cobrar"
	for it: Dictionary in r.premio["items"]:
		var ya: Array = {"pieza": r.piezas, "carta": r.cartas, "gambit": r.gambits}[it["tipo"]]
		if it["id"] in ya:
			return "el premio ofrece %s, que ya tienes" % it["id"]
	r.cobrar(range(int(r.premio["elegir"])))
	return "bien" if r.premio.is_empty() and r.elegir(0) else "cobrar no libera la Encrucijada"


func prueba_draft_pide_los_justos() -> String:
	var r := EstadoRun.nueva("estandar", 35)
	r.premio = r.generar_premio({"modo": "draft", "tipo": "carta", "rareza": "rara", "elegir": 2, "opciones": 4})
	if (r.premio["items"] as Array).size() != 4:
		return "el draft no trae 4 opciones"
	if r.cobrar([0]) or r.cobrar([1, 1]):
		return "se cobra con menos elegidos o repetidos"
	var antes: int = r.cartas.size()
	var a: String = r.premio["items"][1]["id"]
	if not r.cobrar([1, 3]) or r.cartas.size() != antes + 2 or not a in r.cartas:
		return "las dos elegidas no entran en la coleccion de la run"
	if r.mazo.size() != 20 or not r.mazo_completo():
		return "cobrar un premio con el mazo lleno lo cambia"
	return "bien"


func prueba_directo_y_cofre_se_llevan_enteros() -> String:
	var r := EstadoRun.nueva("estandar", 37)
	r.premio = r.generar_premio({"modo": "directo", "tipo": "carta", "rareza": "comun", "cuantas": 3})
	var antes: int = r.cartas.size()
	r.cobrar()
	if r.cartas.size() != antes + 3:
		return "el directo de 3 comunes da %d" % (r.cartas.size() - antes)
	var rec: Dictionary = {"modo": "cofre", "rareza": "epica", "huecos": [
		{"tipo": "carta", "rareza": "rara"}, {"tipo": "pieza", "rareza": "epica"}, {"tipo": "gambit", "rareza": "legendaria"}]}
	r.premio = r.generar_premio(rec)
	var items: Array = r.premio["items"]
	if items.size() != 3 or items[1]["tipo"] != "pieza" or items[2]["tipo"] != "gambit":
		return "el cofre no trae lo de sus huecos"
	r.cobrar()
	return "bien" if items[1]["id"] in r.piezas and items[2]["id"] in r.gambits else "el cofre no entra en el equipo"


func prueba_lo_agotado_cambia_de_tipo() -> String:
	var r := EstadoRun.nueva("estandar", 39)
	r.gambits.assign(Gambits.IMPLEMENTADOS)
	var p: Dictionary = r.generar_premio({"modo": "draft", "tipo": "gambit", "rareza": "", "elegir": 1, "opciones": 2})
	return "bien" if not p.is_empty() and p["items"][0]["tipo"] != "gambit" else "con todos los gambits sigue ofreciendo gambits"


func prueba_gambits_se_equipan_hasta_los_huecos() -> String:
	var r := EstadoRun.nueva("estandar", 41)
	for g: String in ["gelu", "sacro", "toxicum"]:
		r.anadir("gambit", g)
	if r.equipados != ["gelu", "sacro"]:
		return "equipados %s" % str(r.equipados)
	if r.equipar("toxicum"):
		return "se equipa un tercero sin hueco"
	r.equipar("gelu")
	r.equipar("toxicum")
	if r.equipados != ["sacro", "toxicum"]:
		return "cambiar de gambit no funciona: %s" % str(r.equipados)
	var s := EstadoRun.nueva("monarca", 41)
	for g: String in ["gelu", "sacro", "toxicum"]:
		s.anadir("gambit", g)
	return "bien" if s.equipados.size() == 3 else "el Soberano no lleva 3"


func prueba_una_favorita_por_rareza_y_de_tu_equipo() -> String:
	var r := EstadoRun.new()
	r.piezas.assign(["peon", "asesino", "caballo", "rosa_de_los_vientos", "reina"])
	for id: String in r.piezas:
		if not r.marcar_favorita(id) or not id in r.favoritas:
			return "no se marca %s" % id
	if r.favoritas.size() != EstadoRun.MAX_FAVORITAS:
		return "quedan %d favoritas" % r.favoritas.size()
	if not "asesino" in r.favoritas or "peon" in r.favoritas:
		return "la segunda común no le quita el sitio a la primera"
	var fuera: String = ""
	for id: String in Catalogo.todos("piezas"):
		if not id in r.piezas:
			fuera = id
			break
	r.marcar_favorita(r.favoritas[0])
	if r.marcar_favorita(fuera):
		return "se marca una pieza que no es de tu equipo"
	var d: Dictionary = r.a_dict()
	var otra: EstadoRun = EstadoRun.desde_dict(d)
	if otra.favoritas != r.favoritas or r.favoritas.size() != 3:
		return "las favoritas no se guardan"
	d["favoritas"] = ["peon", "asesino"]
	return "bien" if EstadoRun.desde_dict(d).favoritas.size() == 1 else "se cargan dos favoritas comunes"


func prueba_tienda_solo_ofrece_tu_equipo() -> String:
	var t := Tienda.new(9)
	t.permitidas.assign(["peon", "caballo", "torre", "reina"])
	for k: int in 40:
		t.tirar(k % 30 + 1)
		for id: String in t.huecos:
			if id != "" and not id in t.permitidas:
				return "la tienda ofrece %s" % id
	return "bien"


func prueba_sobres_sacan_de_tu_mazo() -> String:
	var mazo: Array[String] = ["cura", "saqueo", "fortuna", "duelo", "tregua", "super_turno"]
	var dado := _rng(3)
	for id: String in Catalogo.todos("sobres"):
		for k: int in 10:
			for c: String in Tienda.abrir(id, dado, mazo):
				if not c in mazo:
					return "el sobre %s saca %s" % [id, c]
	return "bien"


func prueba_combate_lleva_tu_equipo() -> String:
	EstadoRun.actual = EstadoRun.nueva("estandar", 43)
	var r: EstadoRun = EstadoRun.actual
	r.anadir("gambit", "sacro")
	r.marcar_favorita(r.piezas[1])
	r.elegir(0)
	var esc: Node = COMBATE.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var c: Combate = esc.get("combate")
	var motivo: String = "bien"
	if Array(c.tienda.permitidas) != Array(r.piezas):
		motivo = "tu tienda no se limita a tu equipo"
	elif Array(c.tienda.mazo) != Array(r.mazo):
		motivo = "tus sobres no sacan de tu mazo"
	elif Array(c.tienda.favoritas) != Array(r.favoritas):
		motivo = "tu tienda no sabe tus favoritas"
	elif not c.tablero.tiene_gambit(Bando.BLANCAS, "sacro"):
		motivo = "no llevas tu gambit equipado"
	esc.free()
	_limpiar()
	return motivo


func prueba_pantalla_de_premio() -> String:
	_limpiar()
	EstadoRun.actual = EstadoRun.nueva("estandar", 45)
	var r: EstadoRun = EstadoRun.actual
	r.premio = r.generar_premio({"modo": "draft", "tipo": "carta", "rareza": "comun", "elegir": 2, "opciones": 4})
	var esc: Encrucijada = ENCRUCIJADA.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var motivo: String = "bien"
	var fila: Node = esc.find_child("Premio", true, false)
	var coger: Button = esc.find_child("Coger", true, false)
	if fila == null or fila.get_child_count() != 4 or coger == null:
		motivo = "no sale el premio con sus 4 opciones"
	elif not coger.disabled:
		motivo = "COGER se puede pulsar sin elegir"
	else:
		(fila.get_child(0) as Button).button_pressed = true
		(fila.get_child(2) as Button).button_pressed = true
		if coger.disabled:
			motivo = "COGER sigue apagado con 2 elegidas"
		else:
			esc.coger((esc.vista as VistaPremio).elegidos)
			if not r.premio.is_empty() or esc.find_child("Rivales", true, false) == null:
				motivo = "tras coger no vuelve a los rivales"
	esc.free()
	_limpiar()
	return motivo


# ------------------------------------------------------------ medallas (7c)

func prueba_premios_traen_medallas() -> String:
	for am: int in [1, 2, 3]:
		for s: int in 40:
			var rec: Dictionary = Rivales.rodar_recompensa({}, am, _rng(s))
			var tope: int = am + (int(Rivales.COFRE_MEDALLAS[rec["rareza"]]) if rec["modo"] == "cofre" else 0)
			if int(rec["medallas"]) < 0 or int(rec["medallas"]) > tope:
				return "amenaza %d da %d medallas" % [am, int(rec["medallas"])]
	return "bien"


func prueba_ganar_suma_medallas_y_el_jefe_siete() -> String:
	_limpiar()
	var r := EstadoRun.nueva("estandar", 51)
	var esperadas: int = 0
	for k: int in 3:
		r.elegir(0)
		esperadas += int(r.rival["recompensa"]["medallas"])
		r.ganar()
		r.cobrar(range(int(r.premio.get("elegir", 0))))
	var motivo: String = "bien"
	if Progreso.medallas != esperadas:
		motivo = "tras 3 combates hay %d medallas y tocaban %d" % [Progreso.medallas, esperadas]
	else:
		r.elegir(0)
		var out: Dictionary = r.ganar()
		if int(out["medallas"]) != Rivales.JEFE_MEDALLAS or Progreso.medallas != esperadas + Rivales.JEFE_MEDALLAS:
			motivo = "el jefe no da sus %d medallas" % Rivales.JEFE_MEDALLAS
		elif not r.premio.is_empty():
			motivo = "el jefe deja un draft"
	_limpiar()
	return motivo


func prueba_ofertas_de_lo_que_no_tienes() -> String:
	_limpiar()
	Progreso.comprados["carta"] = ["cura"]
	Progreso.sortear_ofertas()
	var ofs: Array = Progreso.ver_ofertas()
	var motivo: String = "bien"
	var vistas: Array = []
	if ofs.size() != Progreso.OFERTAS:
		motivo = "hay %d ofertas" % ofs.size()
	for o: Dictionary in ofs:
		var k: String = "%s:%s" % [o["tipo"], o["id"]]
		if k in vistas or Progreso.tiene(String(o["tipo"]), String(o["id"])):
			motivo = "oferta repetida o que ya tienes: %s" % k
		vistas.append(k)
		if int(o["precio"]) != Progreso.precio(String(o["tipo"]), String(o["id"])):
			motivo = "precio mal puesto"
	_limpiar()
	return motivo


func prueba_precios() -> String:
	if Progreso.precio("rey", "baluarte") != 16 or Progreso.precio("rey", "avaro") != 10:
		return "el rey no cuesta 10 + 2 por nivel"
	if Progreso.precio("pieza", "reina") != 6 or Progreso.precio("pieza", "peon") != 2:
		return "precio de pieza mal"
	if Progreso.precio("gambit", "candidum") != 2 or Progreso.precio("gambit", "exitum") != 4:
		return "precio de gambit mal"
	return "bien"


func prueba_comprar_es_para_siempre() -> String:
	_limpiar()
	EstadoRun.actual = EstadoRun.nueva("estandar", 53)
	var r: EstadoRun = EstadoRun.actual
	Progreso.ofertas = [
		{"tipo": "gambit", "id": "exitum", "precio": 4, "comprado": false},
		{"tipo": "rey", "id": "horda", "precio": 10, "comprado": false},
	]
	var motivo: String = "bien"
	if Progreso.comprar(0, r):
		motivo = "se compra sin medallas"
	else:
		Progreso.ganar_medallas(15)
		if not Progreso.comprar(0, r) or Progreso.medallas != 11:
			motivo = "comprar no cobra"
		elif Progreso.comprar(0, r):
			motivo = "se compra dos veces"
		elif not "exitum" in r.gambits:
			motivo = "lo comprado no entra en la run en curso"
		elif not Progreso.comprar(1, r) or not "horda" in Progreso.reyes_desbloqueados:
			motivo = "comprar un rey no lo desbloquea"
		else:
			var otra := EstadoRun.nueva("estandar", 54)
			if not "exitum" in otra.gambits:
				motivo = "lo comprado no va en la run siguiente"
	_limpiar()
	return motivo


func prueba_cambiar_ofertas_cuesta() -> String:
	_limpiar()
	Progreso.ver_ofertas()
	var motivo: String = "bien"
	if Progreso.cambiar_ofertas():
		motivo = "se cambia sin medallas"
	else:
		Progreso.ganar_medallas(1)
		if not Progreso.cambiar_ofertas() or Progreso.medallas != 0:
			motivo = "cambiar no cobra su medalla"
	_limpiar()
	return motivo


func prueba_pantalla_tienda_de_medallas() -> String:
	_limpiar()
	Progreso.ganar_medallas(30)
	var esc: Encrucijada = ENCRUCIJADA.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var motivo: String = "bien"
	var boton: Button = esc.find_child("Tienda", true, false)
	if boton == null:
		motivo = "sin run no sale el boton de la tienda"
	else:
		boton.pressed.emit()
		var fila: Node = esc.find_child("Ofertas", true, false)
		if fila == null or fila.get_child_count() != Progreso.OFERTAS:
			motivo = "no salen las 5 ofertas"
		else:
			var precio: int = int(Progreso.ofertas[0]["precio"])
			(fila.get_child(0).find_child("Comprar", true, false) as Button).pressed.emit()
			if not Progreso.ofertas[0]["comprado"] or Progreso.medallas != 30 - precio:
				motivo = "el boton COMPRAR no compra"
			else:
				esc.cerrar_tienda()
				if esc.find_child("Empezar", true, false) == null:
					motivo = "VOLVER no vuelve"
	esc.free()
	_limpiar()
	return motivo


# ------------------------------------------------------------ guardado (7d)

func prueba_guardar_y_cargar_el_progreso() -> String:
	_limpiar()
	Progreso.ganar_medallas(9)
	Progreso.desbloquear_rey("horda")
	Progreso.comprados["carta"] = ["cura"]
	Progreso.sortear_ofertas()
	var ofs: Array = Progreso.ofertas.duplicate(true)
	Progreso.guardar()
	Progreso.reiniciar()
	var motivo: String = "bien"
	if not Progreso.cargar():
		motivo = "no se carga"
	elif Progreso.medallas != 9 or not "horda" in Progreso.reyes_desbloqueados:
		motivo = "se pierden medallas o reyes"
	elif not "cura" in Progreso.comprados["carta"] or Progreso.ofertas != ofs:
		motivo = "se pierde lo comprado o las ofertas"
	_limpiar()
	return motivo


func prueba_la_run_se_guarda_entera() -> String:
	_limpiar()
	var r := EstadoRun.nueva("monarca", 61)
	_ganar(r)
	r.elegir(0)
	r.ganar()
	r.anadir("gambit", "sacro")
	EstadoRun.actual = r
	var antes: Dictionary = r.a_dict()
	Progreso.guardar()
	Progreso.reiniciar()
	Progreso.cargar()
	var c: EstadoRun = EstadoRun.actual
	var motivo: String = "bien"
	if c == null:
		motivo = "la run no vuelve"
	elif c.a_dict() != antes:
		motivo = "la run vuelve distinta"
	elif not (c.piezas is Array[String]):
		motivo = "las listas vuelven sin tipo"
	else:
		# y el dado sigue igual: los rivales de despues salen iguales
		r.cobrar(range(int(r.premio.get("elegir", 0))))
		c.cobrar(range(int(c.premio.get("elegir", 0))))
		if r.opciones() != c.opciones():
			motivo = "tras cargar salen otros rivales"
	_limpiar()
	return motivo


func prueba_fichero_roto_no_rompe_nada() -> String:
	_limpiar()
	var f := FileAccess.open(Progreso.ruta, FileAccess.WRITE)
	f.store_var("esto no es un guardado")
	f.close()
	Progreso.ganar_medallas(3)
	var motivo: String = "bien"
	if Progreso.cargar() or Progreso.medallas != 3:
		motivo = "un fichero roto se da por bueno"
	_limpiar()
	Progreso.borrar()
	return motivo


func prueba_combate_a_medias_se_repite() -> String:
	_limpiar()
	EstadoRun.actual = EstadoRun.nueva("estandar", 63)
	EstadoRun.actual.elegir(2)
	Progreso.guardar()
	Progreso.reiniciar()
	Progreso.cargar()
	var esc: Encrucijada = ENCRUCIJADA.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var motivo: String = "bien"
	if esc.find_child("VolverCombate", true, false) == null:
		motivo = "no ofrece volver al combate a medias"
	elif esc.find_child("Luchar", true, false) != null:
		motivo = "deja elegir otro rival"
	esc.free()
	_limpiar()
	return motivo
