class_name Ui
extends RefCounted

# =========================================================
#  PIEZAS DE INTERFAZ: lo que montan en codigo todas las
#  pantallas (Encrucijada, menu, opciones, pausa), con los colores del
#  juego. Estatico: Ui.texto("HOLA", 20, Ui.ORO, true).
# =========================================================

const ORO := Color(1, 0.85, 0.3)
const CREMA := Color(1, 0.95, 0.8)
const APAGADO := Color(0.45, 0.35, 0.38)
const FONDO := Color(0.231, 0.102, 0.122)


static func texto(t: String, tam: int, color: Color, centrado: bool = false) -> Label:
	var l := Label.new()
	l.text = TranslationServer.translate(t)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if centrado:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func boton(t: String, al_pulsar: Callable, nombre: String) -> Button:
	var b := Button.new()
	b.name = nombre
	b.text = TranslationServer.translate(t)
	b.custom_minimum_size = Vector2(200, 46)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(al_pulsar)
	b.pressed.connect(Sonido.efecto.bind(sonido_de_boton(nombre)))
	return b

# Cada boton suena a lo suyo: VOLVER y MENU a puerta, las pestanas a tick,
# el resto a madera.
# a tick, el resto a madera.
static func sonido_de_boton(nombre: String) -> String:
	if nombre in ["Volver", "Menu", "VolverMenu", "SalirMenu"]:
		return "volver"
	if nombre.begins_with("Pestana_"):
		return "pestana"
	return "boton"


static func icono(tex: Texture2D, lado: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = Vector2(lado, lado)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return r


static func hueco() -> Control:
	var h := Control.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


# Fondo de pantalla entera, que no se come los clics.
static func fondo(color: Color = FONDO) -> ColorRect:
	var f := ColorRect.new()
	f.color = color
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f


# Lo marcado, con un borde dorado: el gris de pulsado casi no se ve.
static func marco_dorado(b: Button) -> void:
	var marco := StyleBoxFlat.new()
	marco.bg_color = Color(0.2, 0.12, 0.1)
	marco.set_border_width_all(3)
	marco.border_color = ORO
	marco.set_content_margin_all(6)
	b.add_theme_stylebox_override("pressed", marco)
	b.add_theme_stylebox_override("hover_pressed", marco)
