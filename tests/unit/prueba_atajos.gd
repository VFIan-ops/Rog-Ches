extends RefCounted

# Los atajos de teclado del combate (AtajosCombate), sus teclas en Ajustes,
# las teclas dibujadas y la pantalla de CONTROLES. La escena se monta de
# verdad, sin rival (se juega a dos); cada prueba deja las teclas como
# estaban.

const ESCENA := preload("res://src/combate/combate.tscn")
const B := Bando.BLANCAS


func _montar() -> CombateEscena:
	var esc: CombateEscena = ESCENA.instantiate()
	esc.rival_al_azar = false
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	return esc


func _atajos(esc: CombateEscena) -> AtajosCombate:
	return esc.get_node("Atajos") as AtajosCombate


func _acabar(esc: Node, motivo: String) -> String:
	esc.free()
	Ajustes.restablecer_teclas()
	return motivo


func prueba_espacio_pasa_el_turno() -> String:
	var esc := _montar()
	_atajos(esc).atender(KEY_SPACE)
	return _acabar(esc, "bien" if esc.combate.turno.bando == Bando.NEGRAS else "ESPACIO no ha pasado el turno")


func prueba_pasar_turno_cancela_carta_pendiente() -> String:
	var esc := _montar()
	esc.combate.economia.guardar_carta(B, "pieza_clave")
	esc.tablero.preparar_carta(0)
	_atajos(esc).atender(KEY_SPACE)
	var limpia := esc.tablero.carta == -1 and esc.tablero.objetivos_carta().is_empty()
	return _acabar(esc, "bien" if limpia else "Quedó una carta apuntando en el turno rival")


func prueba_trueque_suelta_pieza_y_anima_recompensa() -> String:
	var esc := _montar()
	var c := esc.combate
	c.economia.guardar(B, "caballo")
	_atajos(esc).atender(KEY_1)
	if esc.tablero.despliegue != 0:
		return _acabar(esc, "No se seleccionó el caballo")
	c.tienda.mercado = true
	c.tienda.trueque = {"recibes": "reina", "entregas": "caballo", "cuantas": 1}
	esc.tienda._tapado = false
	esc.tienda._cambiar_en_mercado()
	var libre := esc.inventario.seleccion == -1 and esc.tablero.despliegue == -1
	var recibida := "reina" in c.economia.items(B) and esc.hud.has_node("PiezaComprada")
	return _acabar(esc, "bien" if libre and recibida else "Trueque sin animación o con selección obsoleta")


func prueba_sobre_bloquea_atajos_del_tablero() -> String:
	var esc := _montar()
	esc._montar_apertura()
	var usado := _atajos(esc).atender(KEY_SPACE) or _atajos(esc).atender(KEY_R)
	return _acabar(esc, "bien" if not usado and esc.combate.turno.bando == B else "Atajo detrás del sobre")


func prueba_vender_carta_limpia_objetivo() -> String:
	var esc := _montar()
	esc.combate.economia.guardar_carta(B, "pieza_clave")
	esc.tablero.preparar_carta(0)
	var vendida := esc.vender_carta(0)
	return _acabar(esc, "bien" if vendida and esc.tablero.carta == -1 else "Objetivo activo tras vender")


func prueba_sonidos_de_inventario_misiones_y_turno() -> String:
	var esc := _montar()
	Sonido.pedidos.clear()
	_atajos(esc).atender(KEY_TAB)
	_atajos(esc).atender(KEY_TAB)
	esc.hud.misiones.fijar()
	esc.hud.misiones.fijar()
	_atajos(esc).atender(KEY_SPACE)
	var suenan := Sonido.pedidos.slice(0, 5) == ["boton", "pestana", "boton", "volver", "boton"]
	return _acabar(esc, "bien" if suenan else "Sonidos de la interfaz: %s" % [Sonido.pedidos])


func prueba_r_cambia_la_tienda() -> String:
	var esc := _montar()
	var antes: int = esc.combate.economia.oro[B]
	var hecho: bool = _atajos(esc).atender(KEY_R)
	var despues: int = esc.combate.economia.oro[B]
	return _acabar(esc, "bien" if hecho and despues < antes else "R no ha cambiado la tienda (oro %d -> %d)" % [antes, despues])


func prueba_tab_abre_y_cambia_de_pestana() -> String:
	var esc := _montar()
	var inv: PanelInventario = esc.inventario
	var at := _atajos(esc)
	at.atender(KEY_TAB)
	if not inv.abierto or inv.pestana != "piezas":
		return _acabar(esc, "TAB no abre el inventario")
	at.atender(KEY_TAB)
	if inv.pestana != "cartas":
		return _acabar(esc, "TAB no pasa a las cartas")
	at.atender(KEY_TAB)
	return _acabar(esc, "bien" if inv.pestana == "piezas" and inv.abierto else "TAB no vuelve a las piezas")


