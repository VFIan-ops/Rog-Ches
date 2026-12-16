extends RefCounted

# La Coleccion abierta encima de otra pantalla (BotonColeccion).


func _arbol() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _abre_y_cierra(pantalla: Node, run: EstadoRun) -> String:
	var b := pantalla.find_child("AbrirColeccion", true, false) as BotonColeccion
	if b == null:
		return "no hay boton"
	if (b.get_node("Icono") as TextureRect).texture != ArteColeccion.LIBRO:
		return "el acceso no lleva el libro de la colección"
	b.pressed.emit()
	var col := b.find_child("Coleccion", true, false) as Coleccion
	if col == null or not col.encima or not _arbol().paused:
		return "no se abre encima, con el juego en pausa"
	var motivo: String = "bien"
	if col.run != run:
		motivo = "ha abierto la colección de otra run"
	else:
		var rejilla: Node = col.get_node("Rejilla")
		col.elegir_pestana("rey")
		if not rejilla.has_node(run.rey + "/Corona") or not rejilla.has_node("horda/Candado"):
			motivo = "no se distingue el rey actual de los bloqueados"
		col.elegir_pestana("pieza")
		if not rejilla.has_node("abanderado/Candado") or rejilla.has_node("peon/Candado"):
			motivo = "no se distingue el equipo de las piezas que aún puedes conseguir"
		for id: String in ["arconte", "caballo_alfil", "caballo_arquero", "caballo_guerrero", "caballo_torre"]:
			if rejilla.has_node(id):
				motivo = "la run muestra la pieza especial %s" % id
		col.elegir_rareza(Rareza.COMUN)
		var hay_carta_bloqueada: bool = rejilla.get_children().any(func(n: Node) -> bool: return n.has_node("Candado"))
		if not rejilla.has_node("cura/Visto") or rejilla.has_node("moneda_antigua/Candado") or not hay_carta_bloqueada:
			motivo = "no se distinguen las cartas del mazo, las guardadas y las bloqueadas"
		col.elegir_pestana("gambit")
		if not rejilla.has_node("gelu/Candado") or rejilla.has_node("alea/Candado"):
			motivo = "no se distinguen tus gambits de los bloqueados"
	col.volver()
	if motivo != "bien":
		return motivo
	if _arbol().paused:
		return "al cerrarla sigue en pausa"
	return "bien" if pantalla.is_inside_tree() else "se pierde la pantalla de debajo"


func prueba_la_coleccion_se_abre_desde_el_camino_y_no_en_combate() -> String:
	Progreso.reiniciar()
	var run := EstadoRun.nueva("estandar", 7)
	EstadoRun.actual = run
	run.elegir(0)
	run.piezas.assign(["peon", "arconte", "caballo_alfil", "caballo_arquero", "caballo_guerrero", "caballo_torre"])
	run.cartas.assign(["cura", "moneda_antigua"])
	run.mazo.assign(["cura"])
	run.gambits.assign(["alea"])
	Encrucijada.abrir_en_tienda = false
	var combate: Node = (load(Encrucijada.COMBATE) as PackedScene).instantiate()
	_arbol().root.add_child(combate)
	var acceso_en_combate: bool = combate.find_child("AbrirColeccion", true, false) != null
	combate.free()
	var camino: Node = (load("res://src/run/encrucijada.tscn") as PackedScene).instantiate()
	_arbol().root.add_child(camino)
	var motivo: String = _abre_y_cierra(camino, run)
	camino.free()
	_arbol().paused = false
	EstadoRun.actual = null
	Coleccion.pestana = "rey"
	Progreso.borrar()
	return "el combate sigue mostrando el acceso a la colección" if acceso_en_combate else motivo


