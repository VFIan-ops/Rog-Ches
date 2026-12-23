class_name CombateEscena
extends Node2D

# =========================================================
#  La escena de combate: monta un Combate, lo ensena con TableroVista y
#  HudCombate y traduce lo que pasa en mensajes.
#
#  Se empieza con los reyes solos: lo demas se compra en la tienda (derecha,
#  arriba) y se despliega desde el inventario (el cajon bajo el tablero)
#  junto al rey. Donde va cada cosa lo dice Disposicion; la ficha (derecha,
#  abajo) explica aquello por lo que pasa el raton.
#
#  EL RIVAL: las negras las juega IARival (src/core/ia_rival.gd), con pausas
#  para que se vea lo que hace. Con rival_al_azar = false no juega nadie por
#  ellas: se juega a dos con el raton, util para probar reglas a mano.
#
#  LOS REYES: en la partida libre, arriba a la izquierda, se elige tu rey
#  y el del rival; cambiarlo empieza otra partida. Es la forma de probarlos.
#  Los gambits, en los huecos de la mesa a cada lado del tablero (GambitsMesa).
#  La eleccion dura mientras el juego esta abierto.
#
#  EN LA RUN: si hay una run con rival elegido (EstadoRun.actual),
#  los reyes, los gambits y la dificultad salen de ahi y no hay
#  desplegables: arriba a la izquierda se dice contra quien juegas y los
#  huecos de la mesa ensenan los gambits de cada uno; al empezar se explican
#  (GambitsActivos). Al acabar, el resultado va a la run, con lo que has
#  hecho (CuentasCombate), y el boton lleva a la Encrucijada. Fuera de la run
#  es la partida libre de siempre. El final lo ensena CierreCombate.
#
#  CONTRA UN JEFE: la pantalla coge los colores de su sala y su objeto esta en
#  la mesa (AmbienteJefe). Y con un rey cuya pasiva cuenta algo, su medidor
#  va en su columna de gambits (MedidorPasiva).
#
#  PAUSA: Esc o el engranaje de la barra paran la partida (SEGUIR,
#  OPCIONES, SALIR AL MENU).
#  TECLADO: los atajos (pasar turno, cambiar la tienda, el inventario...)
#  los lleva AtajosCombate, un hijo de la escena.
#  Salir de un combate de la run lo deja a medias: se guarda solo
#  (CombateGuardado) y al volver sigue por donde iba.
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
# Gambits: se eligen en los huecos de la mesa, 2 (3 con el Soberano).
# Como los reyes, duran mientras el juego esta abierto.
static var gambits_jugador: Array = ["", "", ""]
static var gambits_rival: Array = ["", "", ""]
# El campo de la partida libre ({lado, forma, terreno, variante}; vacio =
# llanura de 8x8), que se elige en sus desplegables. En la run lo trae el
# rival; el tutorial va siempre en llanura de 8x8.
static var campo_libre: Dictionary = {}

@export var rival_al_azar: bool = true
# El rival pasa el turno sin hacer nada (el tutorial).
@export var rival_pasivo: bool = false
@export var modo_tutorial: bool = false
var practica_tutorial: bool = false
var gambit_tutorial: String = ""
@export var pausa_rival: float = 0.45
@export var dificultad: IARival.Dificultad = IARival.Dificultad.NORMAL

var combate: Combate
var ia: IARival
var elige_rey: OptionButton
var elige_rival: OptionButton
var elige_terreno: OptionButton
var elige_tablero: OptionButton
var gambits: Dictionary = {}   # bando -> GambitsMesa
var medidores: Array[MedidorPasiva] = []
var ambiente: AmbienteJefe = null       # solo contra un jefe
var cartas: PanelCartas
var carta_grande: CartaGrande
var marco: MarcoTablero
var run: EstadoRun = null
var info_run: Label
var cuentas: CuentasCombate = null      # en la run: lo que haces, para su resumen
var cierre: CierreCombate = null
var gambits_activos: GambitsActivos = null
var pausa: CanvasLayer = null
var _esperas: Array[Timer] = []
var _saliendo: bool = false
var piezas_tienda: Array[String] = []   # tutorial: lo que ofrece tu tienda ([] = todo)
var apertura: AperturaSobre = null      # el sobre que se esta abriendo
var fx_cartas: FxCartas = null          # lo que se ve al usar una carta
var bandeja: BandejaCartas = null       # las cartas que no te caben
var _por_guardar: bool = false
var _por_abrir: Array = []              # y los que esperan: [sobre, cartas, desde]

@onready var tablero: TableroVista = $Tablero
@onready var hud: HudCombate = $HUD
@onready var tienda: PanelTienda = $HUD/Tienda
@onready var inventario: PanelInventario = $HUD/Inventario
@onready var ficha: FichaCombate = $HUD/Ficha


