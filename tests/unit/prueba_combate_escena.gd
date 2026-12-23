extends RefCounted

# La escena montada de verdad (sin esperar fotogramas: lo que se comprueba
# pasa al momento). El rival al azar se apaga para que no juegue solo.

const ESCENA := preload("res://src/combate/combate.tscn")


func _montar() -> Node:
	var esc: Node = ESCENA.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	return esc


func _montar_clasico() -> Node:
	var esc: Node = _montar()
	esc.call("nueva_partida", Montajes.clasico())
	return esc


func prueba_solo_espera_infanteria_si_puede_mover() -> String:
	var esc := _montar_clasico()
	var c: Combate = esc.get("combate")
	var hud: HudCombate = esc.get("hud")
	c.turno.normales = 0
	for q: Vector2i in c.tablero.casillas_de(Bando.BLANCAS):
		var pieza := c.tablero.pieza_en(q)
		if Turno.es_comun(pieza.tipo):
			pieza.recien_desplegada = true
	var espera := c.queda_algo_util() or hud._espera_infanteria(c.turno, true)
	c.tablero.pieza_en(Vector2i(1, 6)).recien_desplegada = false
	var disponible := c.queda_algo_util() and hud._espera_infanteria(c.turno, true)
	esc.free()
	return "bien" if not espera and disponible else "el aviso no refleja la movilidad de las comunes"


func prueba_verdugo_elige_entre_avanzar_y_golpear() -> String:
	for hacha: bool in [true, false]:
		var esc := _montar()
		var t := TableroEstado.new()
		var origen := Vector2i(3, 6)
		var objetivo := Vector2i(4, 5)
		t.colocar(origen, "rey", Bando.BLANCAS)
		t.colocar(Vector2i(7, 0), "rey", Bando.NEGRAS)
		t.colocar(objetivo, "torre", Bando.NEGRAS)
		esc.call("nueva_partida", t)
		t.poner_rey(Bando.BLANCAS, Catalogo.rey("verdugo"))
		var tab: TableroVista = esc.get("tablero")
		tab.pulsar(origen)
		if hacha:
			var clic := InputEventMouseButton.new()
			clic.button_index = MOUSE_BUTTON_RIGHT
			clic.pressed = true
			clic.position = tab.get_global_transform_with_canvas() * tab._centro_de(objetivo)
			tab._unhandled_input(clic)
		else:
			tab.pulsar(objetivo)
		var correcto := t.rey_de(Bando.BLANCAS) == (origen if hacha else objetivo) and t.casillas_de(Bando.NEGRAS).size() == 1
		esc.free()
		if not correcto:
			return "falló el hacha" if hacha else "falló la captura con movimiento"
	return "bien"


func prueba_salen_las_32_piezas() -> String:
	var esc: Node = _montar_clasico()
	var tab: TableroVista = esc.get_node("Tablero")
	var n: int = tab.get_node("Piezas").get_child_count()
	esc.free()
	return "bien" if n == 32 else "hay %d sprites de pieza" % n


func prueba_clic_selecciona_y_mueve() -> String:
	var esc: Node = _montar_clasico()
	var tab: TableroVista = esc.get_node("Tablero")
	var c: Combate = esc.get("combate")
	tab.pulsar(Vector2i(6, 7))                       # caballo blanco
	var motivo: String = "bien"
	if tab.seleccion != Vector2i(6, 7):
		motivo = "el clic no ha seleccionado el caballo"
	else:
		tab.pulsar(Vector2i(5, 5))
		if c.tablero.pieza_en(Vector2i(5, 5)) == null:
			motivo = "el caballo no ha llegado"
		elif tab.sprite_en(Vector2i(5, 5)) == null or tab.sprite_en(Vector2i(6, 7)) != null:
			motivo = "el sprite no ha seguido a la pieza"
	esc.free()
	return motivo


func prueba_no_se_tocan_las_piezas_rivales() -> String:
	var esc: Node = _montar_clasico()
	var tab: TableroVista = esc.get_node("Tablero")
	tab.pulsar(Vector2i(1, 0))                       # caballo negro en turno blanco
	var ok: bool = tab.seleccion == TableroVista.SIN_CASILLA
	esc.free()
	return "bien" if ok else "se ha podido seleccionar una pieza negra"


func prueba_fin_de_turno_y_hud() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var hud: HudCombate = esc.get_node("HUD")
	hud.fin_turno_pulsado.emit()
	var quien: String = (hud.get_node("%Quien") as Label).text
	var bando: String = c.turno.bando
	var esperado: String = TranslationServer.translate("NEGRAS · %d") % c.turno.numero
	esc.free()
	if bando != Bando.NEGRAS:
		return "el boton no ha pasado el turno"
	return "bien" if quien == esperado else "la pastilla dice '%s'" % quien


func prueba_la_tormenta_retira_sprites() -> String:
	var esc: Node = _montar()
	var t := TableroEstado.new()
	t.colocar(Vector2i(3, 3), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(4, 4), "rey", Bando.NEGRAS)
	t.colocar(Vector2i(0, 0), "torre", Bando.NEGRAS)
	esc.call("nueva_partida", t)
	var c: Combate = esc.get("combate")
	var tab: TableroVista = esc.get_node("Tablero")
	c.tormenta.ronda_inicio = 1
	c.tormenta.rondas_por_anillo = 1
	c.terminar_turno()
	c.terminar_turno()   # ronda 2: aviso
	c.terminar_turno()
	c.terminar_turno()   # ronda 3: cae el borde
	var queda: bool = tab.sprite_en(Vector2i(0, 0)) != null
	esc.free()
	return "bien" if not queda else "el sprite de la torre sigue tras caer el borde"


