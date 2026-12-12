extends Node2D

# =========================================================
#  La escena de combate: monta un Combate, lo enseña con TableroVista y
#  HudCombate y traduce lo que pasa en mensajes.
#
#  Se empieza con los reyes solos: lo demas se compra en la tienda (derecha)
#  y se despliega desde el inventario (izquierda) junto al rey.
#
#  EL RIVAL: las negras las juega IARival (src/core/ia_rival.gd), con pausas
#  para que se vea lo que hace. Con rival_al_azar = false no juega nadie por
#  ellas: se juega a dos con el raton, util para probar reglas a mano.
#
#  LOS REYES: arriba, sobre el tablero, se elige tu rey y el del
#  rival; cambiarlo empieza otra partida. Hasta que haya menus (fase 8) es la
#  forma de probarlos. La eleccion dura mientras el juego esta abierto.
# =========================================================

static var rey_jugador: String = "estandar"
static var rey_rival: String = "estandar"

@export var rival_al_azar: bool = true
@export var pausa_rival: float = 0.45
@export var dificultad: IARival.Dificultad = IARival.Dificultad.NORMAL

var combate: Combate
var ia: IARival
var elige_rey: OptionButton
var elige_rival: OptionButton
var cartas: PanelCartas
var carta_grande: CartaGrande

@onready var tablero: TableroVista = $Tablero
@onready var hud: HudCombate = $HUD
@onready var tienda: PanelTienda = $HUD/Tienda
@onready var inventario: PanelInventario = $HUD/Panel/Margen/Columna/Inventario


func _ready() -> void:
	hud.fin_turno_pulsado.connect(_fin_turno)
	hud.otra_partida_pulsada.connect(nueva_partida)
	inventario.elegido.connect(_al_elegir_inventario)
	inventario.aviso.connect(func(t: String) -> void: hud.mensaje(t))
	tienda.aviso.connect(func(t: String) -> void: hud.mensaje(t))
	tablero.despliegue_cancelado.connect(func() -> void: inventario.soltar())
	_montar_selector()
	_montar_cartas()
	nueva_partida()


# Las cartas: el panel va debajo del inventario y la carta grande
# encima del tablero.
func _montar_cartas() -> void:
	cartas = PanelCartas.new()
	cartas.name = "Cartas"
	var columna: Node = inventario.get_parent()
	columna.add_child(cartas)
	columna.move_child(cartas, inventario.get_index() + 1)
	carta_grande = CartaGrande.new()
	carta_grande.name = "CartaGrande"
	hud.add_child(carta_grande)
	hud.move_child(carta_grande, hud.get_node("Mensaje").get_index())
	cartas.elegida.connect(func(i: int) -> void:
		inventario.soltar()
		tablero.preparar_carta(-1)
		carta_grande.mostrar(combate, cartas.bando, i))
	carta_grande.usar.connect(_usar_carta)
	carta_grande.vender.connect(func(i: int) -> void:
		if combate.turno.bando == cartas.bando:
			combate.economia.vender_carta(cartas.bando, i)
		carta_grande.cerrar_carta())
	tablero.carta_cancelada.connect(func() -> void: cartas.refrescar())
	tablero.carta_pide_segundo.connect(func() -> void:
		var id2: String = combate.economia.cartas[combate.turno.bando][tablero.carta]
		hud.mensaje("ELIGE A DÓNDE VA" if id2 == "ojo_del_vidente" else "ELIGE LA SEGUNDA PIEZA", 0.9))


func _usar_carta(i: int) -> void:
	if combate.turno.bando != cartas.bando:
		return
	var motivo: String = combate.puede_usar_carta(i)
	if motivo != "":
		hud.mensaje(motivo)
		return
	carta_grande.cerrar_carta()
	var id: String = combate.economia.cartas[combate.turno.bando][i]
	if Cartas.pide_objetivo(id):
		tablero.preparar_carta(i)
		hud.mensaje("ELIGE UNA CASILLA" if Cartas.OBJETIVO[id] == "vacia" else "ELIGE UNA PIEZA", 0.9)
	else:
		combate.usar_carta(i)


# Los reyes, por nivel y luego por nombre.
static func ids_de_reyes() -> Array[String]:
	var ids: Array[String] = []
	for id: String in Catalogo.todos("reyes"):
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ra: ReyDef = Catalogo.rey(a)
		var rb: ReyDef = Catalogo.rey(b)
		if ra.nivel != rb.nivel:
			return ra.nivel < rb.nivel
		return ra.nombre < rb.nombre)
	return ids