func _ready() -> void:
	marco = MarcoTablero.new()
	add_child(marco)
	move_child(marco, tablero.get_index())
	hud.fin_turno_pulsado.connect(_fin_turno)
	hud.pausa_pulsada.connect(pausar)
	inventario.elegido.connect(_al_elegir_inventario)
	inventario.aviso.connect(_avisar_error)
	hud.misiones.aviso.connect(_avisar_error)
	tienda.aviso.connect(_avisar_error)
	tienda.pieza_comprada.connect(_al_comprar_pieza)
	tienda.trueque_realizado.connect(func() -> void:
		inventario.soltar()
		tablero.cancelar_seleccion()
		carta_grande.cerrar_carta())
	tablero.pieza_seleccionada.connect(func(_c: Vector2i) -> void:
		Sonido.efecto("seleccionar")
		for objetivo: Vector2i in tablero.objetivos(Reyes.GOLPE):
			if tablero.objetivo_hacha(objetivo):
				hud.mensaje("Izquierdo: mover · Derecho: hacha", 2.4)
				break)
	tablero.pieza_quieta.connect(func(_c: Vector2i, motivo: String) -> void: _avisar_error(motivo))
	tablero.despliegue_cancelado.connect(func() -> void: inventario.soltar())
	_conectar_ficha()
	_montar_gambits()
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
		for b: String in gambits:
			(gambits[b] as GambitsMesa).elegible = true
	_montar_cartas()
	if es_jefe() and EscenariosJefes.tiene(String(run.rival["rey"])):
		ambiente = AmbienteJefe.new(String(run.rival["rey"]), self)
		add_child(ambiente)
		move_child(ambiente, marco.get_index())
	add_child(AtajosCombate.new(self))
	var arrastre := ArrastrePieza.new(tablero, inventario)
	arrastre.cogida.connect(hud.callar)   # con ella en la mano sobra "elige una casilla"
	hud.add_child(arrastre)
	nueva_partida()


# La ficha explica lo que hay bajo el raton: piezas del tablero, de la
# tienda y del inventario, sobres, cartas y gambits.
func _conectar_ficha() -> void:
	tablero.encima.connect(func(c: Vector2i) -> void:
		var p: Pieza = combate.tablero.pieza_en(c) if combate != null and c != TableroVista.SIN_CASILLA and not tablero.oculta(c) else null
		var campo: String = Terreno.de_casilla(combate.tablero, c) if combate != null else ""
		if p == null and campo != "":
			ficha.terreno(campo)
		elif p == null:
			ficha.vacia()
		else:
			hud.misiones.soltar()
			var girada: bool = Movimientos.esta_girada(combate.tablero, c)
			if p.tipo == "lobo" and not girada:
				ficha.lobo(p, Movimientos.manada(combate.tablero, p.bando))
			else:
				ficha.pieza(p.tipo, p.bando, String(combate.reyes[p.bando]) if p.es_rey() else "", girada))
	tienda.encima.connect(_ficha_de)
	inventario.encima.connect(_ficha_de)
	inventario.vendida.connect(func(desde: Vector2) -> void: hud.desde_oro = desde)


func _ficha_de(tipo: String, id: String) -> void:
	if id != "":
		hud.misiones.soltar()
	match tipo:
		"pieza":
			ficha.pieza(id)
		"sobre":
			var info: Array = PanelTienda.SOBRES.get(id, [id, Rareza.COMUN])
			ficha.sobre(id, PanelTienda.nombre_sobre(id), String(info[1]), PanelTienda.textura_sobre(id))
		"carta":
			ficha.carta(id, String(combate.reyes[cartas.bando]))
		_:
			ficha.vacia()


# Las cartas: el panel va en el cajon del inventario, la carta grande
# encima del tablero y la bandeja (las que no caben) a su derecha.
func _montar_cartas() -> void:
	cartas = inventario.cartas
	carta_grande = CartaGrande.new()
	carta_grande.name = "CartaGrande"
	hud.add_child(carta_grande)
	hud.move_child(carta_grande, hud.get_node("Mensaje").get_index())
	bandeja = BandejaCartas.new()
	bandeja.name = "Bandeja"
	bandeja.position = Disposicion.BANDEJA.position
	bandeja.size = Disposicion.BANDEJA.size
	hud.add_child(bandeja)
	hud.move_child(bandeja, inventario.get_index())   # el cajon abierto, por encima
	bandeja.abierta.connect(_sacar_bandeja)
	bandeja.encima.connect(func(id: String) -> void: _ficha_de("carta" if id != "" else "", id))
	bandeja.vendida.connect(func(desde: Vector2) -> void: hud.desde_oro = desde)
	cartas.elegida.connect(func(i: int) -> void:
		Sonido.efecto("pestana")
		inventario.soltar()
		inventario.cerrar()
		tablero.preparar_carta(-1)
		carta_grande.mostrar(combate, cartas.bando, i))
	carta_grande.usar.connect(_usar_carta)
	carta_grande.vender.connect(vender_carta)
	tablero.carta_cancelada.connect(func() -> void:
		combate.economia.apartar_sobrantes(cartas.bando)
		cartas.refrescar())
	tablero.carta_no_vale.connect(_avisar_error)
	tablero.carta_pide_segundo.connect(func() -> void:
		var id2: String = combate.economia.cartas[combate.turno.bando][tablero.carta]
		hud.mensaje("ELIGE A DÓNDE VA" if id2 == "ojo_del_vidente" else "ELIGE LA SEGUNDA PIEZA", 0.9))


# Vende la carta del hueco i, en tu turno.
func vender_carta(i: int) -> bool:
	if combate.acabado or combate.turno.bando != cartas.bando or combate.economia.vender_carta(cartas.bando, i) <= 0:
		return false
	hud.desde_oro = carta_grande.get_global_rect().get_center() if carta_grande.visible else inventario.get_global_rect().get_center()
	tablero.preparar_carta(-1)
	carta_grande.cerrar_carta()
	Sonido.efecto("monedas")
	return true


func _usar_carta(i: int) -> void:
	if combate.turno.bando != cartas.bando:
		return
	var motivo: String = combate.puede_usar_carta(i)
	if motivo != "":
		_avisar_error(motivo)
		return
	carta_grande.cerrar_carta()
	var id: String = combate.economia.cartas[combate.turno.bando][i]
	var pide: String = Cartas.pide(combate, combate.turno.bando, id)
	if pide != "":
		Sonido.efecto("seleccionar", "", 0.7)
		tablero.preparar_carta(i)
		hud.mensaje("ELIGE UNA CASILLA" if pide == "vacia" else "ELIGE UNA PIEZA", 0.9)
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


