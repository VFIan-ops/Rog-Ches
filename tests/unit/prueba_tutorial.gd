extends RefCounted

# Tutorial y guias (fase 8c).

const TUTORIAL := preload("res://src/menus/tutorial.tscn")
const MENU := preload("res://src/menus/menu_principal.tscn")


func _arbol() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _limpiar() -> void:
	Progreso.reiniciar()
	Guia.activas = false
	_arbol().paused = false


func _combate(leccion: String) -> Combate:
	var c := Combate.new(Tutorial.montaje(leccion))
	c.tienda.permitidas.assign(Tutorial.PIEZAS_TIENDA)
	c.empezar()
	return c


# Cada leccion se puede cumplir, y no esta cumplida antes de hacerla.
func prueba_lecciones_se_pueden_cumplir() -> String:
	var B := Bando.BLANCAS
	# rey
	var c := _combate("rey")
	if Tutorial.cumplida("rey", c):
		return "rey: cumplida sin mover"
	if not c.jugar(Vector2i(3, 7), Vector2i(3, 6)) or not Tutorial.cumplida("rey", c):
		return "rey: mover el rey no la cumple"
	# comprar y desplegar, en una partida nueva
	c = _combate("rey")
	if Tutorial.cumplida("comprar", c) or Tutorial.cumplida("desplegar", c):
		return "comprar: cumplida sin comprar"
	c.economia.ganar(B, Tutorial.ORO_EXTRA)   # como en la leccion
	var hueco: int = c.tienda.huecos.find(c.tienda.huecos.filter(func(h: String) -> bool: return h != "").front())
	if hueco < 0 or not c.tienda.comprar(hueco, c.economia, B) or not Tutorial.cumplida("comprar", c):
		return "comprar: comprar no la cumple"
	if Tutorial.cumplida("desplegar", c):
		return "desplegar: cumplida sin desplegar"
	var tipo: String = String(c.economia.items(B)[0])
	if not tipo in Tutorial.PIEZAS_TIENDA:
		return "la tienda ofrece %s" % tipo
	var sitio: Array[Vector2i] = Economia.casillas_despliegue(c.tablero, B, tipo)
	if sitio.is_empty() or not c.desplegar(0, sitio[0]) or not Tutorial.cumplida("desplegar", c):
		return "desplegar: desplegar no la cumple"
	# infanteria: hace falta el peon Y el rey
	c = _combate("infanteria")
	if not c.jugar(Vector2i(0, 6), Vector2i(0, 5)):
		return "infanteria: el peon no mueve"
	if Tutorial.cumplida("infanteria", c):
		return "infanteria: cumplida solo con el peon"
	if not c.jugar(Vector2i(3, 7), Vector2i(3, 6)) or not Tutorial.cumplida("infanteria", c):
		return "infanteria: peon y rey no la cumplen"
	# capturar
	c = _combate("capturar")
	if Tutorial.cumplida("capturar", c):
		return "capturar: cumplida sin capturar"
	if not c.jugar(Vector2i(0, 7), Vector2i(0, 2)) or not Tutorial.cumplida("capturar", c):
		return "capturar: comerse el caballo no la cumple"
	# mate
	c = _combate("mate")
	if Tutorial.cumplida("mate", c):
		return "mate: cumplida sin mate"
	if not c.jugar(Vector2i(2, 6), Vector2i(2, 0)):
		return "mate: la reina no mueve"
	if not Tutorial.cumplida("mate", c):
		return "mate: reina a la fila de arriba no da mate (acabado %s, ganador '%s')" % [c.acabado, c.ganador]
	return "bien"


# La escena: sin desplegables, el rival pasa, y se llega al final.
func prueba_escena_del_tutorial() -> String:
	_limpiar()
	var t: Tutorial = TUTORIAL.instantiate()
	_arbol().root.add_child(t)
	var motivo: String = "bien"
	var esc: CombateEscena = t.escena
	if t.paso != 0 or t.leccion() != "rey":
		motivo = "no empieza en el paso 1"
	elif esc.get_node_or_null("HUD/Reyes") != null and (esc.get_node("HUD/Reyes") as Control).visible:
		motivo = "salen los desplegables de reyes"
	elif esc.combate.reyes[Bando.BLANCAS] != "estandar":
		motivo = "no juegas con el rey estandar"
	else:
		esc.combate.jugar(Vector2i(3, 7), Vector2i(3, 6))
		if esc.combate.turno.bando == Bando.BLANCAS:
			esc.combate.terminar_turno()
		var negras: Array[Vector2i] = esc.combate.tablero.casillas_de(Bando.NEGRAS)
		esc._pasar_rival(esc.combate)
		if esc.combate.turno.bando != Bando.BLANCAS or esc.combate.tablero.casillas_de(Bando.NEGRAS) != negras:
			motivo = "el rival no pasa sin hacer nada"
		elif not Tutorial.cumplida("rey", esc.combate):
			motivo = "la escena no ve el rey movido"
		else:
			for i: int in Tutorial.LECCIONES.size() - 1:
				t.siguiente()
			if t.leccion() != "mate" or esc.combate.tablero.rey_de(Bando.NEGRAS) != Vector2i(0, 0):
				motivo = "no monta la leccion del mate"
			else:
				t.siguiente()
				if t.etapa != Tutorial.Etapa.PRACTICA or esc.combate.tablero.ancho != 6 or Progreso.tutorial_hecho:
					motivo = "las lecciones no llevan a la practica de 6x6"
				elif esc.combate.tienda.sobres[0] != "starter_pack" or not esc.practica_tutorial:
					motivo = "la practica no ofrece el sobre inicial o el rey no tiene su guion"
				else:
					esc.combate.acabado = true
					esc.combate.ganador = Bando.BLANCAS
					t._resultado_del_combate()
					t._confirmar_gambit("candidum")
					var guardado: Dictionary = Progreso.a_dict()
					Progreso.desde_dict(guardado)
					if Progreso.tutorial_etapa != "jefe" or Progreso.gambit_tutorial != "candidum":
						motivo = "la eleccion no persiste"
					else:
						t._luchar_jefe()
						if not esc.combate.tablero.tiene_gambit(Bando.BLANCAS, "candidum") or esc.rival_pasivo:
							motivo = "el jefe no arranca con el gambit y rival activo"
						else:
							esc.combate.acabado = true
							t._resultado_del_combate()
							if not t.acabado or not Progreso.tutorial_hecho or t.find_child("EmpezarRun", true, false) == null:
								motivo = "al acabar no se marca hecho"
	t.free()
	_limpiar()
	return motivo


