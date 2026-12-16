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
	for n: String in ["Jugar", "NuevaRun", "Tienda", "Libre", "Opciones", "Coleccion", "Creditos"]:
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
	var motivo: String = "bien" if m.find_child("Continuar", true, false) != null and m.find_child("NuevaRun", true, false) == null else "con run no sale CONTINUAR"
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
	var p := PanelOpciones.new()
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


# ------------------------------------------------------------ coleccion (8b)

const COLECCION := preload("res://src/menus/coleccion.tscn")


func prueba_coleccion_lo_cuenta_todo() -> String:
	if Coleccion.ids_de("rey").size() != Catalogo.todos("reyes").size():
		return "faltan reyes"
	if Coleccion.ids_de("carta").size() != Cartas.IMPLEMENTADAS.size():
		return "faltan cartas"
	if Coleccion.ids_de("gambit").size() != Gambits.IMPLEMENTADOS.size():
		return "faltan gambits"
	if Coleccion.ids_de("pieza").size() != Catalogo.todos("piezas").size():
		return "faltan piezas"
	var cartas: Array[String] = Coleccion.ids_de("carta")
	for i: int in range(1, cartas.size()):
		if Rareza.indice(Catalogo.carta(cartas[i]).rareza) < Rareza.indice(Catalogo.carta(cartas[i - 1]).rareza):
			return "las cartas no van por rareza"
	return "bien"


func prueba_coleccion_sabe_lo_que_tienes() -> String:
	_limpiar()
	Progreso.comprados["carta"] = ["cura"]
	EstadoRun.actual = EstadoRun.nueva("estandar", 9)
	var de_run: String = EstadoRun.actual.mazo[0]
	var motivo: String = "bien"
	if Coleccion.estado("rey", "estandar") != "tuyo" or Coleccion.estado("rey", "horda") != "bloqueado":
		motivo = "los reyes no salen bien"
	elif Coleccion.estado("carta", "cura") != "tuyo":
		motivo = "lo comprado no sale como tuyo"
	elif de_run != "cura" and Coleccion.estado("carta", de_run, EstadoRun.actual) != "run":
		motivo = "lo de la run no sale como de la run"
	elif Coleccion.estado("pieza", "arconte") != "bloqueado":
		motivo = "una pieza especial aparece desbloqueada sin compra permanente"
	_limpiar()
	return motivo


func prueba_pantalla_de_coleccion() -> String:
	_limpiar()
	var c: Coleccion = COLECCION.instantiate()
	_arbol().root.add_child(c)
	var motivo: String = "bien"
	var rejilla: Node = c.find_child("Rejilla", true, false)
	var cartas: int = 0
	for r: String in Rareza.ORDEN:
		c.elegir_rareza(r)
		cartas += rejilla.get_child_count()
	if cartas != Cartas.IMPLEMENTADAS.size():
		motivo = "la pestaña de cartas no las enseña todas"
	else:
		c.mostrar("duelo")
		var estado: Label = c.find_child("Estado", true, false)
		var cara: CaraCarta = c.find_child("Cara", true, false) as CaraCarta
		var casilla: CaraCarta = rejilla.get_child(0).get_child(0) as CaraCarta
		if cara == null or cara.id != "duelo" or estado == null or not "Bloqueado" in estado.text:
			motivo = "la ficha no ensena la carta y que esta bloqueada"
		elif casilla == null or casilla.id == "":
			motivo = "las casillas de las cartas no llevan su cara"
		else:
			c.elegir_pestana("rey")
			if rejilla.get_child_count() != Catalogo.todos("reyes").size():
				motivo = "la pestaña de reyes no los enseña"
	c.free()
	Coleccion.pestana = "rey"
	Coleccion.rareza_cartas = Rareza.COMUN
	return motivo


