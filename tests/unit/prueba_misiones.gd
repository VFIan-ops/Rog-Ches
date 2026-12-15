extends RefCounted

# Las misiones del combate: que cuentan, que pagan y como se cambian.

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _combate(ids: Array[String]) -> Combate:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(7, 0), "rey", N)
	var c := Combate.new(t)
	c.tienda = Tienda.new(1)
	c.eventos_tienda = false
	c.misiones = Misiones.new(c, 1)
	c.empezar()
	for i: int in ids.size():
		c.misiones.activas[i] = ids[i]
		c.misiones.progreso[i] = 0
	return c


func prueba_salen_tres_distintas() -> String:
	for semilla: int in 30:
		var m := Misiones.new(Combate.new(Montajes.inicio()), semilla)
		if m.activas.size() != 3 or "" in m.activas or m.activas[0] == m.activas[1] or m.activas[1] == m.activas[2] or m.activas[0] == m.activas[2]:
			return "semilla %d: %s" % [semilla, m.activas]
	return "bien"


func prueba_cerrar_panel_no_retiene_misiones_pendientes() -> String:
	var c: Combate = _combate(["primera_captura", "cazador", "presa_mayor"])
	var panel := PanelMisiones.new()
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	arbol.root.add_child(panel)
	panel.montar(c.misiones)
	var misiones: WeakRef = weakref(c.misiones)
	c.misiones.cumplida.emit(0, 5)
	panel.free()
	c = null
	return "bien" if misiones.get_ref() == null else "la renovacion pendiente retiene las misiones"


func prueba_capturar_cuenta_y_paga_una_vez() -> String:
	var c := _combate(["primera_captura", "cazador", "presa_mayor"])
	c.tablero.colocar(Vector2i(3, 4), "torre", B)
	c.tablero.colocar(Vector2i(3, 2), "reina", N)
	var oro: int = c.economia.oro[B]
	if not c.jugar(Vector2i(3, 4), Vector2i(3, 2)):
		return "no come"
	var m: Misiones = c.misiones
	if not m.hecha(0) or m.progreso[1] != 1 or m.cumplidas < 1:
		return "progreso %s" % [m.progreso]
	var premio: int = 5 + (15 if m.hecha(2) else 0)
	if not m.hecha(2) or c.economia.oro[B] - oro < premio:
		return "paga %d" % [c.economia.oro[B] - oro]
	m.renovar()
	if "primera_captura" in m.activas or m.activas[1] != "cazador" or m.progreso[1] != 1:
		return "al renovar queda %s" % [m.activas]
	return "bien"


func prueba_las_rachas_se_rompen() -> String:
	var c := _combate(["sin_bajas", "austero", "aguante"])
	c.tablero.colocar(Vector2i(0, 0), "peon", B)
	c.tablero.colocar(Vector2i(6, 6), "peon", B)
	var m: Misiones = c.misiones
	c.terminar_turno()
	c.terminar_turno()
	if m.progreso != ([1, 1, 1] as Array[int]):
		return "tras una ronda: %s" % [m.progreso]
	c.economia.oro[B] = 100
	c.tienda.reroll(c.economia, B, 1)
	c.tablero.capturar(Vector2i(0, 0))
	c.terminar_turno()
	c.terminar_turno()
	return "bien" if m.progreso == ([0, 0, 2] as Array[int]) else "rotas: %s" % [m.progreso]


func prueba_el_doblete_es_del_mismo_turno() -> String:
	var c := _combate(["doblete", "cazador", "centro"])
	c.suceso.emit(B, "captura_del_turno", 1)
	if c.misiones.progreso[0] != 1:
		return "no cuenta"
	c.terminar_turno()
	c.terminar_turno()
	return "bien" if c.misiones.progreso[0] == 0 else "no se reinicia"


func prueba_el_rival_no_las_cumple() -> String:
	var c := _combate(["helada", "tejedora", "rebote"])
	c.suceso.emit(N, "congela", 3)
	if c.misiones.progreso[0] != 0:
		return "cuenta lo del rival"
	c.suceso.emit(B, "congela", 2)
	return "bien" if c.misiones.progreso[0] == 2 else "no cuenta lo tuyo"


func prueba_cambiarla_cuesta_cinco() -> String:
	var c := _combate(["cazador", "cartas", "aguante"])
	c.economia.oro[B] = 4
	if c.misiones.cambiar(0) or c.misiones.activas[0] != "cazador":
		return "se cambia sin oro"
	c.economia.oro[B] = 6
	if not c.misiones.cambiar(0) or c.economia.oro[B] != 1:
		return "no cobra"
	return "bien" if not c.misiones.activas[0] in ["cazador", "cartas", "aguante"] else "repite"


func prueba_no_se_encarga_lo_imposible() -> String:
	for semilla: int in 60:
		var c := Combate.new(Montajes.inicio())
		c.tienda.permitidas.assign(["peon", "torre", "arana"])
		c.tienda.mazo.assign(["cara_o_cruz"])
		var m := Misiones.new(c, semilla)
		for id: String in ["helada", "rebote", "legendaria"]:
			if id in m.activas:
				return "sale %s" % id
	return "bien"


func prueba_comprar_y_evolucionar() -> String:
	var c := _combate(["comprador", "evolucion", "corona"])
	c.economia.oro[B] = 500
	for i: int in 2:
		c.tienda.comprar(i, c.economia, B)
	if c.misiones.progreso[0] != 2:
		return "compras: %d" % c.misiones.progreso[0]
	c.tablero.colocar(Vector2i(4, 4), "caballo", B)
	Cartas.evolucionar(c, Vector2i(4, 4))
	return "bien" if c.misiones.hecha(1) else "no cuenta la evolucion"