func prueba_meteorito_espera_al_impacto_para_romper_la_pieza_en_pantalla() -> String:
	var esc: Node = _montar_clasico()
	var c: Combate = esc.get("combate")
	var vista: TableroVista = esc.get_node("Tablero")
	var blanco := Vector2i(3, 1)
	var bando: String = Bando.BLANCAS
	for y: int in c.tablero.alto:
		for x: int in c.tablero.ancho:
			var q := Vector2i(x, y)
			if q != blanco:
				c.tablero.bloquear(q)
	c.poner_gambits(bando, ["meteor"])
	c.contador_gambits[bando]["meteor"] = int(Gambits.PERIODO["meteor"]) - 1
	Gambits.al_empezar_turno(c, bando)
	var vuelo := vista.capa_fx.get_node_or_null("Meteorito") as FxMeteor
	var motivo: String = "bien"
	if c.tablero.hay_pieza(blanco) or not c.tablero.crateres.has(blanco) or vista.sprite_en(blanco) != null:
		motivo = "la pieza sigue activa tras dispararse Meteor"
	elif vuelo == null or vuelo.pieza == null or vista.capa_fx.has_node("Explosion"):
		motivo = "la pieza debe verse hasta que llegue el meteorito"
	else:
		vuelo._process(FxMeteor.CAIDA)
		var explosion := vista.capa_fx.get_node_or_null("Explosion") as FxExplosion
		if explosion == null or vuelo.pieza.get_parent() != explosion:
			motivo = "el impacto no recoge la pieza para romperla"
	esc.free()
	return motivo


# ------------------------------------------------------------ fase 4b

func prueba_se_empieza_con_los_reyes_solos() -> String:
	var esc: Node = _montar()
	var tab: TableroVista = esc.get_node("Tablero")
	var n: int = tab.get_node("Piezas").get_child_count()
	var c: Combate = esc.get("combate")
	var ok_rey: bool = c.tablero.rey_de(Bando.BLANCAS) == Vector2i(3, 7)
	esc.free()
	if n != 2:
		return "hay %d sprites al empezar" % n
	return "bien" if ok_rey else "el rey blanco no esta en (3, 7)"


func prueba_comprar_y_desplegar_con_el_raton() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var tab: TableroVista = esc.get_node("Tablero")
	var inv: PanelInventario = esc.get("inventario")
	c.tienda.huecos[0] = "caballo"
	c.economia.oro[Bando.BLANCAS] = 50
	(esc.get_node("%Hueco0") as Button).pressed.emit()
	if c.economia.items(Bando.BLANCAS) != ["caballo"]:
		esc.free()
		return "el boton de la tienda no ha comprado"
	(esc.get_node("%Inv0") as Button).pressed.emit()
	var sitios: Array[Vector2i] = tab.casillas_despliegue()
	if inv.seleccion != 0 or sitios.is_empty():
		esc.free()
		return "elegir el hueco no ha marcado casillas"
	var donde: Vector2i = sitios[0]
	tab.pulsar(donde)
	var motivo: String = "bien"
	var p: Pieza = c.tablero.pieza_en(donde)
	if p == null or p.tipo != "caballo":
		motivo = "el caballo no ha llegado al tablero"
	elif tab.sprite_en(donde) == null:
		motivo = "no hay sprite del caballo desplegado"
	elif not c.economia.items(Bando.BLANCAS).is_empty():
		motivo = "el caballo sigue en el inventario"
	elif inv.seleccion != -1 or not tab.casillas_despliegue().is_empty():
		motivo = "el modo despliegue no se ha apagado"
	elif not c.jugadas(donde).is_empty():
		motivo = "la pieza recien desplegada se puede mover"
	esc.free()
	return motivo


func prueba_clic_fuera_cancela_el_despliegue() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var tab: TableroVista = esc.get_node("Tablero")
	var inv: PanelInventario = esc.get("inventario")
	c.economia.guardar(Bando.BLANCAS, "torre")
	(esc.get_node("%Inv0") as Button).pressed.emit()
	tab.pulsar(Vector2i(0, 0))
	var ok: bool = inv.seleccion == -1 and c.economia.items(Bando.BLANCAS).size() == 1 and c.tablero.pieza_en(Vector2i(0, 0)) == null
	esc.free()
	return "bien" if ok else "el clic fuera no ha cancelado sin desplegar"


func prueba_vender_desde_el_panel() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	c.economia.guardar(Bando.BLANCAS, "torre")
	var antes: int = c.economia.oro[Bando.BLANCAS]
	(esc.get_node("%Inv0") as Button).pressed.emit()
	(esc.get_node("%Vender") as Button).pressed.emit()
	var gana: int = int(c.economia.oro[Bando.BLANCAS]) - antes
	var vacio: bool = c.economia.items(Bando.BLANCAS).is_empty()
	esc.free()
	if not vacio:
		return "la torre sigue en el inventario"
	return "bien" if gana == Economia.precio_venta("torre") else "ha cobrado %d" % gana


func prueba_la_escena_monta_la_ia_con_su_oro() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var ia: IARival = esc.get("ia")
	var oro: int = c.economia.oro[Bando.NEGRAS]
	esc.free()
	if ia == null:
		return "la escena no tiene IA"
	return "bien" if oro == int(IARival.ECONOMIA[IARival.Dificultad.NORMAL][0]) else "las negras empiezan con %d de oro" % oro


# ------------------------------------------------------------ fase 6b

func _con(t: TableroEstado) -> Node:
	var esc: Node = _montar()
	esc.call("nueva_partida", t)
	return esc


func prueba_encadenar_con_el_raton() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(7, 0), "rey", Bando.NEGRAS)
	t.colocar(Vector2i(3, 6), "grillete", Bando.BLANCAS)
	var presa: Pieza = t.colocar(Vector2i(3, 2), "torre", Bando.NEGRAS)
	var esc: Node = _con(t)
	var tab: TableroVista = esc.get_node("Tablero")
	var c: Combate = esc.get("combate")
	tab.pulsar(Vector2i(3, 6))
	tab.pulsar(Vector2i(3, 2))
	var ok: bool = c.tablero.pieza_en(Vector2i(3, 6)).presa == presa
	esc.free()
	return "bien" if ok else "el clic en la torre no la ha encadenado"


func prueba_hilos_con_el_raton() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(7, 0), "rey", Bando.NEGRAS)
	var m: Pieza = t.colocar(Vector2i(3, 5), "marionetista", Bando.BLANCAS)
	t.colocar(Vector2i(3, 3), "torre", Bando.NEGRAS)
	t.colocar(Vector2i(6, 3), "caballo", Bando.NEGRAS)
	m.hilos = Habilidades.HILOS_CARGA
	var esc: Node = _con(t)
	var tab: TableroVista = esc.get_node("Tablero")
	var c: Combate = esc.get("combate")
	tab.pulsar(Vector2i(3, 5))      # el marionetista
	tab.pulsar(Vector2i(3, 3))      # la marioneta
	tab.pulsar(Vector2i(6, 3))      # se come a su caballo
	var p: Pieza = c.tablero.pieza_en(Vector2i(6, 3))
	var ok: bool = p != null and p.tipo == "torre" and tab.sprite_en(Vector2i(6, 3)) != null and tab.sprite_en(Vector2i(3, 3)) == null
	esc.free()
	return "bien" if ok else "los hilos no han movido la torre (o su sprite)"


