extends RefCounted

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _montar() -> TableroVista:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(4, 0), "rey", N)
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(0, 2), "caballo", N)
	t.colocar(Vector2i(1, 2), "alfil", N)
	var vista := TableroVista.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(vista)
	vista.montar(Combate.new(t))
	vista.combate.empezar()
	Sonido.pedidos.clear()
	return vista


func _hay_efecto(vista: TableroVista, tipo: String, sitio: Vector2i) -> bool:
	for fx: Node in vista.capa_fx.get_children():
		if fx is FxGambit and fx._tipo == tipo and fx.position == vista.origen(sitio) + Vector2.ONE * 30:
			return true
	return false


func prueba_sanguis_y_vulnus_marcan_solo_la_herida() -> String:
	var vista := _montar()
	var c := vista.combate
	var t := c.tablero
	c.poner_gambits(B, ["sanguis", "vulnus"])
	t.colocar(Vector2i(1, 3), "peon", N).inmune = true
	c.jugar(Vector2i(0, 6), Vector2i(0, 2))
	Cartas.curar(t, t.pieza_en(Vector2i(1, 2)))
	Cartas.curar(t, t.pieza_en(Vector2i(1, 3)))
	var bien := true
	for id: String in ["sanguis", "vulnus"]:
		bien = bien and _hay_efecto(vista, id, Vector2i(1, 2)) and not _hay_efecto(vista, id, Vector2i(1, 3))
		bien = bien and Sonido.pedidos.count("gambit_" + id) == 1
	vista.free()
	return "bien" if bien else "faltan el sangrado o la cura bloqueada en el alfil"


func prueba_el_disfraz_de_hypnosis_se_anuncia_al_desplegar() -> String:
	var vista := _montar()
	vista.combate.poner_gambits(N, ["hypnosis"])
	vista.combate.tablero.colocar(Vector2i(3, 1), "torre", N)
	vista.combate.tablero.colocar(Vector2i(5, 1), "fuente", N)
	var bien := _hay_efecto(vista, "hypnosis", Vector2i(3, 1)) and not _hay_efecto(vista, "hypnosis", Vector2i(5, 1))
	vista.free()
	return "bien" if bien and "gambit_hypnosis" in Sonido.pedidos else "falta la entrada del disfraz"


func prueba_sonido_de_toxicum_y_vindicta() -> String:
	var vista := _montar()
	var c := vista.combate
	c.poner_gambits(B, ["toxicum", "vindicta"])
	c.contador_gambits[B]["toxicum"] = Gambits.PERIODO["toxicum"] - 1
	c.vindicta[B] = true
	Gambits.al_empezar_turno(c, B)
	vista.free()
	return "bien" if Sonido.pedidos.count("gambit_toxicum") == 1 and "gambit_vindicta" in Sonido.pedidos else "faltan sonidos al empezar el turno"


func prueba_exitum_suena_una_vez_al_explotar_varias_piezas() -> String:
	var vista := _montar()
	var c := vista.combate
	c.poner_gambits(N, ["exitum"])
	c.tablero.colocar(Vector2i(1, 3), "peon", B)
	for semilla: int in 32:
		c.azar.seed = semilla
		if c.azar.randi_range(1, Gambits.EXITUM_PROB) == 1:
			c.azar.seed = semilla
			break
	c.jugar(Vector2i(0, 6), Vector2i(0, 2))
	var bajas := not c.tablero.hay_pieza(Vector2i(0, 2)) and not c.tablero.hay_pieza(Vector2i(1, 3))
	vista.free()
	return "bien" if bajas and Sonido.pedidos.count("gambit_exitum") == 1 and "capturar" not in Sonido.pedidos else "se duplicó el impacto de Exitum"


func prueba_se_ilumina_el_gambit_que_cobra_en_el_primer_turno() -> String:
	var vista := _montar()
	var mesa := GambitsMesa.new(B)
	vista.add_child(mesa)
	vista.gambits.activado.connect(func(_b: String, id: String) -> void: mesa.activar(id))
	vista.gambits._al_saltar("tributo", B, [Vector2i(0, 6)] as Array[Vector2i])
	mesa.poner(["candidum", "nigrum"], 2, [])
	mesa._process(0.13)
	var correcto := mesa._pulso(1) > 0 and mesa._pulso(2) == 0
	mesa._process(1.0)
	correcto = correcto and mesa._pulso(1) == 0
	vista.free()
	return "bien" if correcto else "el pulso debe seguir la casilla de Candidum y apagarse"
