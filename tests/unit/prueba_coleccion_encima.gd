extends RefCounted

# La Coleccion abierta encima de otra pantalla (BotonColeccion).


func _arbol() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _abre_y_cierra(pantalla: Node, run: EstadoRun) -> String:
	var b := pantalla.find_child("AbrirColeccion", true, false) as BotonColeccion
	if b == null:
		return "no hay boton"
	if (b.get_node("Libro") as TextureRect).texture != ArteColeccion.LIBRO:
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
		if not rejilla.has_node("cura/Visto") or rejilla.has_node("moneda_antigua/Candado") +				or not rejilla.get_children().any(func(n: Node) -> bool: return n.has_node("Candado")):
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


func prueba_se_abre_desde_la_run_y_el_combate() -> String:
	Progreso.reiniciar()
	var run := EstadoRun.nueva("estandar", 7)
	EstadoRun.actual = run
	run.elegir(0)
	run.piezas.assign(["peon", "arconte", "caballo_alfil", "caballo_arquero", "caballo_guerrero", "caballo_torre"])
	run.cartas.assign(["cura", "moneda_antigua"])
	run.mazo.assign(["cura"])
	run.gambits.assign(["alea"])
	Encrucijada.abrir_en_tienda = false
	var motivo: String = "bien"
	for ruta: String in [Encrucijada.COMBATE, "res://src/run/encrucijada.tscn"]:
		var p: Node = (load(ruta) as PackedScene).instantiate()
		_arbol().root.add_child(p)
		motivo = _abre_y_cierra(p, run)
		p.free()
		_arbol().paused = false
		if motivo != "bien":
			motivo = "%s: %s" % [ruta.get_file(), motivo]
			break
	EstadoRun.actual = null
	Coleccion.pestana = "rey"
	Progreso.borrar()
	return motivo


func prueba_las_notas_van_en_varias_lineas() -> String:
	var nota: String = Ui.nota("TITULO\n" + "palabra ".repeat(40).strip_edges())
	for linea: String in nota.split("\n"):
		if linea.length() > Ui.LETRAS_NOTA:
			return "una linea de %d letras" % linea.length()
	return "bien" if nota.begins_with("TITULO\npalabra") and nota.count("palabra") == 40 else "pierde texto"
