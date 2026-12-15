class_name Tecla
extends Control

# =========================================================
#  LA TECLA DE UN ATAJO, dibujada como una de verdad: marfil, con borde,
#  la sombra debajo (sobresale) y el nombre dentro. ESPACIO es ancha y
#  lleva el simbolo de espacio. Dice la tecla que tenga el atajo en Ajustes
#  y cambia sola si se cambia en CONTROLES. No coge el raton.
#
#  Donde va (sitio):
#    LIBRE      la coloca su contenedor (la pestana del inventario)
#    DENTRO     dentro del boton, pegada a su borde derecho; el texto del
#               boton se corre a la izquierda para dejarle sitio (sin que
#               el boton crezca si ya cabia)
#    ESQUINA    arriba a la izquierda (los huecos del inventario)
#    IZQUIERDA  fuera, a la izquierda de lo que se ve del boton (el de
#               cambiar la tienda)
# =========================================================

enum { LIBRE, DENTRO, ESQUINA, IZQUIERDA }

const ALTO := 13.0
const SOMBRA := 2.0
const LETRA := 8
const ANCHO_ESPACIO := 30.0
const MARGEN := 8.0
const HUECO_TEXTO := 4.0   # entre el texto del boton y la tecla (DENTRO)
const ESTADOS: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]
const CARA := Color(0.95, 0.9, 0.78)
const BORDE := Color(0.27, 0.16, 0.08)
const COLOR_SOMBRA := Color(0.08, 0.05, 0.03, 0.85)
const SIMBOLO := Color(0.2, 0.12, 0.06)

var atajo: String = ""
var sitio: int = LIBRE
var texto: String = ""
var _reservado: float = 0.0   # el sitio que se le ha dejado en el boton (DENTRO)
var _margen_derecho: Dictionary = {}   # el de cada estado del boton antes de la tecla


func _init(p_atajo: String = "", p_sitio: int = LIBRE) -> void:
	atajo = p_atajo
	sitio = p_sitio
	name = "Tecla"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# La pone en el boton, en su sitio.
static func en(b: Control, p_atajo: String, p_sitio: int) -> Tecla:
	var t := Tecla.new(p_atajo, p_sitio)
	b.add_child(t)
	return t


func _ready() -> void:
	var aj: Node = get_node_or_null("/root/Ajustes")
	if aj != null:
		aj.connect("teclas_cambiadas", actualizar)
	var padre := get_parent() as Control
	if padre != null and sitio != LIBRE:
		padre.resized.connect(_colocar)
	actualizar()


func es_espacio() -> bool:
	var aj: Node = get_node_or_null("/root/Ajustes")
	return aj != null and int(aj.call("tecla", atajo)) == KEY_SPACE


func actualizar() -> void:
	var aj: Node = get_node_or_null("/root/Ajustes")
	texto = String(aj.call("nombre_tecla", atajo)) if aj != null else atajo
	var ancho: float = ANCHO_ESPACIO
	if not es_espacio():
		ancho = maxf(ALTO, _fuente().get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x + 6.0)
	custom_minimum_size = Vector2(ancho, ALTO + SOMBRA)
	size = custom_minimum_size
	_colocar()
	queue_redraw()


func _colocar() -> void:
	var padre := get_parent() as Control
	if padre == null:
		return
	match sitio:
		DENTRO:
			if padre is Button:
				_reservar(padre as Button, size.x + MARGEN)
			position = Vector2(padre.size.x - size.x - MARGEN, roundf((padre.size.y - ALTO) / 2.0))
		ESQUINA:
			position = Vector2(3, 2)
		IZQUIERDA:
			var izq: float = (padre as Button).get_theme_stylebox("normal").get_margin(SIDE_LEFT) if padre is Button else 0.0
			position = Vector2(izq - size.x - 3.0, roundf((padre.size.y - ALTO) / 2.0))


# Corre el texto del boton para que no pise la tecla: el margen derecho de
# todos sus estados llega hasta ella, y nunca es menos del que tenia. Se
# apunta antes: al cambiar el estilo el boton puede cambiar de tamano y
# volver a llamar aqui.
func _reservar(b: Button, ancho: float) -> void:
	if is_equal_approx(ancho, _reservado):
		return
	_reservado = ancho
	for estado: String in ESTADOS:
		var s: StyleBox = b.get_theme_stylebox(estado)
		if s == null:
			continue
		if not _margen_derecho.has(estado):
			_margen_derecho[estado] = s.get_margin(SIDE_RIGHT)
		var propia: StyleBox = s.duplicate()
		propia.content_margin_right = maxf(float(_margen_derecho[estado]), ancho + HUECO_TEXTO)
		b.add_theme_stylebox_override(estado, propia)


func _fuente() -> Font:
	return get_theme_default_font()


# Con las esquinas un poco redondeadas y sin suavizar, como el pixel art.
static func _caja(fondo: Color, borde: Color) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = fondo
	c.border_color = borde
	c.set_border_width_all(1 if borde.a > 0.0 else 0)
	c.set_corner_radius_all(2)
	c.anti_aliasing = false
	return c


func _draw() -> void:
	var ancho: float = size.x
	draw_style_box(_caja(COLOR_SOMBRA, Color.TRANSPARENT), Rect2(0, SOMBRA, ancho, ALTO))
	draw_style_box(_caja(CARA, BORDE), Rect2(0, 0, ancho, ALTO))
	if es_espacio():
		# una raya con dos patitas hacia arriba
		var y: float = ALTO - 4.0
		var x0: float = 8.0
		var x1: float = ancho - 8.0
		draw_line(Vector2(x0, y), Vector2(x1, y), SIMBOLO, 1.0)
		draw_line(Vector2(x0, y), Vector2(x0, y - 3.0), SIMBOLO, 1.0)
		draw_line(Vector2(x1, y), Vector2(x1, y - 3.0), SIMBOLO, 1.0)
		return
	var f: Font = _fuente()
	var w: float = f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x
	var base := Vector2(roundf((ancho - w) / 2.0), roundf((ALTO - f.get_height(LETRA)) / 2.0 + f.get_ascent(LETRA)))
	draw_string(f, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, SIMBOLO)