func _montar_selector() -> void:
	var fila := HBoxContainer.new()
	fila.name = "Reyes"
	fila.position = Vector2(344, 14)
	fila.add_theme_constant_override("separation", 10)
	hud.add_child(fila)
	elige_rey = _opcion_rey(fila, "TU REY", rey_jugador)
	elige_rival = _opcion_rey(fila, "RIVAL", rey_rival)
	elige_rey.item_selected.connect(func(i: int) -> void:
		rey_jugador = elige_rey.get_item_metadata(i)
		nueva_partida())
	elige_rival.item_selected.connect(func(i: int) -> void:
		rey_rival = elige_rival.get_item_metadata(i)
		nueva_partida())


func _opcion_rey(fila: HBoxContainer, titulo: String, actual: String) -> OptionButton:
	var l := Label.new()
	l.text = titulo
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	fila.add_child(l)
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(190, 0)
	o.focus_mode = Control.FOCUS_NONE
	for id: String in ids_de_reyes():
		var def: ReyDef = Catalogo.rey(id)
		o.add_item(def.nombre)
		var i: int = o.item_count - 1
		o.set_item_metadata(i, id)
		o.set_item_tooltip(i, "%s\n%s" % [tr(def.movimiento_txt), tr(def.pasiva_txt)])
		if id == actual:
			o.select(i)
	fila.add_child(o)
	return o


# Elige un rey por su id (lo mismo que tocar el desplegable).
func elegir_rey(bando: String, id: String) -> void:
	if bando == Bando.BLANCAS:
		rey_jugador = id
	else:
		rey_rival = id
	nueva_partida()


func nueva_partida(montaje: TableroEstado = null) -> void:
	var humanos: Array[String] = [Bando.BLANCAS]
	if not rival_al_azar:
		humanos.append(Bando.NEGRAS)
	combate = Combate.new(montaje if montaje != null else Montajes.inicio())
	ia = IARival.new(dificultad)
	ia.preparar(combate)
	combate.poner_rey(Bando.BLANCAS, rey_jugador)
	# el rival estandar se queda con el oro de la dificultad; un jefe, con el suyo
	combate.poner_rey(Bando.NEGRAS, rey_rival, rey_rival != "estandar")
	for o: OptionButton in [elige_rey, elige_rival]:
		if o != null:
			for i: int in o.item_count:
				if o.get_item_metadata(i) == (rey_jugador if o == elige_rey else rey_rival):
					o.select(i)
	tablero.bandos_humanos = humanos
	hud.bandos_humanos = humanos
	tablero.montar(combate)
	hud.montar(combate)
	tienda.montar(combate)
	inventario.montar(combate)
	if cartas != null:
		cartas.montar(combate)
		carta_grande.cerrar_carta()
	combate.sobre_abierto.connect(_al_abrir_sobre)
	combate.turno_cambiado.connect(func(_n: int, _b: String) -> void:
		if carta_grande != null:
			carta_grande.cerrar_carta())
	combate.carta_usada.connect(func(_b: String, _id: String) -> void: hud.refrescar())
	combate.turno_cambiado.connect(_al_cambiar_turno)
	combate.jugada_hecha.connect(_al_jugar)
	combate.coronada.connect(func(_c: Vector2i, _p: Pieza) -> void: hud.mensaje("PEÓN CORONADO"))
	combate.ahogado.connect(_al_ahogarse)
	combate.terminado.connect(_al_terminar)
	combate.tormenta.aviso.connect(func(_a: int) -> void: hud.mensaje("LA TORMENTA AVANZA"))
	combate.tormenta.anillo_caido.connect(func(_a: int, _cs: Array[Vector2i]) -> void: hud.mensaje("EL TABLERO SE CIERRA"))
	combate.desplegada.connect(func(_c: Vector2i, _p: Pieza) -> void: hud.refrescar())
	combate.aviso.connect(func(texto: String, _b: String) -> void: hud.mensaje(texto))
	combate.accion_hecha.connect(func(_d: Vector2i, _o: Vector2i, _t: String) -> void: hud.refrescar())
	# Centrado entre el panel de la izquierda y la tienda
	var vista: Vector2 = get_viewport_rect().size
	var centro := Vector2(586, vista.y / 2.0)
	tablero.position = (centro - tablero.tamano() / 2.0).round()
	combate.empezar()
	var def: ReyDef = Catalogo.rey(rey_jugador)
	if def != null and rey_jugador != "estandar":
		hud.mensaje("%s\n%s" % [tr(def.nombre), tr(def.pasiva_txt)], 2.5)


