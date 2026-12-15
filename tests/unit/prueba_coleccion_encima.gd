extends RefCounted

# La Coleccion abierta encima de otra pantalla (BotonColeccion).


func _arbol() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _abre_y_cierra(pantalla: Node) -> String:
	var b := pantalla.find_child("AbrirColeccion", true, false) as BotonColeccion
	if b == null:
		return "no hay boton"
	b.pressed.emit()
	var col := b.find_child("Coleccion", true, false) as Coleccion
	if col == null or not col.encima or not _arbol().paused:
		return "no se abre encima, con el juego en pausa"
	col.volver()
	if _arbol().paused:
		return "al cerrarla sigue en pausa"
	return "bien" if pantalla.is_inside_tree() else "se pierde la pantalla de debajo"


func prueba_se_abre_desde_la_run_y_el_combate() -> String:
	EstadoRun.actual = EstadoRun.nueva("estandar", 7)
	Encrucijada.abrir_en_tienda = false
	var motivo: String = "bien"
	for ruta: String in [Encrucijada.COMBATE, "res://src/run/encrucijada.tscn"]:
		var p: Node = (load(ruta) as PackedScene).instantiate()
		_arbol().root.add_child(p)
		motivo = _abre_y_cierra(p)
		p.free()
		_arbol().paused = false
		if motivo != "bien":
			motivo = "%s: %s" % [ruta.get_file(), motivo]
			break
	EstadoRun.actual = null
	Progreso.borrar()
	return motivo


func prueba_las_notas_van_en_varias_lineas() -> String:
	var nota: String = Ui.nota("TITULO\n" + "palabra ".repeat(40).strip_edges())
	for linea: String in nota.split("\n"):
		if linea.length() > Ui.LETRAS_NOTA:
			return "una linea de %d letras" % linea.length()
	return "bien" if nota.begins_with("TITULO\npalabra") and nota.count("palabra") == 40 else "pierde texto"
