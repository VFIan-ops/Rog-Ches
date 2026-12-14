class_name Guia
extends CanvasLayer

# =========================================================
#  GUIAS: un cartel corto que explica una pantalla la PRIMERA vez
#  que la ves. Se cierra con ENTENDIDO (o Esc) y no vuelve a salir: las
#  vistas se guardan en Progreso.guias_vistas. En Opciones, VOLVER A VER
#  LAS GUIAS las borra.
#
#  Uso: Guia.mostrar(nodo, "encrucijada"). Devuelve la guia, o null si ya
#  estaba vista (o si las guias estan apagadas: las pruebas las apagan).
# =========================================================

signal cerrada

# id -> [titulo, lineas...]
const GUIAS := {
	"encrucijada": ["LA RUN",
		"ELIGE UN REY Y EMPIEZA UNA RUN: UNA SERIE DE COMBATES SEGUIDOS.",
		"EN CADA PASO ELIGES ENTRE 3 RIVALES. MÁS AMENAZA, MEJOR PREMIO.",
		"CADA POCOS COMBATES TOCA UN JEFE: SI LO VENCES, DESBLOQUEAS SU REY.",
		"SI PIERDES UN COMBATE, LA RUN SE ACABA."],
	"premio": ["LOS PREMIOS",
		"AL GANAR ELIGES TU PREMIO: PIEZAS PARA TU TIENDA, CARTAS PARA TU MAZO O GAMBITS.",
		"LO QUE GANES SOLO DURA ESTA RUN.",
		"LAS MEDALLAS SÍ SE QUEDAN PARA SIEMPRE."],
	"tienda": ["LA TIENDA DE MEDALLAS",
		"CON LAS MEDALLAS COMPRAS COSAS PARA SIEMPRE: PIEZAS, CARTAS, GAMBITS Y REYES.",
		"LO QUE COMPRES ENTRA EN TODAS TUS RUNS.",
		"SI NO TE GUSTA NADA, CAMBIA LAS OFERTAS POR 1 MEDALLA."],
	"combate": ["EL COMBATE",
		"EMPIEZAS SOLO CON TU REY. COMPRA PIEZAS EN LA TIENDA (DERECHA) Y DESPLIÉGALAS JUNTO A TU REY.",
		"CADA TURNO: UN MOVIMIENTO NORMAL Y UNO DE INFANTERÍA PARA LAS PIEZAS COMUNES.",
		"GANA CON JAQUE MATE. DESDE LA RONDA 30, LA TORMENTA CIERRA EL TABLERO.",
		"ESC PARA PAUSAR."],
	"coleccion": ["LA COLECCIÓN",
		"AQUÍ ESTÁ TODO LO DEL JUEGO: REYES, PIEZAS, CARTAS Y GAMBITS.",
		"PULSA CUALQUIERA PARA VER QUÉ HACE Y SI YA LO TIENES."],
}

# Las pruebas las apagan para que no salgan en medio.
static var activas: bool = true


static func vista(id: String) -> bool:
	return id in Progreso.guias_vistas


static func mostrar(padre: Node, id: String) -> Guia:
	if not activas or vista(id) or not GUIAS.has(id):
		return null
	Progreso.guias_vistas.append(id)
	Progreso.guardar()
	var g := Guia.new(id)
	padre.add_child(g)
	Sonido.efecto("guia")
	return g


var id: String = ""


func _init(p_id: String = "") -> void:
	id = p_id
	name = "Guia"
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.02, 0.03, 0.7)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(velo)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.13, 0.07, 0.08)
	estilo.set_border_width_all(2)
	estilo.border_color = Ui.ORO
	panel.add_theme_stylebox_override("panel", estilo)
	velo.add_child(panel)
	var margen := MarginContainer.new()
	for lado: String in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 22)
	panel.add_child(margen)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	margen.add_child(caja)
	var datos: Array = GUIAS.get(id, ["", ""])
	caja.add_child(Ui.texto(String(datos[0]), 28, Ui.ORO, true))
	for i: int in range(1, datos.size()):
		var l := Ui.texto(String(datos[i]), 16, Ui.CREMA, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(576, 0)
		caja.add_child(l)
	var b := Ui.boton("ENTENDIDO", cerrar, "Entendido")
	b.custom_minimum_size = Vector2(200, 44)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caja.add_child(b)
	var centrar := func() -> void:
		panel.position = ((velo.size - panel.size) / 2.0).round()
	panel.resized.connect(centrar)
	velo.resized.connect(centrar)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cerrar()


func cerrar() -> void:
	if is_queued_for_deletion():
		return
	cerrada.emit()
	queue_free()