func prueba_carta_cobrada_conserva_su_ficha_y_marca_el_mazo() -> String:
	_limpiar()
	var run := EstadoRun.nueva("avaro", 9)
	EstadoRun.actual = run
	var id: String = "moneda_antigua"
	run.mazo.erase(id)
	run.premio = {"modo": "draft", "elegir": 1, "items": [{"tipo": "carta", "id": id}]}
	if not run.cobrar([0]):
		_limpiar()
		return "no se cobra el premio"
	Progreso.desde_dict(bytes_to_var(var_to_bytes(Progreso.a_dict())))
	Coleccion.pestana = "carta"
	Coleccion.rareza_cartas = Catalogo.carta(id).rareza
	var c: Coleccion = COLECCION.instantiate()
	c.run = EstadoRun.actual
	_arbol().root.add_child(c)
	var celda: Node = c.get_node("Rejilla").get_node(id)
	c.mostrar(id)
	var ficha: Node = c.get_node("Ficha")
	var selector: OptionButton = ficha.get_node_or_null("Sinergias")
	var miniatura := celda.get_child(0) as CaraCarta
	var motivo: String = "bien"
	if celda.has_node("Candado") or not celda.has_node("Visto") or not celda.has_node("BrilloSinergia"):
		motivo = "la carta cobrada no se marca en el mazo con su sinergia"
	elif miniatura == null or not (miniatura.get("_def") as CartaDef).mejorada:
		motivo = "la miniatura no muestra la carta mejorada por el rey actual"
	elif selector == null or selector.get_item_metadata(selector.selected) != "avaro":
		motivo = "la ficha no selecciona la mejora activa del Avaro"
	else:
		var cara: CaraCarta = ficha.get_node("Cara")
		if not (cara.get("_def") as CartaDef).mejorada:
			motivo = "la ficha no muestra el efecto mejorado"
		else:
			selector.select(0)
			selector.item_selected.emit(0)
			if (cara.get("_def") as CartaDef).mejorada:
				motivo = "no se puede comprobar el efecto base"
	c.free()
	var menu: Coleccion = COLECCION.instantiate()
	Progreso.comprados["carta"] = ["cura"]
	_arbol().root.add_child(menu)
	celda = menu.get_node("Rejilla").get_node(id)
	if motivo == "bien" and (not celda.has_node("Candado") or celda.has_node("Visto") or celda.has_node("BrilloSinergia")):
		motivo = "en el menú, una carta de la run debe conservar el candado y no llevar marcas del mazo"
	menu.elegir_rareza(Catalogo.carta("cura").rareza)
	celda = menu.get_node("Rejilla").get_node("cura")
	if motivo == "bien" and (celda.has_node("Candado") or not celda.has_node("Permanente")):
		motivo = "en el menú, una carta comprada debe salir desbloqueada"
	menu.free()
	Coleccion.pestana = "rey"
	Coleccion.rareza_cartas = Rareza.COMUN
	_limpiar()
	return motivo


# ---- preparar el combate (10d)

func prueba_coleccion_prepara_el_combate() -> String:
	_limpiar()
	var run := EstadoRun.nueva("estandar", 12)
	EstadoRun.actual = run
	run.anadir("gambit", "gelu")   # el primero se equipa solo
	run.elegir(0)
	Coleccion.preparando = true
	Coleccion.pestana = "pieza"
	var c: Coleccion = COLECCION.instantiate()
	_arbol().root.add_child(c)
	var motivo: String = "bien"
	var pieza: String = run.piezas[0]
	if c.find_child("EmpezarCombate", true, false) == null or c.find_child("Volver", true, false) != null:
		motivo = "preparando no sale EMPEZAR COMBATE en vez de VOLVER"
	elif c.find_child("arconte", true, false) != null or c.find_child("caballo_torre", true, false) != null:
		motivo = "preparando salen piezas que no estan en la tienda"
	else:
		var rejilla: Node = c.find_child("Rejilla", true, false)
		(rejilla.get_node(pieza) as Button).pressed.emit()
		if run.favoritas != [pieza] or rejilla.get_node(pieza).get_node_or_null("Estrella") == null:
			motivo = "un clic en una pieza de tu equipo no la deja favorita con su estrella"
		elif (c.get_node("Configuracion/Favoritos") as Label).text != "1/4":
			motivo = "la configuracion no cuenta las favoritas"
		else:
			c.elegir_pestana("gambit")
			(rejilla.get_node("gelu") as Button).pressed.emit()
			if "gelu" in run.equipados:
				motivo = "el gambit no se quita"
	c.free()
	Coleccion.preparando = false
	Coleccion.pestana = "rey"
	_limpiar()
	return motivo


