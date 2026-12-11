extends RefCounted

# La escena montada de verdad (sin esperar fotogramas: lo que se comprueba
# pasa al momento). El rival al azar se apaga para que no juegue solo.

const ESCENA := preload("res://src/combate/combate.tscn")


func _montar() -> Node:
	var esc: Node = ESCENA.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	return esc


func prueba_salen_las_32_piezas() -> String:
	var esc: Node = _montar()
	var tab: TableroVista = esc.get_node("Tablero")
	var n: int = tab.get_node("Piezas").get_child_count()
	esc.free()
	return "bien" if n == 32 else "hay %d sprites de pieza" % n


func prueba_clic_selecciona_y_mueve() -> String:
	var esc: Node = _montar()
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
	var esc: Node = _montar()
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
	esc.free()
	if bando != Bando.NEGRAS:
		return "el boton no ha pasado el turno"
	return "bien" if quien == "TURNO DE LAS NEGRAS" else "el panel dice '%s'" % quien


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
