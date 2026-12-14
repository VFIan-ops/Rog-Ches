class_name CombateEscena
extends Node2D

# =========================================================
#  La escena de combate: monta un Combate, lo ensena con TableroVista y
#  HudCombate y traduce lo que pasa en mensajes.
#
#  Se empieza con los reyes solos: lo demas se compra en la tienda (derecha)
#  y se despliega desde el inventario (izquierda) junto al rey.
#
#  EL RIVAL: las negras las juega IARival (src/core/ia_rival.gd), con pausas
#  para que se vea lo que hace. Con rival_al_azar = false no juega nadie por
#  ellas: se juega a dos con el raton, util para probar reglas a mano.
#
#  LOS REYES: en la partida libre, arriba, sobre el tablero, se elige tu rey
#  y el del rival; cambiarlo empieza otra partida. Es la forma de probarlos.
#  La eleccion dura mientras el juego esta abierto.
#
#  EN LA RUN: si hay una run con rival elegido (EstadoRun.actual),
#  los reyes, los gambits y la dificultad salen de ahi y no hay
#  desplegables: arriba se dice contra quien juegas. Al acabar, el resultado
#  va a la run y el boton lleva de vuelta a la Encrucijada (o repite, con
#  tablas). Fuera de la run es la partida libre de siempre.
#
#  PAUSA: Esc para la partida (SEGUIR, OPCIONES, SALIR AL MENU).
#  Salir de un combate de la run lo deja a medias: se repite al volver.
#
#  SONIDO: _conectar_sonidos() pide a Sonido lo que pasa en el
#  combate (mover, capturar, desplegar por rareza, coronar, cartas, sobres,
#  jaque dado o recibido, tormenta, meteorito); los avisos suenan a error.
#  MUSICA: "combate" ("jefe" contra un jefe); cuando avisa la
#  tormenta pasa a "tormenta" (el jefe sigue con la suya). Al acabar, la
#  cortinilla de victoria (y luego "victoria") o la de derrota.
#
#  TUTORIAL: con modo_tutorial no hay desplegables, los dos reyes
#  son el estandar, sin gambits, y el rival no hace nada (pasa el turno).
#  La escena del tutorial (src/menus/tutorial.gd) pone cada leccion con
#  nueva_partida(montaje) y mira si se ha cumplido; aqui no sale el cartel
#  del final.
# =========================================================

const ENCRUCIJADA := "res://src/run/encrucijada.tscn"
const MENU := "res://src/menus/menu_principal.tscn"

# El menu entra en la partida libre aunque haya un combate de la run a medias.
static var forzar_libre: bool = false

static var rey_jugador: String = "estandar"
static var rey_rival: String = "estandar"
# Gambits: se eligen debajo del tablero, 2 huecos (3 con el
# Soberano). Como los reyes, duran mientras el juego esta abierto.
static var gambits_jugador: Array = ["", "", ""]
static var gambits_rival: Array = ["", "", ""]

@export var rival_al_azar: bool = true
# El rival pasa el turno sin hacer nada (el tutorial).
@export var rival_pasivo: bool = false
@export var modo_tutorial: bool = false
@export var pausa_rival: float = 0.45
@export var dificultad: IARival.Dificultad = IARival.Dificultad.NORMAL

var combate: Combate
var ia: IARival
var elige_rey: OptionButton
var elige_rival: OptionButton
var elige_gambits: Dictionary = {}   # bando -> Array[OptionButton]
var cartas: PanelCartas
var carta_grande: CartaGrande
var run: EstadoRun = null
var info_run: Label
var _resultado: String = ""   # en la run: "gana", "pierde" o "tablas"
var pausa: CanvasLayer = null
var _esperas: Array[Timer] = []
var _saliendo: bool = false
var piezas_tienda: Array[String] = []   # tutorial: lo que ofrece tu tienda ([] = todo)