func prueba_prepara_el_mazo_y_respeta_sus_cupos() -> String:
	_limpiar()
	var run := EstadoRun.nueva("estandar", 13)
	EstadoRun.actual = run
	run.elegir(0)
	Coleccion.preparando = true
	Coleccion.pestana = "carta"
	Coleccion.rareza_cartas = Rareza.COMUN
	var fuera: String = ""
	for id: String in run.mazo:
		if Catalogo.carta(id).rareza == Rareza.COMUN:
			fuera = id
			break
	var nueva: String = ""
	for id: String in Catalogo.todos("cartas"):
		var cd: CartaDef = Catalogo.carta(id)
		if cd.id in Cartas.IMPLEMENTADAS and cd.rareza == Rareza.COMUN and not id in run.cartas:
			nueva = id
			break
	if nueva == "":
		_limpiar()
		return "no hay una comun libre para la prueba"
	run.anadir("carta", nueva)   # queda en la coleccion, no en el mazo lleno
	var c: Coleccion = COLECCION.instantiate()
	_arbol().root.add_child(c)
	var motivo: String = "bien"
	var cuenta: Label = c.get_node("Configuracion/Mazo cartas") as Label
	if cuenta == null or cuenta.text != "20/20":
		motivo = "el mazo no se cuenta sobre 20"
	else:
		(c.find_child("Rejilla", true, false).get_node(nueva) as Button).pressed.emit()
		var rejilla: Node = c.find_child("Rejilla", true, false)
		if run.cartas_en_mazo(Rareza.COMUN) != 8 or nueva in run.mazo:
			motivo = "el mazo admite mas de 8 comunes"
		elif (rejilla.get_node(nueva) as Node).has_node("Visto"):
			motivo = "una carta que no entra se marca como elegida"
		else:
			(rejilla.get_node(fuera) as Button).pressed.emit()
			rejilla = c.find_child("Rejilla", true, false)
			if run.cartas_en_mazo(Rareza.COMUN) != 7 or fuera in run.mazo:
				motivo = "un clic no saca la carta del mazo"
			elif (c.get_node("Configuracion/Mazo cartas") as Label).text != "19/20":
				motivo = "el mazo no baja a 19"
			elif (rejilla.get_node(fuera) as Node).has_node("Visto"):
				motivo = "la carta que sale sigue marcada"
			else:
				# Con el mazo incompleto no se empieza el combate.
				c.empezar_combate()
				if not Coleccion.preparando:
					motivo = "se empieza el combate con el mazo incompleto"
				else:
					(c.find_child("Rejilla", true, false).get_node(nueva) as Button).pressed.emit()
					rejilla = c.find_child("Rejilla", true, false)
					if not nueva in run.mazo or not run.mazo_completo():
						motivo = "la comun nueva no ocupa el hueco"
					elif (c.get_node("Configuracion/Mazo cartas") as Label).text != "20/20":
						motivo = "el mazo no vuelve a 20"
					elif not (rejilla.get_node(nueva) as Node).has_node("Visto"):
						motivo = "la carta nueva no se marca"
					else:
						(rejilla.get_node(fuera) as Button).mouse_entered.emit()
						var cara: CaraCarta = c.get_node("Ficha/Cara")
						if cara.id != nueva or c.seleccion != nueva:
							motivo = "el raton cambia la ficha de la carta fijada"
	c.free()
	Coleccion.preparando = false
	Coleccion.pestana = "rey"
	Coleccion.rareza_cartas = Rareza.COMUN
	_limpiar()
	return motivo


# ------------------------------------------------------------ pulido (9d)

func prueba_creditos_desde_el_menu() -> String:
	_limpiar()
	var m: MenuPrincipal = MENU.instantiate()
	_arbol().root.add_child(m)
	var motivo: String = "bien"
	if m.find_child("Creditos", true, false) == null:
		motivo = "no hay boton de creditos"
	else:
		var p: PanelCreditos = m.creditos()
		var texto: String = ""
		for l: Node in p.find_children("*", "Label", true, false):
			texto += (l as Label).text + "\n"
		if not "Jersey" in texto or not "Godot" in texto or not "DeusLower" in texto or texto.count("VFIan") != PanelCreditos.DESARROLLO.size():
			motivo = "faltan creditos: %s" % texto
	m.free()
	return motivo


