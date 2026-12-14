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
	b.mouse_entered.connect(Sonido.efecto.bind("encima", "", 0.35))
	return b


# Cambia de pantalla con fundido (autoload Transicion); sin el, de golpe.
static func ir_a(nodo: Node, ruta: String) -> void:
	var t: Node = nodo.get_tree().root.get_node_or_null("Transicion")
	if t != null:
		t.call("ir_a", ruta)
	else:
		nodo.get_tree().paused = false
		nodo.get_tree().change_scene_to_file(ruta)


# El tema comun: botones oscuros con borde, dorado al pasar el raton y al
# pulsar. Lo pone el autoload Transicion en la ventana.
static func tema() -> Theme:
	var t := Theme.new()
	var caja := func(fondo: Color, borde: Color, ancho: int) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = fondo
		s.border_color = borde
		s.set_border_width_all(ancho)
		s.set_corner_radius_all(2)
		s.content_margin_left = 10
		s.content_margin_right = 10
		s.content_margin_top = 4
		s.content_margin_bottom = 4
		return s
	t.set_stylebox("normal", "Button", caja.call(Color(0.13, 0.08, 0.08), Color(0.32, 0.2, 0.17), 1))
	t.set_stylebox("hover", "Button", caja.call(Color(0.19, 0.11, 0.1), ORO, 2))
	t.set_stylebox("pressed", "Button", caja.call(Color(0.22, 0.13, 0.1), ORO, 3))
	t.set_stylebox("hover_pressed", "Button", caja.call(Color(0.22, 0.13, 0.1), ORO, 3))
	t.set_stylebox("disabled", "Button", caja.call(Color(0.1, 0.06, 0.06), Color(0.2, 0.13, 0.12), 1))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", CREMA)
	t.set_color("font_hover_color", "Button", ORO)
	t.set_color("font_pressed_color", "Button", ORO)
	t.set_color("font_hover_pressed_color", "Button", ORO)
	t.set_color("font_disabled_color", "Button", APAGADO)
	return t


# Cada boton suena a lo suyo: VOLVER y MENU a puerta, las pestanas a tick,
# el resto a madera.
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
