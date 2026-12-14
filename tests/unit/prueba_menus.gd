extends RefCounted

# Menu principal, opciones y pausa (fase 8a).

const MENU := preload("res://src/menus/menu_principal.tscn")
const COMBATE := preload("res://src/combate/combate.tscn")


func _arbol() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _limpiar() -> void:
	Progreso.reiniciar()
	_arbol().paused = false


func prueba_menu_sin_run_ofrece_nueva_run() -> String:
	_limpiar()
	var m: MenuPrincipal = MENU.instantiate()
	_arbol().root.add_child(m)
	var motivo: String = "bien"
	for n: String in ["Jugar", "Tienda", "Libre", "Opciones"]:
		if m.find_child(n, true, false) == null:
			motivo = "falta el boton %s" % n
	if m.find_child("Continuar", true, false) != null:
		motivo = "sale CONTINUAR sin run"
	m.free()
	return motivo


func prueba_menu_con_run_ofrece_continuar() -> String:
	_limpiar()
	EstadoRun.actual = EstadoRun.nueva("estandar", 3)
	var m: MenuPrincipal = MENU.instantiate()
	_arbol().root.add_child(m)
	var motivo: String = "bien" if m.find_child("Continuar", true, false) != null and m.find_child("Jugar", true, false) == null else "con run no sale CONTINUAR"
	m.free()
	_limpiar()
	return motivo


func prueba_opciones_cambian_el_idioma() -> String:
	_limpiar()
	var m: MenuPrincipal = MENU.instantiate()
	_arbol().root.add_child(m)
	var p: PanelOpciones = m.opciones()
	p.poner_idioma("en")
	var en: bool = TranslationServer.get_locale().begins_with("en") and TranslationServer.translate("NUEVA RUN") != "NUEVA RUN"
	p.poner_idioma("es")
	var motivo: String = "bien" if en and TranslationServer.get_locale() == "es" else "el idioma no cambia"
	m.free()
	return motivo


func prueba_borrar_progreso_pide_confirmar() -> String:
	_limpiar()
	Progreso.ganar_medallas(8)
	EstadoRun.actual = EstadoRun.nueva("estandar", 5)
	var p := PanelOpciones.new(true)
	_arbol().root.add_child(p)
	p.borrar_progreso()
	var motivo: String = "bien"
	if Progreso.medallas != 8:
		motivo = "borra a la primera"
	else:
		p.borrar_progreso()
		if Progreso.medallas != 0 or EstadoRun.actual != null:
			motivo = "no borra a la segunda"
	p.free()
	_limpiar()
	return motivo


func prueba_pausa_para_el_juego() -> String:
	_limpiar()
	var esc: CombateEscena = COMBATE.instantiate()
	esc.rival_al_azar = false
	_arbol().root.add_child(esc)
	esc.pausar()
	var motivo: String = "bien"
	if not _arbol().paused or esc.pausa == null or esc.pausa.find_child("SalirMenu", true, false) == null:
		motivo = "Esc no pausa o falta SALIR AL MENU"
	else:
		esc.seguir()
		if _arbol().paused or esc.pausa != null:
			motivo = "SEGUIR no quita la pausa"
	esc.free()
	_limpiar()
	return motivo


func prueba_partida_libre_ignora_la_run_a_medias() -> String:
	_limpiar()
	EstadoRun.actual = EstadoRun.nueva("estandar", 7)
	EstadoRun.actual.elegir(0)
	CombateEscena.forzar_libre = true
	var esc: CombateEscena = COMBATE.instantiate()
	esc.rival_al_azar = false
	_arbol().root.add_child(esc)
	var motivo: String = "bien"
	if esc.run != null or esc.get_node_or_null("HUD/Reyes") == null:
		motivo = "la partida libre entra en modo run"
	elif EstadoRun.actual.rival.is_empty():
		motivo = "la run pierde su combate a medias"
	esc.free()
	_limpiar()
	return motivo
