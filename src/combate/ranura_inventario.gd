class_name RanuraInventario
extends Control

# =========================================================
#  UN HUECO DEL INVENTARIO: la ranura de marco dorado y, en su fondo
#  oscuro, lo que lleva: una pieza de pie, a la escala de la tienda, o la
#  ilustracion de una carta, que llena el fondo. Vacia, solo la ranura.
#  Solo dibuja: el raton pasa al boton que la contiene (boton() la mete en
#  uno sin dibujo, que la aclara al pasar el raton).
# =========================================================

const MARCO := preload("res://assets/arte/combate/ranura_inventario.png")
const ESQUINA := 12                  # del marco: lo de en medio se estira
const TAM := Vector2(70, 52)
const FONDO := Rect2(4, 4, 62, 44)   # lo oscuro de dentro del marco
const ESCALA_PIEZA := 0.37

static var _estilo: StyleBoxTexture

var textura: Texture2D = null
var modo: String = "pieza"   # "pieza" o "lamina" (la ilustracion de una carta)
var en_mano: bool = false:   # se la estan llevando: solo su silueta
	set(v):
		en_mano = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = TAM
	size = TAM
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# las piezas y las ilustraciones van reducidas: suavizadas
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func poner(p_textura: Texture2D, p_modo: String = "pieza") -> void:
	textura = p_textura
	modo = p_modo
	queue_redraw()


func _draw() -> void:
	draw_style_box(_marco(), Rect2(Vector2.ZERO, TAM))
	if textura == null:
		return
	if modo == "lamina":
		draw_texture_rect_region(textura, FONDO, CasillaRareza.cubrir(textura.get_size(), FONDO.size))
		return
	var visto: Rect2 = TableroVista.parte_visible(textura)
	var tam: Vector2 = visto.size * minf(ESCALA_PIEZA, (FONDO.size.y - 2.0) / visto.size.y)
	draw_texture_rect_region(textura, Rect2((FONDO.get_center() - tam / 2.0).round(), tam), visto,
		FxArrastreSuelo.SILUETA if en_mano else Color.WHITE)


static func _marco() -> StyleBoxTexture:
	if _estilo == null:
		_estilo = StyleBoxTexture.new()
		_estilo.texture = MARCO
		_estilo.set_texture_margin_all(ESQUINA)
	return _estilo


# Un boton sin dibujo propio con una ranura dentro ("Ranura").
static func boton(nombre: String) -> Button:
	var b := Button.new()
	b.name = nombre
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TAM
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	var r := RanuraInventario.new()
	r.name = "Ranura"
	b.add_child(r)
	b.mouse_entered.connect(func() -> void: r.modulate = ArteCombate.BRILLO if not b.disabled else Color.WHITE)
	b.mouse_exited.connect(func() -> void: r.modulate = Color.WHITE)
	return b