func prueba_tema_de_botones() -> String:
	var t: Theme = Ui.tema()
	var normal: StyleBoxTexture = t.get_stylebox("normal", "Button") as StyleBoxTexture
	var hover: StyleBoxTexture = t.get_stylebox("hover", "Button") as StyleBoxTexture
	if normal == null or normal.texture != Ui.TEX_BOTON or hover == null or hover.modulate_color != Ui.BRILLO:
		return "los botones no son de madera o no se iluminan"
	var panel: StyleBoxTexture = t.get_stylebox("panel", "PanelContainer") as StyleBoxTexture
	if panel == null or panel.texture != Ui.TEX_MARCO:
		return "los paneles no llevan el marco dorado"
	# llega tambien a lo que cuelga de una CanvasLayer (combate, pausa)
	var capa := CanvasLayer.new()
	var b := Button.new()
	capa.add_child(b)
	_arbol().root.add_child(capa)
	var caja: StyleBoxTexture = b.get_theme_stylebox("normal") as StyleBoxTexture
	capa.free()
	if caja == null or caja.texture != Ui.TEX_BOTON:
		return "un boton en una CanvasLayer no lleva el tema"
	return "bien"


# ---------------------------------------------------------------- arte (10a)

func prueba_jugar_abre_el_submenu_y_volver_lo_cierra() -> String:
	_limpiar()
	var m: MenuPrincipal = MENU.instantiate()
	_arbol().root.add_child(m)
	var motivo: String = "bien"
	var portada: Control = m.find_child("Portada", true, false)
	var submenu: Control = m.find_child("Submenu", true, false)
	if not portada.visible or submenu.visible:
		motivo = "no arranca en la portada"
	m.abrir_jugar()
	if motivo == "bien" and (not m.en_submenu or portada.visible):
		motivo = "JUGAR no deja la portada"
	if motivo == "bien" and submenu.find_child("NuevaRun", true, false) == null:
		motivo = "el submenu no ofrece NUEVA RUN"
	m.atras()
	if motivo == "bien" and (m.en_submenu or submenu.visible):
		motivo = "VOLVER no cierra el submenu"
	m.free()
	return motivo


func prueba_el_menu_ensena_las_medallas() -> String:
	_limpiar()
	Progreso.medallas = 7
	var m: MenuPrincipal = MENU.instantiate()
	_arbol().root.add_child(m)
	var cuenta: Label = m.find_child("Cuenta", true, false)
	var motivo: String = "bien" if cuenta != null and cuenta.text == "7" else "no salen las medallas"
	m.free()
	_limpiar()
	return motivo


func prueba_las_pantallas_llevan_el_fondo_de_madera() -> String:
	var f: TextureRect = Ui.fondo()
	var motivo: String = "bien" if f.texture == Ui.TEX_FONDO and f.mouse_filter == Control.MOUSE_FILTER_IGNORE else "el fondo no es el de madera"
	f.free()
	return motivo


# ---------------------------------------------------------------- opciones (10e)

func prueba_la_pausa_es_la_pantalla_de_opciones() -> String:
	_limpiar()
	var esc: CombateEscena = COMBATE.instantiate()
	esc.rival_al_azar = false
	_arbol().root.add_child(esc)
	esc.pausar()
	var motivo: String = "bien"
	var panel: PanelOpciones = esc.pausa.find_child("Opciones", true, false)
	if panel == null or not panel.en_pausa:
		motivo = "la pausa no lleva las opciones"
	else:
		for n: String in ["Idioma", "PantallaCompleta", "Temblor", "VolumenMusica", "VolumenEfectos", "Guias", "SalirMenu", "Seguir"]:
			if panel.find_child(n, true, false) == null:
				motivo = "falta %s en la pausa" % n
		if panel.find_child("Borrar", true, false) != null:
			motivo = "en la pausa se puede borrar el progreso"
		elif motivo == "bien":
			(panel.find_child("Seguir", true, false) as Button).pressed.emit()
			if _arbol().paused or esc.pausa != null:
				motivo = "SEGUIR no quita la pausa"
	esc.free()
	_limpiar()
	return motivo