func prueba_la_coleccion_del_camino_edita_y_guarda_el_equipo() -> String:
	Progreso.reiniciar()
	var run := EstadoRun.nueva("estandar", 7)
	EstadoRun.actual = run
	run.anadir("gambit", "alea")
	var pieza: String = run.piezas[0]
	var carta: String = run.mazo[0]
	var camino: Node = (load("res://src/run/encrucijada.tscn") as PackedScene).instantiate()
	_arbol().root.add_child(camino)
	var boton := camino.find_child("AbrirColeccion", true, false) as Button
	boton.pressed.emit()
	var col := boton.find_child("Coleccion", true, false) as Coleccion
	var rejilla: Node = col.get_node("Rejilla")
	col.elegir_pestana("pieza")
	(rejilla.get_node(pieza) as Button).pressed.emit()
	var favorita: bool = rejilla.has_node(pieza + "/Estrella")
	col.elegir_rareza(Catalogo.carta(carta).rareza)
	(rejilla.get_node(carta) as Button).pressed.emit()
	var fuera_del_mazo: bool = not rejilla.has_node(carta + "/Visto")
	col.elegir_pestana("gambit")
	(rejilla.get_node("alea") as Button).pressed.emit()
	var sin_gambit: bool = not rejilla.has_node("alea/Visto")
	col.volver()
	var cargado: bool = Progreso.cargar()
	var guardada: EstadoRun = EstadoRun.actual
	var guardado: bool = (cargado and guardada != null and pieza in guardada.favoritas
		and not carta in guardada.mazo and not "alea" in guardada.equipados)
	camino.free()
	_arbol().paused = false
	Coleccion.pestana = "rey"
	Coleccion.rareza_cartas = Rareza.COMUN
	Progreso.borrar()
	if not favorita or not fuera_del_mazo or not sin_gambit:
		return "la coleccion del camino no cambia favoritas, cartas o gambits"
	return "bien" if guardado else "los cambios no se han guardado en la run"


func prueba_la_coleccion_del_camino_cambia_de_rey() -> String:
	Progreso.reiniciar()
	Progreso.desbloquear_rey("soberano")
	Progreso.desbloquear_rey("avaro")
	var run := EstadoRun.nueva("soberano", 7)
	EstadoRun.actual = run
	for gambit: String in ["alea", "gelu", "meteor"]:
		run.anadir("gambit", gambit)
	run.anadir("carta", "moneda_antigua")
	run.elegir(0)
	var camino: Node = (load("res://src/run/encrucijada.tscn") as PackedScene).instantiate()
	_arbol().root.add_child(camino)
	var boton := camino.find_child("AbrirColeccion", true, false) as Button
	boton.pressed.emit()
	var col := boton.find_child("Coleccion", true, false) as Coleccion
	var rejilla: Node = col.get_node("Rejilla")
	col.elegir_pestana("rey")
	(rejilla.get_node("nigromante") as Button).pressed.emit()
	var bloqueo: bool = run.rey == "soberano"
	(rejilla.get_node("avaro") as Button).pressed.emit()
	var marcado: bool = rejilla.has_node("avaro/Corona") and not rejilla.has_node("soberano/Corona")
	var cupo: bool = (col.get_node("Configuracion/Gambits") as Label).text == "2/2"
	col.elegir_rareza(Catalogo.carta("moneda_antigua").rareza)
	var sinergia: bool = rejilla.has_node("moneda_antigua/BrilloSinergia")
	col.volver()
	var cargado: bool = Progreso.cargar()
	var guardada: EstadoRun = EstadoRun.actual
	var guardado: bool = (cargado and guardada != null and guardada.rey == "avaro"
		and guardada.equipados == ["alea", "gelu"] and "meteor" in guardada.gambits)
	camino.free()
	var rey_en_combate: bool = false
	if guardado:
		var escena: Node = (load(Encrucijada.COMBATE) as PackedScene).instantiate()
		_arbol().root.add_child(escena)
		var combate: Combate = escena.combate
		rey_en_combate = combate.reyes[Bando.BLANCAS] == "avaro"
		escena.free()
	_arbol().paused = false
	Coleccion.pestana = "rey"
	Coleccion.rareza_cartas = Rareza.COMUN
	Progreso.borrar()
	if not bloqueo or not marcado:
		return "la corona no distingue al rey elegido de los bloqueados"
	if not cupo or not sinergia:
		return "la coleccion no actualiza los gambits y las sinergias del rey"
	if not guardado:
		return "el rey nuevo o sus gambits no se guardan"
	return "bien" if rey_en_combate else "el combate no usa el rey elegido en la coleccion"


func prueba_las_notas_van_en_varias_lineas() -> String:
	var nota: String = Ui.nota("TITULO\n" + "palabra ".repeat(40).strip_edges())
	for linea: String in nota.split("\n"):
		if linea.length() > Ui.LETRAS_NOTA:
			return "una linea de %d letras" % linea.length()
	return "bien" if nota.begins_with("TITULO\npalabra") and nota.count("palabra") == 40 else "pierde texto"