func prueba_menu_recomienda_el_tutorial() -> String:
	_limpiar()
	var m: MenuPrincipal = MENU.instantiate()
	_arbol().root.add_child(m)
	var motivo: String = "bien"
	if m.find_child("AvisoTutorial", true, false) == null or m.find_child("Tutorial", true, false) == null:
		motivo = "sin tutorial hecho no lo recomienda"
	Progreso.tutorial_hecho = true
	m.refrescar()
	# lo borrado con queue_free sigue colgando hasta el fotograma: se mira el submenu
	var aviso: bool = false
	var boton: bool = false
	for n: Node in m._submenu.get_children():
		aviso = aviso or n.name == "AvisoTutorial"
		boton = boton or n.name == "Tutorial"
	if motivo == "bien" and (aviso or not boton):
		motivo = "con el tutorial hecho sigue el aviso o falta el boton"
	m.free()
	_limpiar()
	return motivo


func prueba_guia_sale_una_vez_y_se_guarda() -> String:
	_limpiar()
	Guia.activas = true
	var padre := Node.new()
	_arbol().root.add_child(padre)
	var motivo: String = "bien"
	var g: Guia = Guia.mostrar(padre, "encrucijada")
	if g == null or g.find_child("Entendido", true, false) == null or g.find_child("Madera", true, false) == null:
		motivo = "la primera vez no sale"
	elif Guia.mostrar(padre, "encrucijada") != null:
		motivo = "sale dos veces"
	elif Guia.mostrar(padre, "no_existe") != null:
		motivo = "sale una guia que no existe"
	else:
		var d: Dictionary = Progreso.a_dict()
		Progreso.reiniciar()
		Progreso.desde_dict(d)
		if not Guia.vista("encrucijada"):
			motivo = "no se guarda que se ha visto"
		else:
			var p := PanelOpciones.new()
			padre.add_child(p)
			p.volver_a_ver_guias()
			if Guia.vista("encrucijada"):
				motivo = "opciones no las vuelve a enseñar"
	padre.free()
	_limpiar()
	return motivo


func prueba_tutorial_hecho_se_guarda() -> String:
	_limpiar()
	Progreso.tutorial_hecho = true
	var d: Dictionary = Progreso.a_dict()
	Progreso.reiniciar()
	if Progreso.tutorial_hecho:
		return "reiniciar no lo borra"
	Progreso.desde_dict(d)
	var motivo: String = "bien" if Progreso.tutorial_hecho else "no se guarda"
	_limpiar()
	return motivo


func prueba_combate_de_la_run_ensena_su_guia() -> String:
	_limpiar()
	Guia.activas = true
	EstadoRun.actual = EstadoRun.nueva("estandar", 11)
	EstadoRun.actual.elegir(0)
	var esc: CombateEscena = (load("res://src/combate/combate.tscn") as PackedScene).instantiate()
	esc.rival_al_azar = false
	_arbol().root.add_child(esc)
	var motivo: String = "bien" if esc.get_node_or_null("Guia") != null and Guia.vista("combate") else "no sale la guia del combate"
	esc.free()
	_limpiar()
	return motivo


# Las cartas de un sobre se ven por encima del cartel de la leccion.
func prueba_el_cartel_queda_bajo_los_sobres() -> String:
	var tut: Tutorial = TUTORIAL.instantiate()
	_arbol().root.add_child(tut)
	var esc: CombateEscena = tut.escena
	esc._montar_apertura()
	var cartel: Node = esc.hud.get_node("TutorialCapa")
	var bien: bool = cartel.get_index() < esc.apertura.get_index() and cartel.get_index() < esc.carta_grande.get_index() \
		and cartel.get_index() > esc.ficha.get_index()
	tut.free()
	_limpiar()
	return "bien" if bien else "el cartel tapa las cartas"
