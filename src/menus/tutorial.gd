class_name Tutorial
extends Node

# =========================================================
#  EL TUTORIAL: seis lecciones cortas sobre un combate de verdad
#  (combate.tscn en modo_tutorial: el rival no hace nada). En una placa
#  encima de la ficha se dice el paso y lo que hay que hacer; en cuanto se
#  cumple sale "¡BIEN!" y se pasa a la siguiente.
#
#  Cada leccion: texto, montaje (null = sigue la misma partida) y una
#  comprobacion sobre el estado del combate (cumplida()), estatica para
#  poder probarla sin pantalla.
#
#  Al acabar: Progreso.tutorial_hecho = true y se guarda (el menu deja de
#  recomendarlo). Esc pausa como en cualquier combate y desde la pausa se
#  sale al menu. En la leccion de comprar se da oro de sobra (ORO_EXTRA)
#  para que se pueda elegir cualquier pieza de la tienda.
# =========================================================

const COMBATE := "res://src/combate/combate.tscn"
const MENU := "res://src/menus/menu_principal.tscn"
const ENCRUCIJADA := "res://src/run/encrucijada.tscn"
const PIEZAS_TIENDA: Array[String] = ["peon", "caballo", "alfil"]
const ORO_EXTRA := 80
const ESPERA := 1.3   # lo que dura el "¡BIEN!" antes del paso siguiente

# El orden de las lecciones; el texto de cada una esta en TEXTOS.
const LECCIONES: Array[String] = ["rey", "comprar", "desplegar", "infanteria", "capturar", "mate"]
const TEXTOS := {
	"rey": "EMPIEZAS SOLO CON TU REY, ABAJO. PULSA SOBRE ÉL Y MUÉVELO A UNA CASILLA MARCADA.",
	"comprar": "TODO LO DEMÁS SE COMPRA CON ORO. PULSA UNA PIEZA DE LA TIENDA (ARRIBA A LA DERECHA) PARA COMPRARLA.",
	"desplegar": "LO COMPRADO VA A TU INVENTARIO: ÁBRELO BAJO EL TABLERO (O CON SU TECLA), PULSA LA PIEZA Y LUEGO UNA CASILLA JUNTO A TU REY.",
	"infanteria": "CADA TURNO TIENES UN MOVIMIENTO NORMAL Y OTRO DE INFANTERÍA, SOLO PARA PIEZAS COMUNES COMO EL PEÓN. MUEVE EL PEÓN Y TAMBIÉN EL REY.",
	"capturar": "PARA CAPTURAR, MUEVE A LA CASILLA DE UNA PIEZA RIVAL. CÓMETE EL CABALLO NEGRO CON TU TORRE.",
	"mate": "GANAS CON JAQUE MATE: EL REY RIVAL ATACADO Y SIN ESCAPATORIA. DA MATE CON TU REINA.",
}


# El tablero con el que empieza cada leccion (null: sigue la partida).
static func montaje(leccion: String) -> TableroEstado:
	var t := TableroEstado.new(8, 8)
	match leccion:
		"rey":
			return Montajes.inicio()
		"infanteria":
			t.colocar(Vector2i(3, 7), "rey", Bando.BLANCAS)
			t.colocar(Vector2i(0, 6), "peon", Bando.BLANCAS)
			t.colocar(Vector2i(3, 0), "rey", Bando.NEGRAS)
		"capturar":
			t.colocar(Vector2i(3, 7), "rey", Bando.BLANCAS)
			t.colocar(Vector2i(0, 7), "torre", Bando.BLANCAS)
			t.colocar(Vector2i(0, 2), "caballo", Bando.NEGRAS)
			t.colocar(Vector2i(7, 0), "rey", Bando.NEGRAS)
		"mate":
			t.colocar(Vector2i(1, 2), "rey", Bando.BLANCAS)
			t.colocar(Vector2i(2, 6), "reina", Bando.BLANCAS)
			t.colocar(Vector2i(0, 0), "rey", Bando.NEGRAS)
		_:
			return null
	return t


# ¿Se ha hecho lo que pide la leccion?
static func cumplida(leccion: String, c: Combate) -> bool:
	var t: TableroEstado = c.tablero
	match leccion:
		"rey":
			return t.rey_de(Bando.BLANCAS) != Vector2i(3, 7)
		"comprar":
			return not c.economia.items(Bando.BLANCAS).is_empty() or _piezas_blancas(t) > 0
		"desplegar":
			return _piezas_blancas(t) > 0
		"infanteria":
			var peon: Pieza = t.pieza_en(Vector2i(0, 6))
			var peon_movido: bool = peon == null or peon.tipo != "peon"
			return peon_movido and t.rey_de(Bando.BLANCAS) != Vector2i(3, 7)
		"capturar":
			for cas: Vector2i in t.casillas_de(Bando.NEGRAS):
				if t.pieza_en(cas).tipo == "caballo":
					return false
			return true
		"mate":
			return c.acabado and c.ganador == Bando.BLANCAS
	return false