func prueba_la_cadena_del_chino_queda_elegida() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(7, 0), "rey", Bando.NEGRAS)
	t.colocar(Vector2i(1, 6), "peon_chino", Bando.BLANCAS)
	t.colocar(Vector2i(2, 5), "caballo", Bando.NEGRAS)
	t.colocar(Vector2i(4, 3), "alfil", Bando.NEGRAS)
	var esc: Node = _con(t)
	var tab: TableroVista = esc.get_node("Tablero")
	tab.pulsar(Vector2i(1, 6))
	tab.pulsar(Vector2i(3, 4))
	var ok: bool = tab.seleccion == Vector2i(3, 4)
	tab.pulsar(Vector2i(5, 2))
	var c: Combate = esc.get("combate")
	ok = ok and c.tablero.pieza_en(Vector2i(4, 3)) == null and tab.sprite_en(Vector2i(4, 3)) == null
	esc.free()
	return "bien" if ok else "la cadena no sigue con el raton"


func prueba_elegir_rey_cambia_el_sprite_y_las_reglas() -> String:
	var esc: Node = _montar()
	esc.call("elegir_rey", Bando.BLANCAS, "verdugo")
	esc.call("elegir_rey", Bando.NEGRAS, "caballeria")
	var tab: TableroVista = esc.get_node("Tablero")
	var c: Combate = esc.get("combate")
	var rey_b: Vector2i = c.tablero.rey_de(Bando.BLANCAS)
	var rey_n: Vector2i = c.tablero.rey_de(Bando.NEGRAS)
	var ruta_b: String = tab.sprite_en(rey_b).texture.resource_path
	var ruta_n: String = tab.sprite_en(rey_n).texture.resource_path
	var mov: String = c.tablero.movimiento_rey(Bando.NEGRAS)
	esc.call("elegir_rey", Bando.BLANCAS, "estandar")
	esc.call("elegir_rey", Bando.NEGRAS, "estandar")
	esc.free()
	if not ruta_b.ends_with("reyes/verdugo_blancas.png") or not ruta_n.ends_with("reyes/caballeria_negras.png"):
		return "sprites %s / %s" % [ruta_b, ruta_n]
	return "bien" if mov == "caballo" else "el rey rival se mueve como %s" % mov


func prueba_carta_con_objetivo_desde_la_pantalla() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(4, 0), "rey", Bando.NEGRAS)
	var v: Pieza = t.colocar(Vector2i(2, 2), "torre", Bando.NEGRAS)
	var esc: Node = _con(t)
	var c: Combate = esc.get("combate")
	var tab: TableroVista = esc.get_node("Tablero")
	var panel: PanelCartas = esc.get("cartas")
	c.economia.guardar_carta(Bando.BLANCAS, "casilla_trampa")
	panel.elegida.emit(0)                      # se ve en grande
	var grande: CartaGrande = esc.get("carta_grande")
	if not grande.visible:
		esc.free()
		return "la carta no se ensena en grande"
	grande.usar.emit(0)                        # USAR: ahora toca elegir pieza
	if tab.carta != 0 or not Vector2i(2, 2) in tab.objetivos_carta():
		esc.free()
		return "el tablero no espera la pieza"
	tab.pulsar(Vector2i(2, 2))
	var ok: bool = v.veneno > 0 and c.economia.cartas[Bando.BLANCAS].is_empty() and tab.carta == -1
	esc.free()
	return "bien" if ok else "la trampa no se ha puesto"


func prueba_comprar_sobre_desde_la_tienda() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	c.economia.oro[Bando.BLANCAS] = c.tienda.precio_sobre(0)
	var fila: Node = esc.get_node("HUD/Tienda").find_child("Sobres", true, false)
	(fila.get_child(0) as Button).pressed.emit()
	var n: int = c.economia.cartas[Bando.BLANCAS].size()
	var ranura: RanuraInventario = (esc.get("cartas") as PanelCartas).huecos[0].get_node("Ranura")
	var dibujo: bool = ranura.textura != null and ranura.modo == "lamina"
	esc.free()
	return "bien" if n >= 2 and dibujo else "cartas %d, el primer hueco sin dibujo" % n


func prueba_pacto_oscuro_devuelve_el_turno_al_jugador() -> String:
	var esc: Node = _montar()
	esc.rival_al_azar = true
	esc.nueva_partida(Montajes.inicio())
	var c: Combate = esc.combate
	c.azar.seed = 7
	c.economia.oro[Bando.NEGRAS] = 0
	c.economia.ingreso[Bando.NEGRAS] = 0
	var turnos: Array[String] = []
	c.turno_cambiado.connect(func(ronda: int, bando: String) -> void:
		turnos.append("%s%d" % [bando, ronda]))
	c.economia.guardar_carta(Bando.BLANCAS, "pacto_oscuro")
	if not c.usar_carta(0):
		esc.free()
		return "no se puede usar Pacto Oscuro"
	c.terminar_turno()
	var esperas: Array[Timer] = esc.get("_esperas")
	# Cada turno de la IA espera una vez antes de preparar y otra antes
	# de mover su rey. Una espera de mas indica que dos IA siguen a la vez.
	for i: int in 4:
		if esperas.size() != 1:
			var cantidad: int = esperas.size()
			esc.free()
			return "hay %d esperas de la IA tras %s" % [cantidad, str(turnos)]
		esperas[0].timeout.emit()
	var devolvio_el_turno: bool = turnos == ["negras1", "negras2", "blancas3"] and esperas.is_empty()
	esc.free()
	return "bien" if devolvio_el_turno else "turnos despues de Pacto Oscuro: %s" % str(turnos)