func prueba_selector_de_idiomas_en_opciones() -> String:
	_limpiar()
	var p := PanelOpciones.new()
	_arbol().root.add_child(p)
	var motivo := "bien"
	(p.find_child("Idioma", true, false) as Button).pressed.emit()
	var panel := p.get_node("Idiomas") as PanelIdiomas
	for codigo: String in PanelOpciones.IDIOMAS:
		var boton := panel.find_child("Idioma_" + codigo, true, false) as Button
		if boton == null or boton.icon == null or boton.text != PanelOpciones.IDIOMAS[codigo]:
			motivo = "Falta la bandera o el nombre de " + codigo
	(panel.find_child("Idioma_fr", true, false) as Button).pressed.emit()
	if TranslationServer.get_locale() != "fr" or TranslationServer.translate("JUGAR") != "JOUER":
		motivo = "La selección no muestra la traducción francesa"
	p.poner_idioma("es")
	p.free()
	return motivo


func prueba_traducciones_de_todos_los_idiomas() -> String:
	var archivo := FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var columnas := archivo.get_csv_line()
	var marcas := RegEx.create_from_string("%[ds%]|[{][a-z_]+[}]")
	for codigo: String in PanelOpciones.IDIOMAS:
		if codigo != "es" and (not columnas.has(codigo) or not TranslationServer.get_loaded_locales().has(codigo)):
			return "Falta el idioma " + codigo
	while not archivo.eof_reached():
		var fila := archivo.get_csv_line()
		if fila.size() == 1 and fila[0] == "":
			continue
		if fila.size() != columnas.size():
			return "Fila incompleta en " + fila[0]
		var referencia: Array[String] = []
		for i: int in fila.size():
			var encontrados: Array[String] = []
			for marca: RegExMatch in marcas.search_all(fila[i]):
				encontrados.append(marca.get_string())
			if i == 0:
				referencia = encontrados
			elif fila[i].is_empty() or encontrados != referencia:
				return "Revisar %s en %s" % [fila[0], columnas[i]]
	return "bien"


func prueba_idioma_primera_visita() -> String:
	_limpiar()
	var aj := _arbol().root.get_node("Ajustes")
	aj.idioma_elegido = false
	aj.guardar()
	aj.cargar(aj.ruta)
	var m: MenuPrincipal = MENU.instantiate()
	_arbol().root.add_child(m)
	var selector := m.get_node_or_null("Idiomas") as PanelIdiomas
	if selector == null or not selector.obligatorio:
		m.free()
		return "Falta el selector inicial"
	(selector.find_child("Idioma_es", true, false) as Button).pressed.emit()
	m.free()
	aj.cargar(aj.ruta)
	m = MENU.instantiate()
	_arbol().root.add_child(m)
	var guardado: bool = aj.idioma_elegido and aj.idioma == "es" and not m.has_node("Idiomas")
	m.free()
	return "bien" if guardado else "Se vuelve a pedir el idioma tras elegir español"


func prueba_barra_de_volumen() -> String:
	var b := BarraVolumen.new(0.5)
	b.size = Vector2(200, 26)
	_arbol().root.add_child(b)
	var avisos: Array[float] = []
	b.cambiado.connect(func(v: float) -> void: avisos.append(v))
	b.poner(0.53)
	b.poner(0.55)
	b.poner(2.0)
	var motivo: String = "bien"
	if avisos.size() != 2 or not is_equal_approx(avisos[0], 0.55) or avisos[1] != 1.0 or b.valor != 1.0:
		motivo = "la barra no va de 5 en 5 o se sale: %s" % str(avisos)
	b.free()
	return motivo


func prueba_esc_cierra_los_creditos() -> String:
	_limpiar()
	var p := PanelCreditos.new()
	_arbol().root.add_child(p)
	var cerrado: Array[bool] = [false]
	p.cerrado.connect(func() -> void: cerrado[0] = true)
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_ESCAPE
	tecla.pressed = true
	p._unhandled_input(tecla)
	var motivo: String = "bien" if cerrado[0] and p.is_queued_for_deletion() else "Esc no cierra los creditos"
	p.free()
	return motivo