# Piezas blancas en el tablero sin contar el rey.
static func _piezas_blancas(t: TableroEstado) -> int:
	var n: int = 0
	for cas: Vector2i in t.casillas_de(Bando.BLANCAS):
		if t.pieza_en(cas).tipo != "rey":
			n += 1
	return n


var escena: CombateEscena
var paso: int = 0
var acabado: bool = false
var _esperando: bool = false
var _capa: CanvasLayer
var _titulo: Label
var _texto: Label
var _final: Control = null


func _ready() -> void:
	if not Progreso.cargado:
		Progreso.cargar()
	CombateEscena.forzar_libre = true
	escena = (load(COMBATE) as PackedScene).instantiate() as CombateEscena
	escena.modo_tutorial = true
	escena.piezas_tienda.assign(PIEZAS_TIENDA)
	add_child(escena)
	# fuera los desplegables de reyes y los huecos de gambits
	for n: Node in escena.hud.get_children():
		if n.name == "Reyes" or String(n.name).begins_with("Gambits_"):
			n.hide()
	# la leccion va en una placa encima de la ficha
	_capa = CanvasLayer.new()
	_capa.name = "TutorialCapa"
	_capa.layer = 5
	add_child(_capa)
	var r: Rect2 = Disposicion.FICHA
	var placa: Control = ArteCombate.placa_madera(r.size)
	placa.position = r.position
	_capa.add_child(placa)
	_titulo = _cartel(Rect2(r.position + Vector2(14, 10), Vector2(r.size.x - 28, 30)), 20)
	_texto = _cartel(Rect2(r.position + Vector2(14, 46), Vector2(r.size.x - 28, r.size.y - 58)), 16)
	_texto.add_theme_color_override("font_color", ArteCombate.CREMA)
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	empezar_leccion(0)


func _cartel(caja: Rect2, tam: int) -> Label:
	var l := Ui.texto("", tam, Ui.ORO, true)
	l.position = caja.position
	l.size = caja.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(l)
	return l


func leccion() -> String:
	return LECCIONES[paso]


func empezar_leccion(i: int) -> void:
	paso = i
	_esperando = false
	var m: TableroEstado = montaje(leccion())
	if m != null:
		escena.nueva_partida(m)
	if leccion() == "comprar":
		escena.combate.economia.ganar(Bando.BLANCAS, ORO_EXTRA)
		escena.hud.refrescar()
	_titulo.text = tr("TUTORIAL - PASO %d DE %d") % [paso + 1, LECCIONES.size()]
	_texto.text = tr(TEXTOS[leccion()])


func _process(_d: float) -> void:
	if acabado or _esperando or escena == null or escena.combate == null:
		return
	if cumplida(leccion(), escena.combate):
		superada()


# La leccion en curso esta hecha: "¡BIEN!" y a la siguiente.
func superada() -> void:
	_esperando = true
	escena.hud.mensaje("¡BIEN!", ESPERA)
	await get_tree().create_timer(ESPERA, false).timeout
	if not is_inside_tree() or acabado:
		return
	siguiente()


func siguiente() -> void:
	if paso + 1 < LECCIONES.size():
		empezar_leccion(paso + 1)
	else:
		terminar()


func terminar() -> void:
	acabado = true
	Progreso.tutorial_hecho = true
	Progreso.guardar()
	# Con el cartel puesto, Esc ya no pausa el combate de debajo: la pausa
	# quedaria tapada y los botones del cartel no responderian.
	escena.set_process_unhandled_input(false)
	_texto.text = ""
	_final = ColorRect.new()
	_final.name = "Fin"
	(_final as ColorRect).color = Color(0.05, 0.02, 0.03, 0.85)
	_final.set_anchors_preset(Control.PRESET_FULL_RECT)
	_final.mouse_filter = Control.MOUSE_FILTER_STOP
	var capa_fin := CanvasLayer.new()
	capa_fin.layer = 15
	add_child(capa_fin)
	capa_fin.add_child(_final)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 14)
	_final.add_child(caja)
	caja.add_child(Ui.texto("¡TUTORIAL COMPLETADO!", 40, Ui.ORO, true))
	for linea: String in ["YA SABES LO BÁSICO. EL RESTO LO IRÁS VIENDO EN LA RUN:",
			"CARTAS, GAMBITS, PIEZAS ESPECIALES Y REYES CON PODERES.",
			"CADA PANTALLA NUEVA TE LO EXPLICA LA PRIMERA VEZ."]:
		caja.add_child(Ui.texto(linea, 18, Ui.CREMA, true))
	for b: Button in [Ui.boton("EMPEZAR UNA RUN", ir_a_la_run, "EmpezarRun"),
			Ui.boton("VOLVER AL MENÚ", salir_al_menu, "VolverMenu")]:
		b.custom_minimum_size = Vector2(280, 48)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		caja.add_child(b)


func ir_a_la_run() -> void:
	get_tree().paused = false
	Ui.ir_a(self, ENCRUCIJADA)


func salir_al_menu() -> void:
	get_tree().paused = false
	Ui.ir_a(self, MENU)