# Tu sobre se abre en grande: espera el corte, lo partes, salen sus cartas
# y al guardarlas se cierra.
func prueba_el_sobre_se_abre_en_grande() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	c.tienda.sobres[0] = "starter_pack"
	c.economia.oro[Bando.BLANCAS] = c.tienda.precio_sobre(0)
	var fila: Node = esc.get_node("HUD/Tienda").find_child("Sobres", true, false)
	(fila.get_child(0) as Button).pressed.emit()
	var ap: AperturaSobre = esc.get("apertura")
	if ap == null:
		esc.free()
		return "no se abre"
	ap.fase = AperturaSobre.Fase.ESPERA
	var sobre: Rect2 = ap.get("_base")
	var inicio: Vector2 = sobre.position - Vector2(220, 20)
	var fin := Vector2(sobre.end.x + 220.0, inicio.y)
	ap.call("_empezar_corte", inicio)
	ap.call("_soltar_corte", fin)
	if ap.fase != AperturaSobre.Fase.ESPERA:
		esc.free()
		return "un tajo al aire abre el sobre"
	ap.call("_empezar_corte", inicio)
	ap.call("_seguir_corte", sobre.position + sobre.size * Vector2(0.10, 0.25))
	ap.call("_seguir_corte", sobre.position + sobre.size * Vector2(0.90, 0.50))
	ap.call("_soltar_corte", fin)
	if ap.fase != AperturaSobre.Fase.ABRE or not ap.has_node("Tapa") or not ap.has_node("Funda"):
		esc.free()
		return "el corte no sigue el tramo interior del gesto"
	var funda: TextureRect = ap.get_node("Funda")
	var mat := funda.material as ShaderMaterial
	var punto: Vector2 = mat.get_shader_parameter("punto")
	if punto.y <= 0.15 or ap.mesa.visible:
		esc.free()
		return "el filo no coincide con la costura antes de mostrar las cartas"
	ap.call("_sacar_cartas")
	var cartas: int = (ap.mesa.get("_cartas") as Array).size()
	ap.mesa.lista = true
	ap.mesa.recoger()
	var guardando: bool = (ap.mesa.get("_cartas") as Array).is_empty() and not ap.mesa.lista
	esc.free()
	if cartas != c.economia.cartas[Bando.BLANCAS].size():
		return "salen %d cartas" % cartas
	return "bien" if guardando else "no las guarda"


# En la mesa cada carta va por su lado: se vende una, se usa otra aunque
# estuviera en la bandeja, y las demas se quedan donde estaban.
func prueba_las_cartas_de_la_mesa_una_a_una() -> String:
	var esc: Node = _montar()
	var eco: Economia = (esc.get("combate") as Combate).economia
	var b: String = Bando.BLANCAS
	for i: int in Economia.HUECOS_CARTAS:
		eco.guardar_carta(b, "cura")
	eco.bandeja[b].append_array(["impulso_tactico", "moneda_antigua", "fortuna"])
	eco.cartas_cambiadas.emit(b)
	(esc.get("bandeja") as BandejaCartas).abrir()
	var mesa: MesaCartas = (esc.get("apertura") as AperturaSobre).mesa
	mesa.lista = true
	mesa.mirar(0)
	mesa.guardar_mirada()
	var no_cabe: bool = eco.bandeja[b].size() == 3
	var oro: int = eco.oro[b]
	mesa.vender_mirada()
	var vendida: bool = eco.bandeja[b] == ["moneda_antigua", "fortuna"] and eco.oro[b] > oro
	mesa.mirar(0)
	mesa.usar_mirada()
	var en_mano: bool = eco.cartas[b].back() == "moneda_antigua" and eco.bandeja[b] == ["fortuna"]
	mesa.cerrada.emit()
	var usada: bool = not "moneda_antigua" in eco.cartas[b] and eco.cartas[b].size() == Economia.HUECOS_CARTAS
	esc.free()
	if not no_cabe or not vendida:
		return "guarda sin sitio %s, vende %s" % [not no_cabe, vendida]
	return "bien" if en_mano and usada else "en la mano %s, usada %s" % [en_mano, usada]


# Una pieza tuya que no puede hacer nada dice por que y no queda elegida.
func prueba_la_pieza_congelada_dice_que_no() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var tab: TableroVista = esc.get_node("Tablero")
	var q := Vector2i(3, 5)
	c.tablero.colocar(q, "torre", Bando.BLANCAS)
	var p: Pieza = c.tablero.pieza_en(q)
	p.recien_desplegada = false
	p.congelada = 2
	var dicho: Array[String] = []
	tab.pieza_quieta.connect(func(_c: Vector2i, motivo: String) -> void: dicho.append(motivo))
	tab.pulsar(q)
	var elegida: bool = tab.seleccion == q
	p.congelada = 0
	var libre: String = Habilidades.por_que_quieta(c, p)
	esc.free()
	if elegida or dicho != ["ESTA PIEZA ESTÁ CONGELADA"]:
		return "elegida %s, dice %s" % [elegida, dicho]
	return "bien" if libre == "" else "sin hielo dice '%s'" % libre


# Turbatio lleva debajo los turnos que le faltan.
func prueba_el_gambit_periodico_cuenta_los_turnos() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	c.poner_gambits(Bando.BLANCAS, ["turbatio", "alea"])
	(esc.get("gambits")[Bando.BLANCAS] as GambitsMesa).poner(["turbatio", "alea"], 2, [])
	c.contador_gambits[Bando.BLANCAS] = {"turbatio": 3}
	esc.call("_contar_gambits")
	var faltan: Array = (esc.get("gambits")[Bando.BLANCAS] as GambitsMesa).get("_faltan")
	esc.free()
	return "bien" if 2 in faltan and faltan.count(2) == 1 else "faltan %s" % [faltan]


# Gelu deja marcadas sus 4 casillas aunque esten vacias, y las suelta
# cuando acaba el turno del rival (al empezar el siguiente turno del dueno).
func prueba_gelu_marca_sus_casillas_heladas() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var tab: TableroVista = esc.get_node("Tablero")
	c.poner_gambits(Bando.BLANCAS, ["gelu"])
	c.contador_gambits[Bando.BLANCAS] = {"gelu": 2}
	var frias: Array[Vector2i] = []
	c.gambit_salta.connect(func(efecto: String, _b: String, casillas: Array[Vector2i]) -> void:
		if efecto == "gelu":
			frias.assign(casillas))
	c.terminar_turno()   # negras
	c.terminar_turno()   # blancas: salta Gelu
	var marca: Array[Vector2i] = tab.gambits.casillas_frias()
	var efectos: Dictionary = tab.hielo.get("_casillas")
	var casillas_animadas: int = 0
	for efecto: ColorRect in efectos.values():
		var mat := efecto.material as ShaderMaterial
		if mat.shader == HieloVista.HIELO_PIEZA and float(mat.get_shader_parameter("opacidad_casilla")) < 0.5:
			casillas_animadas += 1
	c.terminar_turno()   # acaba blancas
	c.terminar_turno()   # acaba negras: empieza el turno blanco y se sueltan
	var quedan: Array[Vector2i] = tab.gambits.casillas_frias()
	esc.free()
	if frias.size() != 4:
		return "Gelu no elige 4 casillas: %s" % str(frias)
	var faltan: Array = frias.filter(func(c: Vector2i) -> bool: return not c in marca)
	if marca.size() != frias.size() or not faltan.is_empty():
		return "Gelu no deja marcadas sus casillas: %s" % str(marca)
	if casillas_animadas != frias.size():
		return "Gelu no aplica el efecto de hielo de las piezas a cada casilla"
	return "bien" if quedan.is_empty() else "las casillas siguen heladas: %s" % str(quedan)


