extends RefCounted

# Los jefes: su sala (EscenariosJefes, AmbienteJefe), el aviso de que el rey
# ha hecho lo suyo (Combate.rey_actua), los medidores de la pasiva y sus
# pantallas (VistaJefe, FichaJefe).

const B := Bando.BLANCAS
const N := Bando.NEGRAS
const COMBATE := preload("res://src/combate/combate.tscn")
const ENCRUCIJADA := preload("res://src/run/encrucijada.tscn")
const SIN_OBJETO: Array[String] = ["verdugo", "caballeria"]


func _limpiar() -> void:
	EstadoRun.actual = null
	Progreso.borrar()


func _poner(escena: PackedScene) -> Node:
	var esc: Node = escena.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	return esc


func _run(jefe: String, rey: String = "estandar") -> EstadoRun:
	var r := EstadoRun.nueva(rey, 13)
	r.jefe = jefe
	r.combates = r.combates_por_jefe()
	r.ofertas = []
	EstadoRun.actual = r
	return r


func _jefes() -> Array[String]:
	var ids: Array[String] = []
	for id: String in Catalogo.todos("reyes"):
		if Catalogo.rey(id).nivel > 0:
			ids.append(id)
	return ids


func _combate(rey_b: String) -> Combate:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(7, 0), "rey", N)
	var c := Combate.new(t)
	c.azar.seed = 7
	c.poner_rey(B, rey_b)
	c.poner_rey(N, "estandar")
	return c


# Apunta cada aviso del rey: [bando, casilla].
func _escuchar(c: Combate) -> Array:
	var avisos: Array = []
	c.rey_actua.connect(func(b: String, casilla: Vector2i) -> void: avisos.append([b, casilla]))
	return avisos


# ------------------------------------------------------------ las reglas avisan

func prueba_cada_jefe_tiene_su_sala() -> String:
	for id: String in _jefes():
		if not EscenariosJefes.tiene(id):
			return "%s no tiene sala" % id
		if EscenariosJefes.sala(id) == null or EscenariosJefes.cantonera(id) == null:
			return "faltan dibujos de la sala de %s" % id
		if not id in SIN_OBJETO and EscenariosJefes.objeto(id) == null:
			return "falta el objeto de %s" % id
	return "bien"


func prueba_avisan_el_interes_y_la_evolucion() -> String:
	for id: String in ["avaro", "alquimista"]:
		var c := _combate(id)
		c.economia.oro[B] = 50
		c.tablero.colocar(Vector2i(3, 6), "peon", B)
		var avisos: Array = _escuchar(c)
		c.empezar()
		for i: int in 12:
			c.terminar_turno()
		if avisos.is_empty() or avisos[0][0] != B:
			return "%s no avisa" % id
	return "bien"


func prueba_avisa_la_proteccion_con_su_casilla() -> String:
	var c := _combate("fortaleza")
	var donde := Vector2i(3, 4)
	c.tablero.colocar(donde, "peon", B)
	var avisos: Array = _escuchar(c)
	for i: int in 4:
		c.terminar_turno()
	if avisos.is_empty():
		return "no avisa de la proteccion"
	return "bien" if avisos[0][1] == donde else "avisa de %s" % avisos[0][1]


func prueba_avisa_la_sed_de_sangre() -> String:
	var c := _combate("verdugo")
	var avisos: Array = _escuchar(c)
	c.tablero.colocar(Vector2i(0, 0), "torre", B)
	for x: int in [1, 2, 3]:
		c.tablero.colocar(Vector2i(x, 0), "peon", N)
	c.empezar()
	for x: int in 3:
		if not avisos.is_empty():
			return "avisa con %d capturas" % x
		while c.turno.bando != B:
			c.terminar_turno()
		c.jugar(Vector2i(x, 0), Vector2i(x + 1, 0))
	return "bien" if avisos.size() == 1 else "con 3 capturas avisa %d veces" % avisos.size()


# ------------------------------------------------------------ el combate

func prueba_la_sala_viste_el_combate() -> String:
	for id: String in _jefes():
		_run(id).elegir(0)
		var esc: CombateEscena = _poner(COMBATE)
		var motivo: String = _mirar_sala(esc, id)
		esc.free()
		if motivo != "bien":
			_limpiar()
			return "%s: %s" % [id, motivo]
	_limpiar()
	return "bien"


func _mirar_sala(esc: CombateEscena, id: String) -> String:
	if esc.ambiente == null:
		return "no hay ambiente"
	if esc.tablero.tex_clara == TableroVista.TEX_CLARA:
		return "las casillas no cogen su color"
	if (esc.ambiente.atrezo == null) != (id in SIN_OBJETO):
		return "el objeto de la mesa no es el que toca"
	if esc.hud.find_child("Medidor_negras", true, false) != null and not id in SIN_OBJETO:
		return "el medidor tapa el objeto"
	if MedidorPasiva.REYES.has(id) and not id in SIN_OBJETO and esc.hud.find_child("Cuenta_negras", true, false) == null:
		return "no se ve la cuenta de su pasiva"
	if esc.ambiente.atrezo != null:
		esc.combate.rey_actua.emit(N, esc.combate.tablero.rey_de(N))
		if not esc.ambiente.atrezo.animando():
			return "el objeto no se mueve cuando actua el rey"
	return "bien"