func prueba_un_numero_elige_su_hueco() -> String:
	var esc := _montar()
	esc.combate.economia.guardar(B, "caballo")
	esc.combate.economia.guardar(B, "alfil")
	_atajos(esc).atender(KEY_2)
	if esc.inventario.seleccion != 1 or esc.tablero.despliegue != 1:
		return _acabar(esc, "el 2 no elige el segundo hueco (%d)" % esc.inventario.seleccion)
	# un hueco vacio no hace nada
	return _acabar(esc, "bien" if not _atajos(esc).atender(KEY_5) else "el 5 hace algo sin pieza")


func prueba_el_numero_vale_por_su_sitio_en_el_teclado() -> String:
	var esc := _montar()
	esc.combate.economia.guardar(B, "caballo")
	# un teclado frances: la tecla del 1 dice '&'
	var hecho: bool = _atajos(esc).atender(KEY_AMPERSAND, KEY_1)
	return _acabar(esc, "bien" if hecho and esc.inventario.seleccion == 0 else "la tecla del 1 no vale en otro teclado")


func prueba_en_las_cartas_el_numero_abre_la_carta() -> String:
	var esc := _montar()
	esc.combate.economia.guardar_carta(B, "peon_rapido")
	esc.inventario.ver("cartas")
	_atajos(esc).atender(KEY_1)
	return _acabar(esc, "bien" if esc.carta_grande.visible and esc.carta_grande.indice == 0 else "el 1 no abre la carta")


func prueba_a_usa_la_carta_abierta() -> String:
	var esc := _montar()
	var eco: Economia = esc.combate.economia
	eco.guardar_carta(B, "peon_rapido")
	var at := _atajos(esc)
	if at.atender(KEY_A):
		return _acabar(esc, "A hace algo sin carta abierta")
	esc.inventario.ver("cartas")
	at.atender(KEY_1)
	at.atender(KEY_A)
	return _acabar(esc, "bien" if (eco.cartas[B] as Array).is_empty() and not esc.carta_grande.visible else "A no ha usado la carta")


func prueba_s_vende_la_pieza_elegida() -> String:
	var esc := _montar()
	var eco: Economia = esc.combate.economia
	eco.guardar(B, "caballo")
	var antes: int = eco.oro[B]
	var at := _atajos(esc)
	at.atender(KEY_1)
	at.atender(KEY_S)
	return _acabar(esc, "bien" if eco.items(B).is_empty() and eco.oro[B] > antes else "S no ha vendido la pieza elegida")


func prueba_s_vende_la_carta_abierta() -> String:
	var esc := _montar()
	var eco: Economia = esc.combate.economia
	eco.guardar_carta(B, "peon_rapido")
	var antes: int = eco.oro[B]
	esc.inventario.ver("cartas")
	var at := _atajos(esc)
	at.atender(KEY_1)
	at.atender(KEY_S)
	return _acabar(esc, "bien" if (eco.cartas[B] as Array).is_empty() and eco.oro[B] > antes else "S no ha vendido la carta")


func prueba_d_cierra_la_carta_abierta() -> String:
	var esc := _montar()
	esc.combate.economia.guardar_carta(B, "peon_rapido")
	esc.inventario.ver("cartas")
	var at := _atajos(esc)
	at.atender(KEY_1)
	var abierta: bool = esc.carta_grande.visible
	at.atender(KEY_D)
	var ok: bool = abierta and not esc.carta_grande.visible and (esc.combate.economia.cartas[B] as Array).size() == 1
	return _acabar(esc, "bien" if ok else "D no ha cerrado la carta (abierta: %s)" % abierta)


func prueba_nada_con_una_guia_ni_al_acabar() -> String:
	var esc := _montar()
	var at := _atajos(esc)
	var guia := Guia.new("combate")
	esc.add_child(guia)
	if at.atender(KEY_SPACE) or esc.combate.turno.bando != B:
		guia.free()
		return _acabar(esc, "con la guia abierta se pasa el turno")
	guia.free()
	esc.combate.acabado = true
	return _acabar(esc, "bien" if not at.atender(KEY_SPACE) else "con el combate acabado se pasa el turno")