func prueba_la_pieza_helada_comparte_el_hielo_de_su_casilla() -> String:
	var esc: Node = _montar_clasico()
	var tab: TableroVista = esc.get_node("Tablero")
	var hielo: HieloVista = tab.hielo
	var c := Vector2i(2, 1)
	var p: Pieza = tab.combate.tablero.pieza_en(c)
	p.congelada = 2
	hielo._process(0.25)
	var casillas: Dictionary = hielo.get("_casillas")
	var efecto: ColorRect = casillas.get(c)
	var motivo: String = "bien"
	if efecto == null or (efecto.material as ShaderMaterial).shader != HieloVista.HIELO_PIEZA:
		motivo = "la pieza congelada no usa el hielo nuevo en su casilla"
	else:
		var vacia := c + Vector2i.DOWN
		hielo.helar_casilla(c)
		hielo.helar_casilla(vacia)
		if casillas.get(c) != efecto or hielo.get_child_count() != 2:
			motivo = "el hielo de zona duplica el efecto que ya cubre la pieza"
		hielo.deshelar_casilla(c)
		if casillas.get(c) != efecto:
			motivo = "la casilla se deshiela mientras su pieza sigue congelada"
		hielo.helar_casilla(c)
		p.congelada = 0
		hielo._process(0.01)
		if casillas.get(c) != efecto:
			motivo = "deshelar la pieza quita el efecto de zona que sigue activo"
		hielo.deshelar_casilla(c)
		if casillas.has(c):
			motivo = "la casilla sigue congelada cuando acaban los dos efectos"
	esc.free()
	return motivo