@onready var tablero: TableroVista = $Tablero
@onready var hud: HudCombate = $HUD
@onready var tienda: PanelTienda = $HUD/Tienda
@onready var inventario: PanelInventario = $HUD/Panel/Margen/Columna/Inventario


func _ready() -> void:
	hud.fin_turno_pulsado.connect(_fin_turno)
	hud.otra_partida_pulsada.connect(_al_pulsar_final)
	inventario.elegido.connect(_al_elegir_inventario)
	inventario.aviso.connect(_avisar_error)
	tienda.aviso.connect(_avisar_error)
	tablero.pieza_seleccionada.connect(func(_c: Vector2i) -> void: Sonido.efecto("seleccionar"))
	tablero.despliegue_cancelado.connect(func() -> void: inventario.soltar())
	var libre: bool = forzar_libre
	forzar_libre = false
	if not libre and EstadoRun.actual != null and EstadoRun.actual.activa and not EstadoRun.actual.rival.is_empty():
		run = EstadoRun.actual
		_montar_info_run()
		Guia.mostrar(self, "combate")
	elif modo_tutorial:
		rival_pasivo = true
	else:
		_montar_selector()
		_montar_gambits()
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
		if combate.turno.bando == cartas.bando and combate.economia.vender_carta(cartas.bando, i) > 0:
			Sonido.efecto("monedas")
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
		_avisar_error(motivo)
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


# Dos filas debajo del tablero: tus gambits y los del rival.
func _montar_gambits() -> void:
	var y: float = 580.0
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		var fila := HBoxContainer.new()
		fila.name = "Gambits_" + b
		fila.position = Vector2(330, y)
		fila.add_theme_constant_override("separation", 6)
		hud.add_child(fila)
		var l := Label.new()
		l.text = "TUS GAMBITS" if b == Bando.BLANCAS else "GAMBITS RIVAL"
		l.custom_minimum_size = Vector2(100, 0)
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
		fila.add_child(l)
		var lista: Array[OptionButton] = []
		for hueco: int in Gambits.HUECOS_SOBERANO:
			var o := OptionButton.new()
			o.custom_minimum_size = Vector2(118, 26)
			o.focus_mode = Control.FOCUS_NONE
			o.add_theme_font_size_override("font_size", 13)
			o.fit_to_longest_item = false
			o.clip_text = true
			o.add_item("—")
			o.set_item_metadata(0, "")
			for id: String in Gambits.IMPLEMENTADOS:
				var g: GambitDef = Catalogo.gambit(id)
				o.add_item(g.nombre.to_upper())
				o.set_item_metadata(o.item_count - 1, id)
				o.set_item_tooltip(o.item_count - 1, tr(g.descripcion))
			o.item_selected.connect(_al_elegir_gambit.bind(b, hueco))
			fila.add_child(o)
			lista.append(o)
		elige_gambits[b] = lista
		y += 30.0


func _al_elegir_gambit(i: int, b: String, hueco: int) -> void:
	var lista: Array = gambits_jugador if b == Bando.BLANCAS else gambits_rival
	lista[hueco] = elige_gambits[b][hueco].get_item_metadata(i)
	nueva_partida()


# Pone cada desplegable en lo que se lleva: el tercer hueco solo con el
# Soberano, y en gris (con su aviso) el que ha anulado el Vidente.
func _refrescar_gambits() -> void:
	for b: String in elige_gambits:
		var elegidos: Array = gambits_jugador if b == Bando.BLANCAS else gambits_rival
		var huecos: int = Gambits.huecos(combate.tablero, b)
		for hueco: int in Gambits.HUECOS_SOBERANO:
			var o: OptionButton = elige_gambits[b][hueco]
			o.visible = hueco < huecos
			var id: String = String(elegidos[hueco])
			for i: int in o.item_count:
				if o.get_item_metadata(i) == id:
					o.select(i)
			var anulado: bool = id != "" and id in (combate.gambits_anulados[b] as Array)
			o.modulate = Color(0.45, 0.45, 0.5, 0.8) if anulado else Color.WHITE
			o.tooltip_text = tr("ANULADO POR EL VIDENTE") if anulado else ""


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