func prueba_sin_jefe_la_mesa_de_siempre() -> String:
	EstadoRun.actual = EstadoRun.nueva("estandar", 17)
	EstadoRun.actual.elegir(0)
	var esc: CombateEscena = _poner(COMBATE)
	var bien: bool = esc.ambiente == null and esc.tablero.tex_clara == TableroVista.TEX_CLARA
	esc.free()
	_limpiar()
	return "bien" if bien else "un rival normal sale con sala de jefe"


func prueba_medidor_solo_si_la_pasiva_cuenta() -> String:
	if MedidorPasiva.crear("estandar", B) != null:
		return "el estandar lleva medidor"
	for id: String in MedidorPasiva.REYES:
		var c := _combate(id)
		if Reyes.medidor(c, B).is_empty():
			return "la pasiva de %s no cuenta nada" % id
		var m := MedidorPasiva.crear(id, B)
		m.montar(c)
		var forma: bool = (m is MedidorHerradura) == (id == "caballeria")
		m.free()
		if not forma:
			return "%s no lleva su medidor" % id
	return "bien"


# ------------------------------------------------------------ las pantallas

func prueba_el_jefe_se_presenta() -> String:
	var r := _run("horda")
	var esc: Encrucijada = _poner(ENCRUCIJADA)
	var motivo: String = "bien"
	if not esc.find_child("Vista", true, false) is VistaJefe:
		motivo = "no sale su presentacion"
	elif esc.find_child("Luchar", true, false) == null or esc.find_child("Abandonar", true, false) == null:
		motivo = "faltan los botones"
	elif esc.find_child("FilaPiezas", true, false).get_child_count() != (r.opciones()[0]["favoritas"] as Array).size():
		motivo = "no salen sus piezas favoritas"
	elif (esc.find_child("Titulo", true, false) as Label).text != "Rey de la Horda":
		motivo = "no pone quien es"
	esc.free()
	_limpiar()
	return motivo


func prueba_el_cartel_del_camino_abre_su_ficha() -> String:
	var r := EstadoRun.nueva("estandar", 13)
	EstadoRun.actual = r
	var esc: Encrucijada = _poner(ENCRUCIJADA)
	var motivo: String = "bien"
	if not esc.find_child("Vista", true, false) is VistaCamino:
		esc.continuar()
	var cartel: Control = esc.find_child("Jefe", true, false)
	if cartel == null:
		motivo = "no esta el cartel del jefe"
	else:
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		clic.pressed = true
		cartel.gui_input.emit(clic)
		var ficha: FichaJefe = esc.find_child("FichaJefe", true, false)
		if ficha == null:
			motivo = "pulsarlo no abre su ficha"
		elif (ficha.find_child("Titulo", true, false) as Label).text != Catalogo.rey(r.jefe).nombre:
			motivo = "la ficha no es la de ese jefe"
	esc.free()
	_limpiar()
	return motivo


# El Alquimista evoluciona una pieza cada 5 turnos y, si ese turno no tiene
# ninguna que pueda, la guarda para cuando la tenga.
func prueba_el_alquimista_evoluciona_y_guarda() -> String:
	for con_pieza: bool in [true, false]:
		var t := TableroEstado.new()
		t.colocar(Vector2i(4, 7), "rey", B)
		t.colocar(Vector2i(4, 0), "rey", N)
		if con_pieza:
			t.colocar(Vector2i(0, 0), "peon", N)
		var c := Combate.new(t)
		c.poner_rey(N, "alquimista")
		c.empezar()
		for i: int in 10:
			c.terminar_turno()
		if con_pieza:
			if t.pieza_en(Vector2i(0, 0)).tipo == "peon":
				return "a los 5 turnos no evoluciona"
			continue
		var cuenta: Array = Reyes.medidor(c, N)
		if cuenta[0] != cuenta[1]:
			return "sin a quien evolucionar, su cuenta no se queda llena: %s" % [cuenta]
		t.colocar(Vector2i(0, 0), "peon", N)
		c.terminar_turno()
		c.terminar_turno()
		if t.pieza_en(Vector2i(0, 0)).tipo == "peon":
			return "la evolucion guardada se pierde"
	return "bien"


func prueba_has_vencido_al_o_a_la() -> String:
	for caso: Array in [["El Verdugo", "HAS VENCIDO AL VERDUGO"], ["La Horda", "HAS VENCIDO A LA HORDA"], ["Rey Avaro", "HAS VENCIDO AL REY AVARO"]]:
		if Rivales.has_vencido_a(caso[0]) != caso[1]:
			return Rivales.has_vencido_a(caso[0])
	return "bien"