# Arriba a la izquierda: tu rey y el del rival, uno debajo del otro.
func _montar_selector() -> void:
	var col := _columna_info("Reyes")
	elige_rey = _opcion_rey(col, "TU REY", rey_jugador)
	elige_rival = _opcion_rey(col, "RIVAL", rey_rival)
	elige_rey.item_selected.connect(func(i: int) -> void:
		rey_jugador = elige_rey.get_item_metadata(i)
		nueva_partida())
	elige_rival.item_selected.connect(func(i: int) -> void:
		rey_rival = elige_rival.get_item_metadata(i)
		nueva_partida())
	_montar_campo_libre()


# Abajo a la izquierda: el terreno y el tablero de la partida libre. Cada
# vez que se cambia algo se sortea cual de las colocaciones del terreno.
func _montar_campo_libre() -> void:
	var col := VBoxContainer.new()
	col.name = "Campo"
	col.position = Disposicion.CAMPO.position
	col.size = Disposicion.CAMPO.size
	col.add_theme_constant_override("separation", 2)
	_poner_bajo_los_carteles(col)
	var ids: Array = []
	var nombres: Array = []
	for id: String in Terreno.NOMBRES:
		ids.append(id)
		nombres.append(Terreno.nombre(id))
	elige_terreno = _desplegable(col, "TERRENO", ids, nombres, String(campo_libre.get("terreno", Terreno.LLANURA)))
	elige_terreno.add_theme_font_size_override("font_size", 12)   # FORTALEZA ABANDONADA, sin partir palabras
	for i: int in ids.size():
		elige_terreno.set_item_tooltip(i, Ui.nota(tr(Terreno.texto(ids[i]))))
	ids = []
	nombres = []
	for lado: int in Forma.LADOS:
		for f: String in Forma.NOMBRES:
			if Forma.valida(f, lado):
				ids.append({"lado": lado, "forma": f})
				nombres.append(Forma.texto(f, lado, true))
	var actual := {"lado": int(campo_libre.get("lado", 8)), "forma": String(campo_libre.get("forma", Forma.CUADRADO))}
	elige_tablero = _desplegable(col, "TABLERO", ids, nombres, actual)
	elige_terreno.item_selected.connect(func(i: int) -> void:
		campo_libre["terreno"] = elige_terreno.get_item_metadata(i)
		_nuevo_campo_libre())
	elige_tablero.item_selected.connect(func(i: int) -> void:
		campo_libre.merge(elige_tablero.get_item_metadata(i), true)
		_nuevo_campo_libre())


# Otra colocacion del terreno elegido que sirva en el tablero elegido.
func _nuevo_campo_libre() -> void:
	var azar := RandomNumberGenerator.new()
	azar.randomize()
	campo_libre["variante"] = Terreno.variante_al_azar(String(campo_libre.get("terreno", Terreno.LLANURA)),
		String(campo_libre.get("forma", Forma.CUADRADO)), int(campo_libre.get("lado", 8)), azar)
	nueva_partida()