func prueba_las_bajas_por_efecto_tienen_su_propia_animacion() -> String:
	var esc: Node = _montar()
	var t := TableroEstado.new(8, 8)
	t.colocar(Vector2i(3, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(3, 0), "rey", Bando.NEGRAS)
	var envenenada := Vector2i(2, 4)
	var sangrante := Vector2i(5, 4)
	var empujada := Vector2i(0, 3)
	var propia := Vector2i(2, 6)
	var rival := Vector2i(5, 2)
	t.colocar(envenenada, "peon", Bando.BLANCAS).veneno = 1
	var v: Pieza = t.colocar(sangrante, "peon", Bando.NEGRAS)
	v.veneno = 1
	v.sangra = true
	t.colocar(empujada, "peon", Bando.NEGRAS)
	t.colocar(propia, "peon", Bando.BLANCAS)
	t.colocar(rival, "peon", Bando.NEGRAS)
	esc.nueva_partida(t)
	var c: Combate = esc.combate
	var vista: TableroVista = esc.tablero
	Habilidades.pasar_ronda(c)
	Habilidades.empujar_alrededor(c, Vector2i(1, 3), Bando.BLANCAS)
	c.economia.guardar_carta(Bando.BLANCAS, "sacrificio_estrategico")
	var sacrificio: bool = c.usar_carta(0, propia, rival)
	var motivo: String = "bien"
	var efectos := {
		envenenada: "Baja_veneno", sangrante: "Baja_sangrado", empujada: "Baja_caida",
		propia: "Baja_sacrificio", rival: "Baja_sacrificio",
	}
	for casilla: Vector2i in efectos:
		var centro: Vector2 = vista.origen(casilla) + Vector2.ONE * TableroVista.LADO * 0.5
		var nombre: String = efectos[casilla]
		var visible: bool = vista.capa_fx.get_children().any(func(n: Node) -> bool:
			return n is FxBaja and n.name.begins_with(nombre) and (n as Node2D).position == centro)
		if t.hay_pieza(casilla) or vista.sprite_en(casilla) != null or not visible:
			motivo = "falta %s en %s o queda una pieza en su casilla" % [nombre, casilla]
			break
	esc.free()
	return motivo if sacrificio else "no se pudo jugar el sacrificio"


# Al usar una carta, algo se ve en el tablero (aunque no cambie ninguna pieza).
func prueba_usar_una_carta_se_ve() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var tab: TableroVista = esc.get_node("Tablero")
	c.economia.guardar_carta(Bando.BLANCAS, "super_turno")
	var antes: int = tab.capa_fx.get_child_count()
	var usada: bool = c.usar_carta(0)
	var despues: int = tab.capa_fx.get_child_count()
	esc.free()
	return "bien" if usada and despues > antes else "usada %s, efectos %d -> %d" % [usada, antes, despues]


func prueba_la_moneda_muestra_las_dos_caras_que_resuelve_el_combate() -> String:
	var esc: Node = _montar()
	var vista: TableroVista = esc.get_node("Tablero")
	var vistas: Dictionary = {}
	var motivo: String = "bien"
	for semilla: int in 12:
		esc.call("nueva_partida")
		var c: Combate = esc.get("combate")
		c.azar.seed = semilla
		c.economia.guardar_carta(Bando.BLANCAS, "cara_o_cruz")
		c.usar_carta(0)
		var fx := vista.capa_fx.get_node_or_null("Sorteo_cara_o_cruz") as FxSorteoCarta
		var cara: bool = c.turno.bando == Bando.BLANCAS
		if fx == null or fx.resultado != (0 if cara else 1) or (cara and c.turno.extras != 2):
			motivo = "la moneda no coincide con el resultado del combate"
			break
		vistas[fx.resultado] = true
		if vistas.size() == 2:
			break
	esc.free()
	return motivo if motivo != "bien" or vistas.size() == 2 else "solo se ha probado una cara"


func prueba_cartas_de_azar_lanzan_su_animacion_propia() -> String:
	var esc: Node = _montar()
	var vista: TableroVista = esc.get_node("Tablero")
	var motivo: String = "bien"
	var casilla := Vector2i(1, 6)
	for id: String in ["dados_del_caos", "refuerzos_inesperados", "pocion_extrana", "ruleta_del_destino"]:
		var t := TableroEstado.new()
		t.colocar(Vector2i(4, 7), "rey", Bando.BLANCAS)
		t.colocar(Vector2i(4, 0), "rey", Bando.NEGRAS)
		t.colocar(casilla, "peon", Bando.BLANCAS)
		t.colocar(Vector2i(1, 1), "peon", Bando.NEGRAS)
		esc.call("nueva_partida", t)
		var c: Combate = esc.get("combate")
		c.azar.seed = 7
		c.economia.guardar_carta(Bando.BLANCAS, id)
		var objetivo: Vector2i = casilla if id == "pocion_extrana" else Vector2i(-1, -1)
		var usada: bool = c.usar_carta(0, objetivo)
		var fx := vista.capa_fx.get_node_or_null("Sorteo_" + id) as FxSorteoCarta
		if not usada or fx == null:
			motivo = "%s no enseña su tirada" % id
			break
		if id == "refuerzos_inesperados" and fx.resultado != t.casillas_de(Bando.BLANCAS).size() - 2:
			motivo = "el medidor no cuenta las piezas que han entrado"
			break
	esc.free()
	return motivo


func prueba_el_dado_asienta_la_cara_resultante_derecha() -> String:
	var caras: Array[Vector3] = FxDadoCaos.NORMALES
	for i: int in caras.size():
		var pose: Basis = FxDadoCaos._orientacion(1.0, i)
		var frontal: float = (pose * caras[i]).z
		if (pose * FxDadoCaos.ARRIBA[i]).y <= 0.0:
			return "la cara %d queda boca abajo" % i
		for otra: int in caras.size():
			if i != otra and (pose * caras[otra]).z >= frontal:
				return "la cara %d queda detrás de la %d" % [i, otra]
	return "bien"


# Lo que no cabe de un sobre va a la bandeja: se ve, no deja abrir otro y
# VENDER la vacia.
func prueba_la_bandeja_guarda_lo_que_no_cabe() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var eco: Economia = c.economia
	eco.oro[Bando.BLANCAS] = 300
	for i: int in Economia.HUECOS_CARTAS - 1:
		eco.guardar_carta(Bando.BLANCAS, "cura")
	c.tienda.sobres[0] = "stargazer"
	c.tienda.sobres[1] = "starter_pack"
	var tienda: PanelTienda = esc.get_node("HUD/Tienda")
	tienda.call("_comprar_sobre", 0)
	var bandeja: BandejaCartas = esc.get("bandeja")
	var vista: bool = bandeja.visible and eco.bandeja[Bando.BLANCAS].size() == 2
	tienda.call("_comprar_sobre", 1)
	var otro: bool = c.tienda.sobres[1] == ""
	bandeja.boton_vender().pressed.emit()
	var vacia: bool = eco.bandeja[Bando.BLANCAS].is_empty() and not bandeja.visible
	esc.free()
	if not vista or otro:
		return "se ve %s, abre otro %s" % [vista, otro]
	return "bien" if vacia else "VENDER no la vacia"


# Cada estado de una pieza lleva su placa, en orden.
func prueba_las_placas_de_estado() -> String:
	var p := Pieza.new("torre", Bando.BLANCAS)
	p.veneno = 2
	p.sangra = true
	p.congelada = 1
	var lista: Array = EstadosVista.de(p)
	return "bien" if lista == [["sangrado", 2], ["hielo", 1]] else "placas %s" % [lista]


# La boca de Tabula se queda el sprite de la que se come.
func prueba_la_boca_de_tabula_se_traga_la_pieza() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var vista: TableroVista = esc.get("tablero")
	var casilla := Vector2i(0, 3)
	c.tablero.colocar(casilla, "torre", Bando.NEGRAS)
	var sprite: Sprite2D = vista.sprite_en(casilla)
	c.gambit_salta.emit("tabula_come", Bando.BLANCAS, [casilla] as Array[Vector2i])
	c.tablero.capturar(casilla)
	var boca: Node = vista.gambits.get_node_or_null("Boca")
	var suya: bool = boca != null and boca.is_ancestor_of(sprite)
	var queda: bool = vista.sprite_en(casilla) != null
	esc.free()
	return "bien" if suya and not queda else "boca %s, sprite suyo %s, queda %s" % [boca != null, suya, queda]


# Lo que explota se lleva su sprite, hecho pedazos, y deja libre la casilla.
func prueba_la_explosion_parte_la_pieza() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var tab: TableroVista = esc.get_node("Tablero")
	var donde := Vector2i(3, 4)
	c.tablero.colocar(donde, "torre", Bando.NEGRAS)
	var suyo: Sprite2D = tab.sprite_en(donde)
	c.tablero.explotar(donde)
	var fx: FxExplosion = null
	for n: Node in tab.capa_fx.get_children():
		if n is FxExplosion:
			fx = n
	if fx == null or suyo.get_parent() != fx or tab.sprite_en(donde) != null or c.tablero.hay_pieza(donde):
		esc.free()
		return "la explosion no se lleva la pieza"
	fx._process(FxExplosion.FOGONAZO)
	var pedazos: Array[Node] = fx.find_children("*", "Polygon2D", false, false)
	if pedazos.size() != FxExplosion.SEMILLAS.size():
		esc.free()
		return "la pieza no se separa en fragmentos poligonales"
	var pedazo := pedazos[0] as FxExplosion.Pedazo
	var textura: bool = pedazo.texture == suyo.texture and pedazo.uv.size() == pedazo.polygon.size()
	fx._process(pedazo.vuelo * 0.45)
	var despega: bool = pedazo.position.y < pedazo.origen.lerp(pedazo.suelo, 0.45).y
	fx._process(pedazo.vuelo + FxExplosion.DERRAPE)
	var aterriza: bool = pedazo.position.is_equal_approx(pedazo.suelo + pedazo.deriva)
	fx._process(FxExplosion.VIDA)
	var se_borra: bool = fx.is_queued_for_deletion()
	esc.free()
	return "bien" if textura and despega and aterriza and se_borra else "los fragmentos no conservan su textura, vuelo o aterrizaje"


# Los efectos de cada bando, en la barra: los que acaban antes primero y al
# final la pasiva del rey, cada uno con lo que hace.
func prueba_los_efectos_salen_en_la_barra() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	c.reyes[Bando.NEGRAS] = "verdugo"
	c.tablero.poner_rey(Bando.NEGRAS, Catalogo.rey("verdugo"))
	c.poner_efecto(Bando.BLANCAS, "buen_regateador", 2)
	c.poner_efecto(Bando.BLANCAS, "carga_de_caballeria", 0)
	c.poner_efecto(Bando.NEGRAS, "campo_encantado", 3)
	var tuyas: Array[Dictionary] = EfectosActivos.de(c, Bando.BLANCAS, Bando.BLANCAS)
	var suyas: Array[Dictionary] = EfectosActivos.de(c, Bando.NEGRAS, Bando.BLANCAS)
	var barra: EfectosBarra = (esc.get("hud") as HudCombate).efectos
	(barra.get_node("Zona1") as Control).mouse_entered.emit()
	var lista: Control = barra.get_node("Lista")
	var filas: int = 0
	for n: Node in lista.find_children("*", "RichTextLabel", true, false):
		filas += 1
		if not String(TranslationServer.translate(suyas[0]["texto"])) in (n as RichTextLabel).text and filas == 1:
			filas = -99
	var se_ve: bool = lista.visible
	esc.free()
	if tuyas.size() != 2 or suyas.size() != 2:
		return "tuyos %d, del rival %d" % [tuyas.size(), suyas.size()]
	if tuyas[0]["nombre"] != TranslationServer.translate(Catalogo.carta("carga_de_caballeria").nombre):
		return "la primera es '%s'" % tuyas[0]["nombre"]
	if tuyas[1]["clase"] != "economia":
		return "el regateador es de '%s'" % tuyas[1]["clase"]
	if suyas[0]["texto"] != TranslationServer.translate("Tus piezas no pueden moverse en diagonal."):
		return "el campo encantado del rival dice '%s'" % suyas[0]["texto"]
	if suyas[1]["queda"] != "0/3":
		return "la cuenta del Verdugo es '%s'" % suyas[1]["queda"]
	return "bien" if se_ve and filas == 2 else "la lista no los ensena"


# Todo lo que puede quedarse activo dice lo que hace, de los dos lados.
func prueba_cada_efecto_se_explica() -> String:
	for id: String in EfectosActivos.CARTA:
		if Catalogo.carta(id) == null or (EfectosActivos.CARTA[id] as Array).size() != 2:
			return "%s no es una carta o le falta una cara" % id
	for id: String in Catalogo.todos("reyes"):
		var pasiva: String = Catalogo.rey(id).pasiva
		if pasiva != "" and not EfectosActivos.PASIVA_RIVAL.has(pasiva):
			return "la pasiva %s no se explica" % pasiva
	return "bien"


# ------------------------------------------------------------ arte (10b)

func prueba_el_marco_rodea_el_tablero() -> String:
	var esc: Node = _montar()
	var tab: TableroVista = esc.get_node("Tablero")
	var marco: MarcoTablero = esc.get("marco")
	var casillas := Rect2(tab.position, tab.tamano())
	var ok: bool = marco.casillas == casillas and Rect2(marco.position, marco.size).encloses(casillas) \
		and casillas == Disposicion.TABLERO
	esc.free()
	return "bien" if ok else "el marco no va alrededor del tablero (%s)" % casillas


func prueba_el_cajon_del_inventario() -> String:
	var esc: Node = _montar()
	var c: Combate = esc.get("combate")
	var inv: PanelInventario = esc.get("inventario")
	var motivo: String = "bien"
	if inv.abierto:
		motivo = "el cajon empieza abierto"
	else:
		inv.alternar()
		if not inv.abierto:
			motivo = "la pestana no abre el cajon"
		else:
			c.economia.oro[Bando.BLANCAS] = 100
			(esc.get_node("%Hueco0") as Button).pressed.emit()
			(esc.get_node("%Inv0") as Button).pressed.emit()
			if not inv.abierto or inv.seleccion != 0:
				motivo = "al elegir una pieza el cajon se pliega"
			var casillas: Rect2 = Disposicion.TABLERO
			if casillas.intersects((inv.get_node("Cajon") as Control).get_global_rect()):
				motivo = "el cajon abierto tapa casillas"
	esc.free()
	return motivo


func prueba_la_ficha_explica_lo_de_debajo_del_raton() -> String:
	var esc: Node = _montar_clasico()
	var tab: TableroVista = esc.get_node("Tablero")
	var ficha: FichaCombate = esc.get("ficha")
	var nombre: Label = ficha.get_node("Nombre")
	tab.encima.emit(Vector2i(0, 7))   # la torre blanca de la esquina
	var torre: String = nombre.text
	(esc.get("tienda") as PanelTienda).encima.emit("sobre", "starter_pack")
	var sobre: String = nombre.text
	(esc.get("gambits")[Bando.NEGRAS] as GambitsMesa).encima.emit("", false)
	var vacia: String = nombre.text
	esc.free()
	if torre != TranslationServer.translate(Catalogo.pieza("torre").nombre):
		return "sobre la torre la ficha dice '%s'" % torre
	if sobre != PanelTienda.nombre_sobre("starter_pack"):
		return "sobre el sobre la ficha dice '%s'" % sobre
	return "bien" if vacia == TranslationServer.translate("FICHA") else "sin nada debajo dice '%s'" % vacia


func prueba_la_rejilla_de_movimientos() -> String:
	var torre: Array = FichaCombate.patron("torre")
	if (torre[0] as Array).size() != 12 or not Vector2i(3, 0) in torre[0] or not (torre[1] as Array).is_empty():
		return "la torre mueve a %s y captura en %s" % [torre[0], torre[1]]
	var peon: Array = FichaCombate.patron("peon")
	var ok: bool = peon[0] == [Vector2i(3, 2)] and Vector2i(2, 2) in peon[1] and Vector2i(4, 2) in peon[1]
	if not ok:
		return "el peon mueve a %s y captura en %s" % [peon[0], peon[1]]
	# un rey, segun su clase: el de caballeria salta en L
	var rey: Array = FichaCombate.patron("rey", Catalogo.rey("caballeria"))
	ok = (rey[0] as Array).size() == 8 and Vector2i(4, 1) in rey[0] and not Vector2i(3, 2) in rey[0]
	return "bien" if ok else "el rey de caballeria mueve a %s" % [rey[0]]


func prueba_los_huecos_de_gambits_eligen_en_la_partida_libre() -> String:
	var esc: Node = _montar()
	var mesa: GambitsMesa = esc.get("gambits")[Bando.BLANCAS]
	var antes: Array = CombateEscena.gambits_jugador.duplicate()
	var id: String = Gambits.IMPLEMENTADOS[0]
	mesa.elegido.emit(0, id)
	var c: Combate = esc.get("combate")
	var lleva: Texture2D = (mesa.get_node("Hueco1/Moneda") as TextureRect).texture
	var ok: bool = mesa.elegible and lleva == Arte.gambit_hueco(id) and lleva != null and c != null
	esc.free()
	CombateEscena.gambits_jugador = antes
	return "bien" if ok else "el hueco no lleva la moneda del gambit elegido"


# Todas las piezas caben en su casilla: apoyan en el suelo y no asoman por
# arriba ni por los lados. Las que ya cabian siguen a su tamano.
func prueba_las_piezas_caben_en_su_casilla() -> String:
	var rutas: Array[String] = []
	for dir: String in ["res://assets/arte/piezas/", "res://assets/arte/piezas/reyes/"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".png"):
				rutas.append(dir + f)
	if rutas.size() < 40:
		return "solo hay %d dibujos de piezas" % rutas.size()
	var lado: float = TableroVista.LADO
	for ruta: String in rutas:
		var tex: Texture2D = load(ruta)
		var parte: Rect2 = TableroVista.parte_visible(tex)
		var e: float = TableroVista.escala_para(parte.size)
		var arriba: float = lado - TableroVista.SUELO - parte.size.y * e
		var izquierda: float = lado / 2.0 + (parte.position.x - tex.get_width() / 2.0) * e
		var derecha: float = lado / 2.0 + (parte.end.x - tex.get_width() / 2.0) * e
		if arriba < TableroVista.TECHO - 0.01 or izquierda < 0.0 or derecha > lado:
			return "%s se sale de la casilla (arriba %.1f, de %.1f a %.1f)" % [ruta.get_file(), arriba, izquierda, derecha]
	var peon: float = TableroVista.escala_para(TableroVista.parte_visible(load("res://assets/arte/piezas/peon_blancas.png")).size)
	var rey: float = TableroVista.escala_para(TableroVista.parte_visible(load("res://assets/arte/piezas/rey_blancas.png")).size)
	if not is_equal_approx(peon, TableroVista.ESCALA_PIEZA):
		return "el peon ha cambiado de tamano (%.3f)" % peon
	return "bien" if rey < TableroVista.ESCALA_PIEZA else "el rey no se ha encogido"


func prueba_el_rey_no_asoma_de_su_casilla() -> String:
	var esc: Node = _montar_clasico()
	var tab: TableroVista = esc.get_node("Tablero")
	var motivo: String = "bien"
	for c: Vector2i in [Vector2i(4, 7), Vector2i(4, 0)]:
		var s: Sprite2D = tab.sprite_en(c)
		var parte: Rect2 = TableroVista.parte_visible(s.texture)
		var arriba: float = s.position.y + (s.offset.y - s.texture.get_height() / 2.0 + parte.position.y) * s.scale.y
		var abajo: float = s.position.y + (s.offset.y - s.texture.get_height() / 2.0 + parte.end.y) * s.scale.y
		if arriba < tab.origen(c).y or abajo > tab.origen(c).y + TableroVista.LADO:
			motivo = "el rey de %s va de %.1f a %.1f y su casilla empieza en %.1f" % [c, arriba, abajo, tab.origen(c).y]
	esc.free()
	return motivo


# Coronar en arconte (mas alto que el peon) lo encoge para que quepa.
func prueba_al_coronar_la_pieza_cabe() -> String:
	var esc: Node = _montar_clasico()
	var tab: TableroVista = esc.get_node("Tablero")
	var c: Combate = esc.get("combate")
	var casilla := Vector2i(0, 6)
	var p: Pieza = c.tablero.pieza_en(casilla)
	p.tipo = "arconte"
	c.coronada.emit(casilla, p)
	var s: Sprite2D = tab.sprite_en(casilla)
	var quiere: float = TableroVista.escala_para(TableroVista.parte_visible(s.texture).size)
	var ok: bool = s.texture.resource_path.get_file() == "arconte_blancas.png" and is_equal_approx(s.scale.x, quiere) \
		and quiere < TableroVista.ESCALA_PIEZA
	var escala: float = s.scale.x
	esc.free()
	return "bien" if ok else "el arconte coronado tiene escala %.3f (quiere %.3f)" % [escala, quiere]


func prueba_la_bomba_va_atada_a_su_pieza() -> String:
	var esc: Node = _montar_clasico()
	var tab: TableroVista = esc.get("tablero")
	var c: Combate = esc.get("combate")
	c.tablero.pieza_en(Vector2i(0, 7)).bomba = 2
	c.estado_cambiado.emit()
	var placas: Array = EstadosVista.de(c.tablero.pieza_en(Vector2i(0, 7)))
	var bien: bool = tab.bombas != null and placas.is_empty()
	esc.free()
	return "bien" if bien else "la bomba sigue siendo una placa: %s" % [placas]


func prueba_la_ficha_del_lobo_segun_la_manada() -> String:
	var esc: Node = _montar()
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(4, 0), "rey", Bando.NEGRAS)
	t.colocar(Vector2i(0, 7), "lobo", Bando.BLANCAS)
	esc.call("nueva_partida", t)
	var tab: TableroVista = esc.get("tablero")
	var texto: Label = (esc.get("ficha") as FichaCombate).get_node("Descripcion")
	var vistos: Array[String] = []
	for i: int in FichaCombate.LOBO.size():
		if i > 0:
			t.colocar(Vector2i(i, 7), "lobo", Bando.BLANCAS)
		tab.encima.emit(Vector2i(0, 7))
		vistos.append(texto.text)
	esc.free()
	for i: int in vistos.size():
		if not vistos[i].begins_with(FichaCombate.LOBO[i]):
			return "con %d lobos la ficha dice '%s'" % [i + 1, vistos[i]]
	return "bien"
