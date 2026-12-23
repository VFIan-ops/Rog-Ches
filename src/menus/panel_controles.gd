class_name PanelControles
extends CapaMenu

# =========================================================
#  CONTROLES (desde Opciones, tambien en la pausa): los atajos del combate
#  con su tecla, en dos columnas (las acciones y los seis huecos del
#  inventario). Pulsar la placa de uno espera la tecla nueva (Esc cancela);
#  si ya era de otro atajo, se intercambian (Ajustes.asignar_tecla).
#  Debajo, lo que no se cambia: Esc y el clic derecho. RESTAURAR CONTROLES
#  vuelve a las de siempre.
# =========================================================

const ATAJOS: Dictionary = preload("res://src/autoload/ajustes.gd").ATAJOS
const TEXTOS := {
	"pasar_turno": "TERMINAR EL TURNO",
	"cambiar_tienda": "REROLL DE LA TIENDA",
	"inventario": "ABRIR EL INVENTARIO Y CAMBIAR DE PESTAÑA",
	"usar": "USAR LA CARTA ABIERTA",
	"vender": "VENDER LO ELEGIDO O BAJO EL RATÓN",
	"cerrar": "CERRAR LA CARTA ABIERTA",
	"misiones": "FIJAR EL CUADRO DE MISIONES",
	"bandeja": "ABRIR O RECOGER LA BANDEJA",
	"registro": "ABRIR Y CERRAR EL REGISTRO",
}
const HUECO := "ELEGIR UN HUECO DEL INVENTARIO"
const FIJOS := [
	["ESC", "ABRIR Y CERRAR LOS AJUSTES"],
	["CLIC DERECHO", "SOLTAR LA PIEZA SELECCIONADA (EN EL TABLERO)"],
]
# Las dos columnas: donde empiezan y lo ancho de su texto. La placa de la
# tecla va detras.
const COLUMNAS: Array[Vector2] = [Vector2(56, 420), Vector2(636, 330)]
const POR_COLUMNA := 8   # las acciones; en la otra, la ultima y los huecos
const PLACA_TECLA := Vector2(120, 40)
const ENTRE_TEXTO_Y_PLACA := 10.0
const Y_FILAS := 124.0
const ENTRE_FILAS := 43.0
const LETRA := 18
const LETRA_MINIMA := 12
const Y_PIE := 548.0

var esperando: String = ""   # el atajo que espera su tecla nueva ("" = ninguno)


func _init() -> void:
	super("Controles")


func _ready() -> void:
	_montar()


func _montar() -> void:
	_vaciar()
	if esperando != "":
		titulo("CONTROLES", "PULSA UNA TECLA PARA ASIGNARLA. ESC CANCELA.", Ui.ORO)
	else:
		titulo("CONTROLES", "HAZ CLIC EN UNA TECLA PARA CAMBIARLA")
	var aj: Node = get_node_or_null("/root/Ajustes")
	var atajos: Array = ATAJOS.keys()
	for n: int in atajos.size():
		var atajo: String = atajos[n]
		var col: Vector2 = COLUMNAS[0 if n < POR_COLUMNA else 1]
		var y: float = Y_FILAS + float(n if n < POR_COLUMNA else n - POR_COLUMNA) * ENTRE_FILAS
		_texto_que_quepa(texto_de(atajo), Rect2(col.x, y, col.y, PLACA_TECLA.y))
		var nombre: String = "..." if atajo == esperando or aj == null else String(aj.call("nombre_tecla", atajo))
		var caja := Rect2(Vector2(col.x + col.y + ENTRE_TEXTO_Y_PLACA, y), PLACA_TECLA)
		var b := placa(nombre, esperar.bind(atajo), "Tecla_" + atajo, caja, Ui.ORO if atajo == esperando else Color.WHITE)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # nombres de teclas
	var y_fijos: float = Y_FILAS + POR_COLUMNA * ENTRE_FILAS + 8.0
	for i: int in FIJOS.size():
		var linea: String = tr(String(FIJOS[i][0])) + "  ·  " + tr(String(FIJOS[i][1]))
		rotulo(linea, Rect2(0, y_fijos + i * 26.0, ANCHO, 24), 16, SUAVE)
	placa("RESTAURAR CONTROLES", restablecer, "Restaurar", Rect2(CX - 330, Y_PIE, 320, PLACA.y), Ui.ORO)
	placa("VOLVER", cerrar, "Volver", Rect2(CX + 10, Y_PIE, 320, PLACA.y))


func texto_de(atajo: String) -> String:
	if atajo.begins_with("hueco_"):
		return tr(HUECO) + " " + atajo.trim_prefix("hueco_")
	return tr(String(TEXTOS.get(atajo, atajo)))


# El texto de una fila, en una linea: si no cabe (otro idioma), mas pequeno.
func _texto_que_quepa(texto: String, caja: Rect2) -> Label:
	var l := rotulo(texto, caja, LETRA, Color.WHITE, false)
	var tam: int = LETRA
	while tam > LETRA_MINIMA and l.get_minimum_size().x > caja.size.x:
		tam -= 1
		l.add_theme_font_size_override("font_size", tam)
	return l


# La placa de un atajo: espera su tecla nueva.
func esperar(atajo: String) -> void:
	esperando = atajo
	_montar()


func restablecer() -> void:
	var aj: Node = get_node_or_null("/root/Ajustes")
	if aj != null:
		aj.call("restablecer_teclas")
	esperando = ""
	_montar()


# Esperando una tecla, la siguiente que se pulse es la nueva (Esc cancela).
# Antes que nadie: que no la recoja otra cosa.
func _input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if esperando == "" or k == null or not k.pressed or k.echo:
		return
	get_viewport().set_input_as_handled()
	if k.keycode == KEY_ESCAPE:
		esperando = ""
		_montar()
		return
	pulsar_tecla(k.keycode)


func pulsar_tecla(codigo: Key) -> void:
	var aj: Node = get_node_or_null("/root/Ajustes")
	if aj != null and bool(aj.call("asignar_tecla", esperando, codigo)):
		esperando = ""
		_montar()