func prueba_cambiar_una_tecla_y_restaurar() -> String:
	var esc := _montar()
	var at := _atajos(esc)
	if not Ajustes.asignar_tecla("pasar_turno", KEY_P):
		return _acabar(esc, "no deja poner la P")
	if at.atender(KEY_SPACE):
		return _acabar(esc, "ESPACIO sigue pasando el turno")
	at.atender(KEY_P)
	if esc.combate.turno.bando != Bando.NEGRAS:
		return _acabar(esc, "la P no pasa el turno")
	# la R ya era de cambiar la tienda: se intercambian
	Ajustes.asignar_tecla("pasar_turno", KEY_R)
	if Ajustes.tecla("cambiar_tienda") != KEY_P or Ajustes.atajo_de(KEY_R) != "pasar_turno":
		return _acabar(esc, "no se intercambian (tienda: %s)" % Ajustes.nombre_tecla("cambiar_tienda"))
	if Ajustes.asignar_tecla("usar", KEY_ESCAPE):
		return _acabar(esc, "deja coger Esc")
	Ajustes.restablecer_teclas()
	return _acabar(esc, "bien" if Ajustes.tecla("pasar_turno") == KEY_SPACE and Ajustes.tecla("cambiar_tienda") == KEY_R else "no se restauran")


func prueba_las_teclas_se_ven_y_cambian() -> String:
	var esc := _montar()
	var tecla: Tecla = esc.hud.boton_pasar().get_node("Tecla")
	if not tecla.es_espacio() or tecla.texto != "ESPACIO":
		return _acabar(esc, "PASAR TURNO no lleva el ESPACIO (%s)" % tecla.texto)
	Ajustes.asignar_tecla("pasar_turno", KEY_P)
	if tecla.texto != "P" or tecla.es_espacio():
		return _acabar(esc, "la tecla dibujada no cambia (%s)" % tecla.texto)
	var otras: Array = [
		esc.tienda.boton_cambiar(), esc.inventario.boton_vender(),
		esc.carta_grande.boton_usar(), esc.carta_grande.boton_vender(),
		esc.inventario.huecos_de("piezas")[0], esc.inventario.huecos_de("cartas")[5],
	]
	for b: Control in otras:
		if b.get_node_or_null("Tecla") == null:
			return _acabar(esc, "%s no lleva su tecla" % b.name)
	var tecla_misiones: Tecla = esc.hud.misiones.get_node_or_null("Tecla")
	if tecla_misiones == null or tecla_misiones.texto != "M":
		return _acabar(esc, "Misiones no muestra su tecla")
	Ajustes.asignar_tecla("misiones", KEY_J)
	if tecla_misiones.texto != "J" or not _atajos(esc).atender(KEY_J) or not esc.hud.misiones.abierto():
		return _acabar(esc, "Misiones no refleja o no usa la nueva tecla")
	var sexta: Tecla = esc.inventario.huecos_de("cartas")[5].get_node("Tecla")
	return _acabar(esc, "bien" if sexta.texto == "6" else "el sexto hueco dice %s" % sexta.texto)


func prueba_las_teclas_se_guardan() -> String:
	Ajustes.asignar_tecla("usar", KEY_U)
	Ajustes.teclas = Ajustes.ATAJOS.duplicate()
	Ajustes.cargar(Ajustes.ruta)
	var ok: bool = Ajustes.tecla("usar") == KEY_U and Ajustes.tecla("vender") == KEY_S
	Ajustes.restablecer_teclas()
	return "bien" if ok else "no se ha guardado la U de usar"


func prueba_controles_cambia_una_tecla() -> String:
	var raiz: Window = (Engine.get_main_loop() as SceneTree).root
	var opciones := PanelOpciones.new()
	raiz.add_child(opciones)
	(opciones.find_child("Controles", true, false) as Button).pressed.emit()
	var panel: PanelControles = null
	for n: Node in opciones.get_children():
		if n is PanelControles:
			panel = n
	if panel == null:
		opciones.free()
		return "VER Y CAMBIAR no abre CONTROLES"
	(panel.find_child("Tecla_usar", true, false) as Button).pressed.emit()
	if panel.esperando != "usar":
		opciones.free()
		return "la placa no espera la tecla"
	panel.pulsar_tecla(KEY_U)
	var ok: bool = Ajustes.tecla("usar") == KEY_U and panel.esperando == ""
	var placa: Button = panel.find_child("Tecla_usar", true, false)
	var texto: String = placa.text if placa != null else ""
	opciones.free()
	Ajustes.restablecer_teclas()
	if not ok:
		return "CONTROLES no cambia la tecla"
	return "bien" if texto == "U" else "la placa dice %s" % texto
