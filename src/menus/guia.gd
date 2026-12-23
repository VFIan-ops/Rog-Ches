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
		"CADA RIVAL LUCHA EN SU CAMPO: SU TABLERO Y SU TERRENO, CON SU REGLA. MÍRALO EN SU FICHA.",
		"CADA POCOS COMBATES TOCA UN JEFE: SI LO VENCES, DESBLOQUEAS SU REY.",
		"SI PIERDES UN COMBATE, LA RUN SE ACABA."],
	"premio": ["LOS PREMIOS",
		"AL GANAR ELIGES TU PREMIO: PIEZAS PARA TU TIENDA, CARTAS PARA TU MAZO O GAMBITS.",
		"LO QUE GANES SOLO DURA ESTA RUN.",
		"LAS MEDALLAS SÍ SE QUEDAN PARA SIEMPRE."],
	"derrota": ["LA RUN HA TERMINADO",
		"HAS PERDIDO A TU REY. CONSERVAS LAS MEDALLAS Y LO QUE YA HABÍAS DESBLOQUEADO."],
	"tablas": ["TABLAS",
		"PUEDES PAGAR MEDALLAS PARA REPETIR EL COMBATE CONTRA EL MISMO RIVAL."],
	"tienda": ["LA TIENDA DE MEDALLAS",
		"CON LAS MEDALLAS COMPRAS COSAS PARA SIEMPRE: PIEZAS, CARTAS, GAMBITS Y REYES.",
		"LO QUE COMPRES ENTRA EN TODAS TUS RUNS.",
		"SI NO TE GUSTA NADA, CAMBIA LAS OFERTAS POR 1 MEDALLA."],
	"combate": ["EL COMBATE",
		"EMPIEZAS SOLO CON TU REY. COMPRA PIEZAS EN LA TIENDA (DERECHA) Y DESPLIÉGALAS DESDE EL INVENTARIO (BAJO EL TABLERO, O CON SU TECLA) JUNTO A TU REY.",
		"CADA TURNO: UN MOVIMIENTO NORMAL Y UNO DE INFANTERÍA PARA LAS PIEZAS COMUNES.",
		"ARRIBA, EN EL PERGAMINO, TIENES TRES MISIONES: CÚMPLELAS Y GANAS ORO.",
		"GANA CON JAQUE MATE. DESDE LA RONDA 30, LA TORMENTA CIERRA EL TABLERO.",
		"EL REGISTRO (EL LIBRO DE LA BARRA) CUENTA LO QUE HA IDO PASANDO. ESC PARA PAUSAR."],
	"mercado": ["EL MERCADO NEGRO",
		"ABRE CUATRO TURNOS DE CADA SEIS, AL LADO DE LOS SOBRES.",
		"NO PIDE ORO: ENTREGAS PIEZAS TUYAS Y RECIBES UNA MEJOR. DEBAJO PONE CUÁNTAS Y CUÁLES.",
		"SALEN DE TU INVENTARIO Y, SI FALTAN, DEL TABLERO.",
		"AQUÍ SALEN PIEZAS QUE LA TIENDA NO VENDE NUNCA."],
	"coleccion": ["LA COLECCIÓN",
		"AQUÍ ESTÁ TODO LO DEL JUEGO: REYES, PIEZAS, CARTAS Y GAMBITS.",
		"PASA EL RATÓN POR ENCIMA PARA VER QUÉ HACE Y SI YA LO TIENES."],
}

# Las pruebas las apagan para que no salgan en medio.
static var activas: bool = true
# Mientras haya una abierta, los atajos del combate no hacen nada.
const GRUPO := "guias"


static func vista(id_guia: String) -> bool:
	return id_guia in Progreso.guias_vistas


static func mostrar(padre: Node, id_guia: String) -> Guia:
	if not activas or vista(id_guia) or not GUIAS.has(id_guia):
		return null
	Progreso.guias_vistas.append(id_guia)
	Progreso.guardar()
	var g := Guia.new(id_guia)
	padre.add_child(g)
	Sonido.efecto("guia")
	return g


const ANCHO := 640.0

var id: String = ""


func _init(p_id: String = "") -> void:
	id = p_id
	name = "Guia"
	add_to_group(GRUPO)
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


# Velo oscuro y, en medio, una placa de madera con el marco dorado fino: el
# titulo en oro, las lineas y ENTENDIDO en una placa de piedra. La madera
# sigue al tamano del texto.
func _ready() -> void:
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.04, 0.08, 0.72)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(velo)
	var madera: Control = ArteCombate.placa_madera(Vector2(ANCHO, 200))
	velo.add_child(madera)
	var panel := PanelContainer.new()
	var margen := StyleBoxEmpty.new()
	margen.set_content_margin_all(28)
	margen.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", margen)
	velo.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	panel.add_child(caja)
	var datos: Array = GUIAS.get(id, ["", ""])
	caja.add_child(CapaMenu.contorno(Ui.texto(String(datos[0]), 32, Ui.ORO, true)))
	for i: int in range(1, datos.size()):
		var l := ArteCombate.texto(String(datos[i]), 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(ANCHO - 56, 0)
		caja.add_child(l)
	var b := Ui.boton("ENTENDIDO", cerrar, "Entendido")
	Ui.piedra(b, 20)
	b.custom_minimum_size = Vector2(240, 46)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caja.add_child(b)
	var colocar := func() -> void:
		panel.position = ((velo.size - panel.size) / 2.0).round()
		madera.position = panel.position
		madera.size = panel.size
	panel.resized.connect(colocar)
	velo.resized.connect(colocar)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cerrar()


func cerrar() -> void:
	if is_queued_for_deletion():
		return
	cerrada.emit()
	queue_free()