func _columna_info(nombre: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = nombre
	col.position = Disposicion.INFO.position
	col.size = Disposicion.INFO.size
	col.add_theme_constant_override("separation", 2)
	_poner_bajo_los_carteles(col)
	return col


# Los huecos de la mesa, a cada lado del tablero.
func _montar_gambits() -> void:
	tablero.gambits.activado.connect(_activar_emblema)
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		var g := GambitsMesa.new(b)
		g.elegido.connect(_al_elegir_gambit.bind(b))
		g.encima.connect(func(id: String, anulado: bool) -> void:
			if id == "":
				ficha.vacia()
			else:
				ficha.gambit(id, anulado))
		_poner_bajo_los_carteles(g)
		gambits[b] = g


func _activar_emblema(bando: String, id: String) -> void:
	(gambits[bando] as GambitsMesa).activar(id)


func _al_elegir_gambit(hueco: int, id: String, b: String) -> void:
	var lista: Array = gambits_jugador if b == Bando.BLANCAS else gambits_rival
	lista[hueco] = id
	nueva_partida()


# Los elegidos de cada bando (en la partida libre puede haber huecos vacios).
func _gambits_de(b: String) -> Array:
	if modo_tutorial:
		if b == Bando.BLANCAS and not gambit_tutorial.is_empty():
			return [gambit_tutorial]
		return []
	if run != null:
		return run.equipados if b == Bando.BLANCAS else run.rival["gambits"]
	return gambits_jugador if b == Bando.BLANCAS else gambits_rival


# Pone en cada hueco lo que lleva cada bando: el tercero solo con el
# Soberano, y en gris el que ha anulado el Vidente.
func _refrescar_gambits() -> void:
	for b: String in gambits:
		var huecos: int = Gambits.huecos(combate.tablero, b)
		(gambits[b] as GambitsMesa).poner(_gambits_de(b).slice(0, huecos), huecos, combate.gambits_anulados[b])
	_contar_gambits()


func _contar_gambits() -> void:
	for g: GambitsMesa in gambits.values():
		g.contar(combate)


func _opcion_rey(col: VBoxContainer, titulo: String, actual: String) -> OptionButton:
	var ids: Array = ids_de_reyes()
	var nombres: Array = []
	for id: String in ids:
		nombres.append(TranslationServer.translate(Catalogo.rey(id).nombre).to_upper())
	var o: OptionButton = _desplegable(col, titulo, ids, nombres, actual)
	for i: int in ids.size():
		var def: ReyDef = Catalogo.rey(ids[i])
		o.set_item_tooltip(i, Ui.nota("%s\n%s" % [tr(def.movimiento_txt), tr(def.pasiva_txt)]))
	return o


# Un desplegable con su rotulo encima: cada opcion lleva su id de metadato.
func _desplegable(col: VBoxContainer, titulo: String, ids: Array, nombres: Array, actual: Variant) -> OptionButton:
	col.add_child(ArteCombate.texto(titulo, 13, Ui.ORO))
	var o := OptionButton.new()
	# los nombres largos (REY DE LA FORTALEZA) van en dos lineas
	o.custom_minimum_size = Vector2(0, 40)
	o.focus_mode = Control.FOCUS_NONE
	o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	o.fit_to_longest_item = false
	o.add_theme_font_size_override("font_size", 13)
	o.add_theme_constant_override("line_spacing", -4)
	ArteCombate.boton_placa(o, 40)
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s: StyleBox = o.get_theme_stylebox(estado)
		s.content_margin_left = 8
		s.content_margin_right = 4
	for i: int in ids.size():
		o.add_item(String(nombres[i]))
		o.set_item_metadata(i, ids[i])
		if ids[i] == actual:
			o.select(i)
	col.add_child(o)
	o.item_selected.connect(_ajustar_nombre.bind(o))
	o.resized.connect(func() -> void: _ajustar_nombre(o.selected, o))
	_ajustar_nombre(o.selected, o)
	return o


# Los nombres compuestos pueden ocupar todo el ancho sin un espacio para cortar.
func _ajustar_nombre(indice: int, boton: OptionButton) -> void:
	if indice < 0 or boton.size.x <= 0:
		return
	var fuente := boton.get_theme_font("font")
	var disponible := boton.size.x - 26.0
	var puntos := 13
	for palabra: String in boton.get_item_text(indice).split(" "):
		while puntos > 9 and fuente.get_string_size(palabra, HORIZONTAL_ALIGNMENT_LEFT, -1, puntos).x > disponible:
			puntos -= 1
	boton.add_theme_font_size_override("font_size", puntos)


# Elige un rey por su id (lo mismo que tocar el desplegable).
func elegir_rey(bando: String, id: String) -> void:
	if bando == Bando.BLANCAS:
		rey_jugador = id
	else:
		rey_rival = id
	nueva_partida()


# Arriba a la izquierda, en la run: contra quien juegas y en que punto vas.
func _montar_info_run() -> void:
	var r: Dictionary = run.rival
	var linea1: String = (tr("JEFE: %s") if r["es_jefe"] else tr("RIVAL: %s")) % tr(String(r["nombre"])).to_upper()
	var linea2: String = "" if r["es_jefe"] else tr("COMBATE %d DE %d") % [mini(run.combates + 1, run.combates_por_jefe()), run.combates_por_jefe()] + "\n"
	var linea3: String = Terreno.nombre(String(r.get("terreno", Terreno.LLANURA)))
	# pequeno: debajo puede ir el medidor de tu rey
	info_run = ArteCombate.texto(linea1 + "\n" + linea2 + linea3, 12, Ui.ORO)
	info_run.name = "InfoRun"
	info_run.add_theme_constant_override("line_spacing", -4)
	info_run.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # antes que el tamano: si no, no encoge
	info_run.position = Disposicion.INFO.position
	info_run.size = Disposicion.INFO.size
	_poner_bajo_los_carteles(info_run)


# Lo que se anade al HUD va debajo de la tienda, los mensajes y el final.
func _poner_bajo_los_carteles(n: Control) -> void:
	hud.add_child(n)
	hud.move_child(n, tienda.get_index())


# Empieza una partida o, en la run, sigue la que se quedo a medias. Con
# montaje, en ese tablero (el tutorial y las pruebas).
func nueva_partida(montaje: TableroEstado = null) -> void:
	for capa: Control in [cierre, gambits_activos].filter(is_instance_valid):
		capa.queue_free()
	var a_medias: Dictionary = {}
	if run != null and montaje == null:
		a_medias = CombateGuardado.cargar(run.partida)
	if a_medias.is_empty():
		_crear_combate(montaje)
	else:
		combate = a_medias["combate"]
		ia = a_medias["ia"]
		cuentas = a_medias["cuentas"]
	if run != null:
		combate.tienda.rey_del_mazo = run.rey
	_montar_vistas()
	for columna: GambitsMesa in gambits.values():
		columna.apagar()
	if run != null:
		_vigilar_partida()
	if a_medias.is_empty():
		if run != null:
			cuentas = CuentasCombate.new()
			cuentas.escuchar(combate)
		combate.empezar()
		if Debug.activo and Debug.oro_extra > 0 and not modo_tutorial:
			combate.economia.ganar(Bando.BLANCAS, Debug.oro_extra)
		_refrescar_gambits()
		for b: String in gambits:
			if combate.tablero.tiene_gambit(b, "hypnosis"):
				for q: Vector2i in combate.tablero.casillas_de(b):
					tablero.gambits.disfrazar(q, combate.tablero.pieza_en(q))
		_presentar()
	else:
		_refrescar_gambits()
		_seguir_partida()
	if Debug.activo and Debug.ganar_al_instante and not modo_tutorial:
		_ganar_para_pruebas(combate)


func _ganar_para_pruebas(este: Combate) -> void:
	if await _esperar(este, 0.6):
		este._acabar(Bando.BLANCAS, Combate.MOTIVO_REY_CAIDO)


func _crear_combate(montaje: TableroEstado) -> void:
	var rb: String = rey_jugador
	var rn: String = rey_rival
	var dif: IARival.Dificultad = dificultad
	if modo_tutorial:
		rb = "estandar"
		rn = "estandar"
	elif run != null:
		rb = run.rey
		rn = String(run.rival["rey"])
		dif = int(run.rival["dificultad"]) as IARival.Dificultad
	if montaje == null:
		var campo: Dictionary = run.rival if run != null else ({} if modo_tutorial else campo_libre)
		montaje = Montajes.campo(campo)
	combate = Combate.new(montaje)
	combate.eventos_tienda = not modo_tutorial
	ia = IARival.new(dif)
	if run != null:
		ia.tienda.favoritas.assign(run.rival["favoritas"])
		ia.tienda.rareza_max = int(run.rival["rareza_max"])
		# tu tienda solo ofrece tu equipo y tus sobres sacan de tu mazo
		combate.tienda.permitidas.assign(run.piezas)
		combate.tienda.favoritas.assign(run.favoritas)
		combate.tienda.mazo.assign(run.mazo)
	if not piezas_tienda.is_empty():
		combate.tienda.permitidas.assign(piezas_tienda)
	if not modo_tutorial:
		combate.misiones = Misiones.new(combate)
		combate.registro = Registro.new(combate)
	ia.preparar(combate)
	combate.poner_rey(Bando.BLANCAS, rb)
	# el rival estandar se queda con el oro de la dificultad; un jefe, con el suyo
	combate.poner_rey(Bando.NEGRAS, rn, rn != "estandar")
	# el tercer hueco solo cuenta con el Soberano
	for b: String in gambits:
		combate.poner_gambits(b, _gambits_de(b).slice(0, Gambits.huecos(combate.tablero, b)))
	for o: OptionButton in [elige_rey, elige_rival]:
		if o != null:
			for i: int in o.item_count:
				if o.get_item_metadata(i) == (rey_jugador if o == elige_rey else rey_rival):
					o.select(i)


# Todo lo que ensena el combate, enganchado a el.
func _montar_vistas() -> void:
	var humanos: Array[String] = [Bando.BLANCAS]
	if not rival_al_azar:
		humanos.append(Bando.NEGRAS)
	tablero.bandos_humanos = humanos
	hud.bandos_humanos = humanos
	tablero.montar(combate)
	# un sobre a medio abrir es de la partida de antes
	_por_abrir.clear()
	if apertura != null:
		apertura.queue_free()
		apertura = null
	if fx_cartas == null:
		fx_cartas = FxCartas.new()
		fx_cartas.name = "FxCartas"
		add_child(fx_cartas)
		fx_cartas.sorteo_lanzado.connect(hud.hacer_sitio_al_sorteo)
	fx_cartas.montar(combate, tablero)
	hud.montar(combate)
	var t: TableroEstado = combate.tablero
	hud.centro_tablero = tablero.to_global(Vector2(t.ancho, t.alto) * TableroVista.LADO / 2.0)
	tienda.montar(combate)
	inventario.montar(combate)
	bandeja.montar(combate, tablero.bandos_humanos[0])
	if cartas != null:
		carta_grande.cerrar_carta()
	combate.sobre_abierto.connect(_al_abrir_sobre)
	combate.turno_cambiado.connect(func(_n: int, _b: String) -> void:
		if carta_grande != null:
			carta_grande.cerrar_carta())
	combate.carta_usada.connect(func(_b: String, _id: String) -> void: hud.refrescar())
	combate.turno_cambiado.connect(_al_cambiar_turno)
	combate.turno_cambiado.connect(func(_n: int, _b: String) -> void: _contar_gambits())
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
	# Todos los tableros ocupan el mismo hueco: el de 8 va a su tamano y los
	# demas se escalan (suavizados, que a escala no entera los pixeles bailan).
	var escala: float = Disposicion.TABLERO.size.x / maxf(tablero.tamano().x, tablero.tamano().y)
	tablero.scale = Vector2.ONE * escala
	tablero.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE if is_equal_approx(escala, 1.0) else CanvasItem.TEXTURE_FILTER_LINEAR
	var casillas: Rect2 = Disposicion.tablero(tablero.tamano() * escala)
	tablero.position = casillas.position
	tablero.remove_meta("pos_base")   # el temblor vuelve aqui, no al sitio del tablero anterior
	marco.poner(casillas, combate.tablero.ancho, combate.tablero.alto)
	for g: GambitsMesa in gambits.values():
		g.lados_marco = marco.lados()
	_montar_medidores(combate.reyes)
	if ambiente != null:
		ambiente.escuchar(combate)
	ficha.vacia()
	_conectar_sonidos()
	Sonido.musica("jefe" if es_jefe() else ("tormenta" if combate.tormenta.activa else "combate"))


# Lo primero que se lee: en la run, los gambits de cada uno; luego, la pasiva
# de tu rey.
func _presentar() -> void:
	var lineas: Array[String] = []
	var rey: String = combate.reyes[Bando.BLANCAS]
	var def: ReyDef = Catalogo.rey(rey)
	if def != null and rey != "estandar":
		lineas.append_array([tr(def.nombre), tr(def.pasiva_txt)])
	gambits_activos = GambitsActivos.mostrar(self) if run != null else null
	if gambits_activos == null:
		# fuera de la run, lo que ha anulado el Vidente va en el mismo mensaje
		for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
			for g: String in combate.gambits_anulados[b]:
				lineas.append(tr("EL VIDENTE ANULA %s") % TranslationServer.translate(Catalogo.gambit(g).nombre).to_upper())
	if lineas.is_empty():
		return
	if gambits_activos == null:
		hud.mensaje("\n".join(lineas), 2.5)
	else:
		gambits_activos.cerrado.connect(hud.mensaje.bind("\n".join(lineas), 2.5))


# ------------------------------------------------------------ la partida a medias

# La run guarda el combate al empezar cada turno y tras cada cosa que haces
# en el tuyo. Cerrar en el del rival lo deja al principio de su turno.
func _vigilar_partida() -> void:
	combate.turno_cambiado.connect(_apuntar_partida.unbind(2))
	for s: Signal in [combate.jugada_hecha, combate.desplegada, combate.accion_hecha, combate.carta_usada,
			combate.economia.oro_cambiado, combate.economia.inventario_cambiado, combate.economia.cartas_cambiadas]:
		s.connect(_apuntar_en_tu_turno.unbind(_argumentos(s)))


static func _argumentos(s: Signal) -> int:
	for d: Dictionary in s.get_object().get_signal_list():
		if d["name"] == s.get_name():
			return (d["args"] as Array).size()
	return 0


func _apuntar_en_tu_turno() -> void:
	if combate.turno.bando == Bando.BLANCAS:
		_apuntar_partida()


# Al acabar lo que se este haciendo, y una vez por mucho que haya cambiado.
func _apuntar_partida() -> void:
	if not _por_guardar:
		_por_guardar = true
		_guardar_partida.call_deferred()


func _guardar_partida() -> void:
	_por_guardar = false
	if not combate.acabado:
		run.partida = CombateGuardado.guardar(combate, ia, cuentas)
		Progreso.guardar()


func _seguir_partida() -> void:
	hud.mensaje("SIGUES DONDE LO DEJASTE", 2.0)
	if combate.turno.bando in tablero.bandos_humanos:
		tablero.seguir_cadena()
	else:
		_al_cambiar_turno(combate.turno.numero, combate.turno.bando)


# El de cada rey que cuenta algo. Si el jefe lleva su objeto en ese sitio de
# la mesa, solo la cuenta, debajo.
func _montar_medidores(reyes: Dictionary) -> void:
	for m: MedidorPasiva in medidores:
		m.queue_free()
	medidores.clear()
	for b: String in reyes:
		var con_objeto: bool = b == Bando.NEGRAS and ambiente != null and ambiente.atrezo != null
		var m := MedidorPasiva.crear(String(reyes[b]), b, con_objeto)
		if m != null:
			_poner_bajo_los_carteles(m)
			m.montar(combate)
			medidores.append(m)


func es_jefe() -> bool:
	return run != null and bool(run.rival.get("es_jefe", false))


func _avisar_error(texto: String) -> void:
	hud.mensaje(texto)
	if texto == PanelTienda.SIN_ORO:
		hud.latir_oro()
	elif texto == "LIMITE DE PIEZAS POR TURNO":
		hud.latir_limite(false)
	elif texto == "LIMITE DE CARTAS POR TURNO":
		hud.latir_limite(true)
	Sonido.efecto("error")


func _conectar_sonidos() -> void:
	combate.accion_hecha.connect(func(_desde: Vector2i, _hasta: Vector2i, tipo: String) -> void:
		if tipo == Habilidades.ENCADENAR:
			Sonido.efecto("cerrojo")
		elif tipo == Habilidades.HILOS:
			Sonido.efecto("susurro"))
	combate.desplegada.connect(func(_c: Vector2i, p: Pieza) -> void:
		var def: PiezaDef = Catalogo.pieza(p.tipo)
		Sonido.efecto("desplegar", def.rareza if def != null else Rareza.COMUN))
	combate.coronada.connect(func(_c: Vector2i, _p: Pieza) -> void: Sonido.efecto("coronar"))
	combate.carta_usada.connect(func(_b: String, id: String) -> void:
		Sonido.efecto("hechizo", id))
	combate.tormenta.anillo_caido.connect(func(_a: int, _cs: Array[Vector2i]) -> void: Sonido.efecto("tormenta"))
	combate.rey_actua.connect(_sonar_rey)
	combate.erupcion.connect(func(_cs: Array[Vector2i]) -> void: Sonido.efecto("meteorito"))


func _sonar_rey(bando: String, _c: Vector2i) -> void:
	match combate.tablero.pasiva(bando):
		"carga":
			Sonido.efecto("galope")
		"sed_de_sangre":
			Sonido.efecto("latigazo", "", 0.85)


func _al_elegir_inventario(indice: int) -> void:
	if indice >= 0 and carta_grande != null:
		tablero.preparar_carta(-1)
		carta_grande.cerrar_carta()
	tablero.preparar_despliegue(indice)
	if indice >= 0 and tablero.casillas_despliegue().is_empty() and combate.economia.puede_desplegar_mas(combate.turno.bando):
		hud.mensaje("NO HAY SITIO PARA DESPLEGAR")
	elif indice >= 0 and not tablero.casillas_despliegue().is_empty():
		hud.mensaje("ELIGE UNA CASILLA JUNTO A TU REY", 0.8)


func _al_comprar_pieza(tipo: String, desde: Vector2) -> void:
	var color: Color = Rareza.COLOR[Catalogo.pieza(tipo).rareza]
	var indice: int = combate.economia.inventario[tienda.bando].size() - 1
	var este: Combate = combate
	var pieza := Sprite2D.new()
	pieza.name = "PiezaComprada"
	pieza.texture = FichaCombate.recortar(TableroVista.textura_de(Pieza.new(tipo, tienda.bando)))
	pieza.scale = Vector2.ONE * (37.0 / maxf(pieza.texture.get_width(), pieza.texture.get_height()))
	pieza.position = desde - Vector2(0, 15)
	pieza.z_index = 5
	hud.add_child(pieza)
	var inicio: Vector2 = pieza.position
	Fx.estallido(hud, desde, color, 12, 90.0)
	Fx.anillo(hud, desde, color, 25.0, 2.0, 0.3)
	var viaje := pieza.create_tween()
	viaje.tween_method(func(t: float) -> void:
		var destino: Vector2 = inventario.destino_piezas(indice)
		pieza.position = inicio.lerp(destino, t) - Vector2(0, sin(t * PI) * 55.0),
		0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	viaje.parallel().tween_property(pieza, "scale", pieza.scale * 0.55, 0.5)
	viaje.tween_callback(func() -> void:
		if este == combate:
			Fx.anillo(hud, inventario.destino_piezas(indice), color, 22.0, 2.0, 0.3)
		pieza.queue_free())


func _fin_turno() -> void:
	if combate.turno.bando in tablero.bandos_humanos:
		Sonido.efecto("boton")
		combate.terminar_turno()


func _al_jugar(_desde: Vector2i, hasta: Vector2i, comida: Pieza) -> void:
	Sonido.efecto("capturar" if comida != null else "mover")
	if comida != null:
		hud.desde_oro = centro_casilla(hasta)   # lo que se gane al comer sale de ahi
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


# El centro de una casilla en la pantalla.
func centro_casilla(c: Vector2i) -> Vector2:
	return tablero.to_global(tablero.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0)


func _al_cambiar_turno(_n: int, bando: String) -> void:
	if rival_al_azar and not bando in tablero.bandos_humanos and not combate.acabado:
		if practica_tutorial:
			_mover_rey_en_practica.call_deferred(combate)
		elif rival_pasivo:
			_pasar_rival.call_deferred(combate)
		else:
			_mover_rival()
	elif combate.tienda.mercado and bando == Bando.BLANCAS and not modo_tutorial:
		Guia.mostrar(self, "mercado")


func _mover_rey_en_practica(este: Combate) -> void:
	if este != combate or este.acabado or este.turno.bando != Bando.NEGRAS:
		return
	var rey: Vector2i = este.tablero.rey_de(Bando.NEGRAS)
	var destinos: Array[Vector2i] = este.jugadas(rey)
	for fila: int in [0, 1]:
		for destino: Vector2i in destinos:
			if (fila == 1 or destino.y == 0) and not este.tablero.hay_pieza(destino):
				este.jugar(rey, destino)
				return
	if not destinos.is_empty():
		este.jugar(rey, destinos[0])
	else:
		este.terminar_turno()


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
	var ronda: int = este.turno.numero
	if not await _esperar_rival(este, ronda, maxf(pausa_rival, fx_cartas.tiempo_sorteo())):
		return
	ia.comprar(este)
	ia.comprar_sobre(este)
	if ia.desplegar(este) > 0 and not await _esperar_rival(este, ronda):
		return
	if not await _cartas_rival(este, ronda):
		return
	while await _esperar_rival(este, ronda):
		var j: Array = ia.elegir_jugada(este)
		if j.is_empty() or not IARival.hacer(este, j):
			if este.cadena != Vector2i(-1, -1):
				este.terminar_cadena()
			else:
				este.terminar_turno()


# Las cartas del rival, de una en una: primero se ensena (AnuncioCarta) y,
# cuando se ha visto, hace su efecto. false si se acabo la partida.
func _cartas_rival(este: Combate, ronda: int) -> bool:
	var desde: int = 0
	while true:
		var e: Array = ia.elegir_carta(este, desde)
		if e.is_empty():
			return true
		var id: String = este.economia.cartas[ia.bando][e[0]]
		anunciar_carta(id)
		if not await _esperar_rival(este, ronda, AnuncioCarta.espera() if pausa_rival > 0.0 else 0.0):
			return false
		if este.usar_carta(e[0], e[1], e[2]):
			desde = e[0]
			if not await _esperar_rival(este, ronda, maxf(pausa_rival, fx_cartas.tiempo_sorteo())):
				return false
		else:
			desde = e[0] + 1
	return true


# Saltarse el turno humano puede enlazar dos turnos de la IA. La ronda
# distingue esos dos turnos aunque el bando no llegue a cambiar en pantalla.
func _esperar_rival(este: Combate, ronda: int, segundos: float = -1.0) -> bool:
	if este.acabado or este.turno.numero != ronda or este.turno.bando != ia.bando:
		return false
	return await _esperar(este, segundos) and este.turno.numero == ronda and este.turno.bando == ia.bando


# La carta del rival en grande sobre el tablero.
func anunciar_carta(id: String) -> void:
	var a := AnuncioCarta.new()
	a.name = "AnuncioCarta"
	hud.add_child(a)
	var lado: Vector2 = Vector2(combate.tablero.ancho, combate.tablero.alto) * TableroVista.LADO
	var esquina: Vector2 = tablero.to_global(Vector2.ZERO)
	a.ensenar(id, String(combate.reyes[combate.turno.bando]), Rect2(esquina, tablero.to_global(lado) - esquina))


# Pausa para que se vea al rival ('segundos', o pausa_rival). false si
# mientras tanto se acabo la partida o se empezo otra.
func _esperar(este: Combate, segundos: float = -1.0) -> bool:
	# Un Timer hijo: como la escena, se para con la pausa (el rival tambien
	# espera). Queda en _esperas hasta que acaba (ver _exit_tree).
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = maxf(pausa_rival if segundos < 0.0 else segundos, 0.001)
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
	var gana: bool = ganador != "" and (ganador in tablero.bandos_humanos or not rival_al_azar)
	if gana:
		tablero.celebrar()
		Sonido.cortinilla("victoria_jefe" if es_jefe() else "victoria", "victoria")
	else:
		Sonido.cortinilla("derrota")
	if modo_tutorial:
		return
	var textos: Dictionary = _textos_final(ganador, motivo)
	if run != null:   # antes de contar el resultado, que olvida al rival
		_contar_resultado(ganador)
	var vencido: Vector2i = TableroVista.SIN_CASILLA
	if ganador != "" and motivo == Combate.MOTIVO_MATE:
		vencido = combate.tablero.rey_de(Bando.contrario(ganador))
	if is_instance_valid(gambits_activos):
		gambits_activos.queue_free()
	hud.callar()
	cierre = CierreCombate.abrir(self, gana, textos, vencido)
	cierre.seguir.connect(_al_pulsar_final)


# En la run el resultado cuenta en cuanto se acaba la partida.
func _contar_resultado(ganador: String) -> void:
	run.sumar_cuentas(cuentas.datos)
	run.partida = {}
	if ganador == "":
		run.en_tablas = true
	elif ganador == Bando.BLANCAS:   # en la run tu eres las blancas
		if String(run.ganar()["jefe"]) != "":
			Sonido.efecto("jefe_vencido")
			Encrucijada.abrir_en_tienda = run.activa   # con las medallas recien ganadas
	else:
		run.perder()
	Progreso.guardar()


func _textos_final(ganador: String, motivo: String) -> Dictionary:
	var t := {"estado": "", "titulo": "", "detalle": "", "boton": "OTRA PARTIDA"}
	match motivo:
		Combate.MOTIVO_MATE:
			t["titulo"] = "JAQUE MATE"
		Combate.MOTIVO_TORMENTA:
			t["titulo"] = "LA TORMENTA SE LO HA LLEVADO"
		Combate.MOTIVO_REY_CAIDO:
			t["titulo"] = "REY CAÍDO"
		_:
			t["titulo"] = "TABLAS"
	if ganador == "":
		t["estado"] = "NADIE PUEDE MOVER"
	elif not rival_al_azar:
		t["estado"] = "GANAN LAS BLANCAS" if ganador == Bando.BLANCAS else "GANAN LAS NEGRAS"
	else:
		t["estado"] = "HAS GANADO" if ganador in tablero.bandos_humanos else "HAS PERDIDO"
	if run != null:
		var nombre: String = tr(String(run.rival["nombre"]))
		if ganador == "":
			t["boton"] = "SEGUIR"
		elif ganador == Bando.BLANCAS:
			t["detalle"] = Rivales.has_vencido_a(nombre)
			t["boton"] = "SEGUIR" if es_jefe() else "RECOGER RECOMPENSA"
		else:
			t["detalle"] = tr("RIVAL ALCANZADO: %s") % nombre.to_upper()
			t["boton"] = "VER RESUMEN"
	for k: String in t:
		t[k] = tr(t[k])
	return t


func _al_pulsar_final() -> void:
	if run == null:
		nueva_partida()
	else:
		Ui.ir_a(self, ENCRUCIJADA)


# Esc: pausa.
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		pausar()


# La pausa es la pantalla de opciones con SALIR AL MENU y SEGUIR, en una
# capa encima de todo. Con el juego en pausa la escena ya no recibe teclas:
# el Esc que la quita lo recoge el panel (PROCESS_MODE_ALWAYS).
func pausar() -> void:
	if pausa != null:
		return
	Sonido.efecto("boton")
	get_tree().paused = true
	pausa = CanvasLayer.new()
	pausa.name = "Pausa"
	pausa.layer = 10
	pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pausa)
	var nota: String = "SI SALES, AL VOLVER SIGUES DONDE LO DEJAS" if run != null else ""
	var panel := PanelOpciones.new(true, nota)
	panel.cerrado.connect(seguir)
	panel.salir.connect(salir_al_menu)
	pausa.add_child(panel)


func seguir() -> void:
	if pausa != null:
		pausa.queue_free()
		pausa = null
	get_tree().paused = false


func salir_al_menu() -> void:
	seguir()
	Progreso.guardar()
	Ui.ir_a(self, MENU)


# Tus sobres se abren en grande (AperturaSobre), uno tras otro; el del
# rival solo suena.
func _al_abrir_sobre(bando: String, sobre: String, ids: Array[String]) -> void:
	if not bando in tablero.bandos_humanos or PanelTienda.textura_sobre(sobre) == null:
		Sonido.efecto("abrir_sobre")
		return
	_por_abrir.append([sobre, ids, tienda.dibujo_comprado()])
	if apertura == null:
		_abrir_siguiente()


func _abrir_siguiente() -> void:
	if _por_abrir.is_empty():
		return
	var s: Array = _por_abrir.pop_front()
	_montar_apertura()
	apertura.abrir(PanelTienda.textura_sobre(String(s[0])), s[1], s[2])


# Las de la bandeja, a la mesa.
func _sacar_bandeja(desde: Vector2) -> void:
	if apertura != null:
		return
	var ids: Array[String] = []
	ids.assign(combate.economia.bandeja[cartas.bando])
	_montar_apertura()
	apertura.ensenar(ids, desde)


func _montar_apertura() -> void:
	tablero.preparar_carta(-1)
	carta_grande.cerrar_carta()
	inventario.cerrar()
	apertura = AperturaSobre.new()
	apertura.name = "Apertura"
	apertura.combate = combate
	apertura.bando = cartas.bando
	hud.add_child(apertura)
	hud.move_child(apertura, hud.get_node("Mensaje").get_index())   # los avisos, por encima
	var mesa: MesaCartas = apertura.mesa
	mesa.al_inventario = inventario.destino_cartas()
	mesa.a_la_bandeja = bandeja.get_global_rect().get_center()
	mesa.aviso.connect(_avisar_error)
	mesa.vendida.connect(func(desde: Vector2) -> void: hud.desde_oro = desde)
	mesa.usar.connect(func(id: String) -> void:
		_usar_carta((combate.economia.cartas[cartas.bando] as Array).rfind(id)))
	apertura.cerrada.connect(func() -> void:
		apertura = null
		_abrir_siguiente())