func _al_elegir_inventario(indice: int) -> void:
	if indice >= 0 and carta_grande != null:
		tablero.preparar_carta(-1)
		carta_grande.cerrar_carta()
	tablero.preparar_despliegue(indice)
	if indice >= 0 and tablero.casillas_despliegue().is_empty() and combate.economia.puede_desplegar_mas(combate.turno.bando):
		hud.mensaje("NO HAY SITIO PARA DESPLEGAR")
	elif indice >= 0 and not tablero.casillas_despliegue().is_empty():
		hud.mensaje("ELIGE UNA CASILLA JUNTO A TU REY", 0.8)


func _fin_turno() -> void:
	if combate.turno.bando in tablero.bandos_humanos:
		combate.terminar_turno()


func _al_jugar(_desde: Vector2i, hasta: Vector2i, _comida: Pieza) -> void:
	if combate.acabado:
		return
	var p: Pieza = combate.tablero.pieza_en(hasta)
	if p == null or not Movimientos.en_jaque(combate.tablero, Bando.contrario(p.bando)):
		return
	# La senal llega antes de que Combate cierre el turno por el jaque.
	if p.bando in combate.jaque_cierra_turno_de and p.bando in tablero.bandos_humanos:
		hud.mensaje("JAQUE: TERMINA TU TURNO")
	else:
		hud.mensaje("JAQUE")


func _al_cambiar_turno(_n: int, bando: String) -> void:
	if rival_al_azar and not bando in tablero.bandos_humanos and not combate.acabado:
		_mover_rival()


func _al_ahogarse(bando: String) -> void:
	if bando in tablero.bandos_humanos:
		hud.mensaje("AHOGADO\nNO PUEDES MOVER: PASA EL TURNO", 2.0)
	else:
		hud.mensaje("AHOGADO\nEL RIVAL NO PUEDE MOVER", 1.5)


func _mover_rival() -> void:
	var este: Combate = combate
	if not await _esperar(este):
		return
	ia.comprar(este)
	ia.comprar_sobre(este)
	if ia.desplegar(este) > 0 and not await _esperar(este):
		return
	if ia.usar_cartas(este) > 0 and not await _esperar(este):
		return
	while not este.acabado and not este.turno.bando in tablero.bandos_humanos:
		if not await _esperar(este):
			return
		var j: Array = ia.elegir_jugada(este)
		if j.is_empty() or not IARival.hacer(este, j):
			if este.cadena != Vector2i(-1, -1):
				este.terminar_cadena()
			else:
				este.terminar_turno()


# Pausa para que se vea al rival. false si mientras tanto se acabo la
# partida o se empezo otra.
func _esperar(este: Combate) -> bool:
	await get_tree().create_timer(pausa_rival).timeout
	return este == combate and not este.acabado


func _al_terminar(ganador: String, motivo: String) -> void:
	var titulo: String
	if ganador == "":
		titulo = tr("TABLAS")
	elif rival_al_azar:
		titulo = tr("HAS GANADO") if ganador in tablero.bandos_humanos else tr("HAS PERDIDO")
	else:
		titulo = tr("GANAN LAS BLANCAS") if ganador == Bando.BLANCAS else tr("GANAN LAS NEGRAS")
	var sub: String = ""
	match motivo:
		Combate.MOTIVO_MATE:
			sub = tr("JAQUE MATE")
		Combate.MOTIVO_TORMENTA:
			sub = tr("LA TORMENTA SE LO HA LLEVADO")
	hud.final(titulo + ("\n" + sub if sub != "" else ""))


func _al_abrir_sobre(bando: String, ids: Array[String]) -> void:
	if not bando in tablero.bandos_humanos:
		return
	var nombres: Array[String] = []
	for id: String in ids:
		nombres.append(tr(Catalogo.carta(id).nombre).to_upper())
	hud.mensaje(tr("SOBRE:") + "\n" + "\n".join(nombres), 2.2)