# Arriba, en la run: contra quien juegas y en que punto vas.
func _montar_info_run() -> void:
	var r: Dictionary = run.rival
	var linea1: String = (tr("JEFE: %s") if r["es_jefe"] else tr("RIVAL: %s")) % tr(String(r["nombre"])).to_upper()
	var linea2: String = tr("COMBATE %d DE %d") % [mini(run.combates + 1, run.combates_por_jefe()), run.combates_por_jefe()] if not r["es_jefe"] else tr("COMBATE CONTRA EL JEFE")
	info_run = _cartel("InfoRun", 6, linea1 + "\n" + linea2)
	# debajo del tablero, donde fuera de la run van los desplegables
	var abajo: String = "%s: %s\n%s: %s" % [
		tr("TUS GAMBITS"), _nombres_gambits(run.equipados),
		tr("GAMBITS RIVAL"), _nombres_gambits(r["gambits"])]
	_cartel("GambitsRun", 584, abajo)


func _cartel(nombre: String, y: float, texto: String) -> Label:
	var l := Label.new()
	l.name = nombre
	l.position = Vector2(330, y)
	l.size = Vector2(512, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	l.text = texto
	hud.add_child(l)
	return l


func _nombres_gambits(ids: Array) -> String:
	var gs: Array[String] = []
	for g: String in ids:
		gs.append(Catalogo.gambit(g).nombre.to_upper())
	return ", ".join(gs) if not gs.is_empty() else tr("NINGUNO")


func nueva_partida(montaje: TableroEstado = null) -> void:
	var humanos: Array[String] = [Bando.BLANCAS]
	if not rival_al_azar:
		humanos.append(Bando.NEGRAS)
	_resultado = ""
	var rb: String = rey_jugador
	var rn: String = rey_rival
	var gb: Array = gambits_jugador
	var gn: Array = gambits_rival
	var dif: IARival.Dificultad = dificultad
	if modo_tutorial:
		rb = "estandar"
		rn = "estandar"
		gb = []
		gn = []
	elif run != null:
		rb = run.rey
		rn = String(run.rival["rey"])
		gb = run.equipados
		gn = run.rival["gambits"]
		dif = int(run.rival["dificultad"]) as IARival.Dificultad
	combate = Combate.new(montaje if montaje != null else Montajes.inicio())
	ia = IARival.new(dif)
	if run != null:
		ia.tienda.favoritas.assign(run.rival["favoritas"])
		ia.tienda.rareza_max = int(run.rival["rareza_max"])
		# tu tienda solo ofrece tu equipo y tus sobres sacan de tu mazo
		combate.tienda.permitidas.assign(run.piezas)
		combate.tienda.mazo.assign(run.mazo)
	if not piezas_tienda.is_empty():
		combate.tienda.permitidas.assign(piezas_tienda)
	ia.preparar(combate)
	combate.poner_rey(Bando.BLANCAS, rb)
	# el rival estandar se queda con el oro de la dificultad; un jefe, con el suyo
	combate.poner_rey(Bando.NEGRAS, rn, rn != "estandar")
	# el tercer hueco solo cuenta con el Soberano
	combate.poner_gambits(Bando.BLANCAS, gb.slice(0, Gambits.huecos(combate.tablero, Bando.BLANCAS)))
	combate.poner_gambits(Bando.NEGRAS, gn.slice(0, Gambits.huecos(combate.tablero, Bando.NEGRAS)))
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
	combate.tormenta.aviso.connect(func(_a: int) -> void:
		hud.mensaje("LA TORMENTA AVANZA")
		if not es_jefe():
			Sonido.musica("tormenta"))
	combate.tormenta.anillo_caido.connect(func(_a: int, _cs: Array[Vector2i]) -> void: hud.mensaje("EL TABLERO SE CIERRA"))
	combate.desplegada.connect(func(_c: Vector2i, _p: Pieza) -> void: hud.refrescar())
	combate.aviso.connect(func(texto: String, _b: String) -> void: hud.mensaje(texto))
	combate.accion_hecha.connect(func(_d: Vector2i, _o: Vector2i, _t: String) -> void: hud.refrescar())
	# Centrado entre el panel de la izquierda y la tienda
	var vista: Vector2 = get_viewport_rect().size
	var centro := Vector2(586, vista.y / 2.0)
	tablero.position = (centro - tablero.tamano() / 2.0).round()
	_conectar_sonidos()
	Sonido.musica("jefe" if es_jefe() else "combate")
	combate.empezar()
	_refrescar_gambits()
	var lineas: Array[String] = []
	var def: ReyDef = Catalogo.rey(rb)
	if def != null and rb != "estandar":
		lineas.append_array([tr(def.nombre), tr(def.pasiva_txt)])
	# y lo que ha anulado el Vidente, en el mismo mensaje (uno taparia al otro)
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for g: String in combate.gambits_anulados[b]:
			lineas.append(tr("EL VIDENTE ANULA %s") % Catalogo.gambit(g).nombre.to_upper())
	if not lineas.is_empty():
		hud.mensaje("\n".join(lineas), 2.5)


func es_jefe() -> bool:
	return run != null and bool(run.rival.get("es_jefe", false))


func _avisar_error(texto: String) -> void:
	hud.mensaje(texto)
	Sonido.efecto("error")


func _conectar_sonidos() -> void:
	combate.desplegada.connect(func(_c: Vector2i, p: Pieza) -> void:
		var def: PiezaDef = Catalogo.pieza(p.tipo)
		Sonido.efecto("desplegar", def.rareza if def != null else Rareza.COMUN))
	combate.coronada.connect(func(_c: Vector2i, _p: Pieza) -> void: Sonido.efecto("coronar"))
	combate.carta_usada.connect(func(_b: String, id: String) -> void:
		var def: CartaDef = Catalogo.carta(id)
		var r: String = def.rareza if def != null else Rareza.COMUN
		Sonido.efecto("carta", "" if r == Rareza.COMUN else r))
	combate.sobre_abierto.connect(func(_b: String, _ids: Array[String]) -> void: Sonido.efecto("abrir_sobre"))
	combate.tormenta.anillo_caido.connect(func(_a: int, _cs: Array[Vector2i]) -> void: Sonido.efecto("tormenta"))
	combate.meteorito.connect(func(_c: Vector2i) -> void: Sonido.efecto("meteorito"))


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


func _al_jugar(_desde: Vector2i, hasta: Vector2i, comida: Pieza) -> void:
	Sonido.efecto("capturar" if comida != null else "mover")
	if combate.acabado:
		return
	var p: Pieza = combate.tablero.pieza_en(hasta)
	if p == null or not Movimientos.en_jaque(combate.tablero, Bando.contrario(p.bando)):
		return
	# jaque: el tuyo suena a ataque, el del rival a peligro
	Sonido.efecto("jaque_dado" if p.bando in tablero.bandos_humanos else "jaque_recibido")
	# La senal llega antes de que Combate cierre el turno por el jaque.
	if p.bando in combate.jaque_cierra_turno_de and p.bando in tablero.bandos_humanos:
		hud.mensaje("JAQUE: TERMINA TU TURNO")
	else:
		hud.mensaje("JAQUE")


func _al_cambiar_turno(_n: int, bando: String) -> void:
	if rival_al_azar and not bando in tablero.bandos_humanos and not combate.acabado:
		if rival_pasivo:
			_pasar_rival.call_deferred(combate)
		else:
			_mover_rival()


func _pasar_rival(este: Combate) -> void:
	if este == combate and not este.acabado and not este.turno.bando in tablero.bandos_humanos:
		este.terminar_turno()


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
	# Un Timer hijo: como la escena, se para con la pausa (el rival tambien
	# espera). Queda en _esperas hasta que acaba (ver _exit_tree).
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = maxf(pausa_rival, 0.001)
	add_child(t)
	_esperas.append(t)
	t.start()
	await t.timeout
	_esperas.erase(t)
	t.queue_free()
	return not _saliendo and este == combate and not este.acabado


# Si sales de la escena mientras el rival piensa, su espera no acabaria
# nunca y se quedaria guardando el combate en memoria. Se acaban aqui a mano:
# con _saliendo, _esperar da false y el rival no sigue.
func _exit_tree() -> void:
	_saliendo = true
	for t: Timer in _esperas.duplicate():
		t.timeout.emit()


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
	var texto: String = titulo + ("\n" + sub if sub != "" else "")
	var gana_humano: bool = ganador != "" and (ganador in tablero.bandos_humanos or not rival_al_azar)
	if gana_humano:
		tablero.celebrar()
		Sonido.cortinilla("victoria_jefe" if es_jefe() else "victoria", "victoria")
	else:
		Sonido.cortinilla("derrota")
	if modo_tutorial:
		return
	if run == null:
		hud.final(texto)
		return
	# en la run el resultado cuenta en cuanto se acaba la partida
	if ganador == "":
		_resultado = "tablas"
		hud.final(texto, "REPETIR")
	elif ganador == Bando.BLANCAS:   # en la run tu eres las blancas
		_resultado = "gana"
		if String(run.ganar().get("jefe", "")) != "":
			Sonido.efecto("jefe_vencido")
		Progreso.guardar()
		hud.final(texto, "SEGUIR")
	else:
		_resultado = "pierde"
		run.perder()
		Progreso.guardar()
		hud.final(texto + "\n" + tr("FIN DE LA RUN"), "VOLVER")


func _al_pulsar_final() -> void:
	if run == null or _resultado == "tablas":
		nueva_partida()
	else:
		get_tree().change_scene_to_file(ENCRUCIJADA)


# La capa de la pausa. Con el juego en pausa la escena ya no recibe teclas:
# es la capa (PROCESS_MODE_ALWAYS) la que recoge el Esc que la quita.
class CapaPausa extends CanvasLayer:
	var al_esc: Callable

	func _unhandled_input(ev: InputEvent) -> void:
		if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			al_esc.call()


# Esc: pausa. El Esc que la quita lo recoge la capa (ver CapaPausa).
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		pausar()


func pausar() -> void:
	if pausa != null:
		return
	get_tree().paused = true
	var capa := CapaPausa.new()
	capa.al_esc = seguir
	pausa = capa
	pausa.name = "Pausa"
	pausa.layer = 10
	pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pausa)
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.02, 0.03, 0.75)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	pausa.add_child(velo)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 14)
	velo.add_child(caja)
	caja.add_child(Ui.texto("PAUSA", 40, Ui.ORO, true))
	for b: Button in [Ui.boton("SEGUIR", seguir, "Seguir"), Ui.boton("OPCIONES", _opciones, "Opciones"),
			Ui.boton("SALIR AL MENÚ", salir_al_menu, "SalirMenu")]:
		b.custom_minimum_size = Vector2(260, 48)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		caja.add_child(b)
	if run != null:
		caja.add_child(Ui.texto("SI SALES, ESTE COMBATE EMPIEZA DE NUEVO AL VOLVER", 14, Ui.APAGADO, true))


func seguir() -> void:
	if pausa != null:
		pausa.queue_free()
		pausa = null
	get_tree().paused = false


func _opciones() -> void:
	pausa.add_child(PanelOpciones.new(false))


func salir_al_menu() -> void:
	seguir()
	Progreso.guardar()
	get_tree().change_scene_to_file(MENU)


func _al_abrir_sobre(bando: String, ids: Array[String]) -> void:
	if not bando in tablero.bandos_humanos:
		return
	var nombres: Array[String] = []
	for id: String in ids:
		nombres.append(tr(Catalogo.carta(id).nombre).to_upper())
	hud.mensaje(tr("SOBRE:") + "\n" + "\n".join(nombres), 2.2)
