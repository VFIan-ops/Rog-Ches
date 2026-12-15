class_name ArteCombate
extends RefCounted

# =========================================================
#  EL ARTE DE LA PANTALLA DE COMBATE y las piezas que se montan con el:
#  la placa de madera (las guias), la placa oscura con doble filo dorado
#  (barra, ficha, inventario, PASAR TURNO), los rotulos con contorno y el
#  precio con su moneda.
# =========================================================

const FUENTE := preload("res://assets/fuentes/rogchess_jersey.ttf")

const MESA := preload("res://assets/arte/combate/mesa.webp")
const LETRA_MINIMA := 10
const MADERA := preload("res://assets/arte/combate/madera.png")
const MARCO_FINO := preload("res://assets/arte/combate/marco_fino.png")
const PLACA := preload("res://assets/arte/combate/placa.png")
const MONEDA := preload("res://assets/arte/combate/moneda.png")
const ENGRANAJE := preload("res://assets/arte/combate/engranaje.png")
const ICONO_PIEZA := preload("res://assets/arte/combate/icono_pieza.png")
const ICONO_CARTA := preload("res://assets/arte/combate/icono_carta.png")

const CREMA := Color("fbeabf")
const SOMBRA := Color("1b1008")
const VERDE := Color("8fd98f")
const GRIS := Color("a08f78")
const ORO := Color("ffd166")
const BRILLO := Color(1.16, 1.16, 1.08)
# Los dibujos con detalle que se ven pequenos (los sobres, la bolsa de la
# tienda, los emblemas de los gambits, los iconos) van a 3 veces su tamano en
# 1152x640 y se dibujan a un tercio: la pantalla suele verse a 2 o 3 veces ese
# tamano y, ampliados, se emborronan.
const DETALLE := 3.0
const ALTO_MONEDA := 16.0            # la de la barra
const ALTO_MONEDA_PRECIO := 9.0      # la de los precios de la tienda

static var _espaciada: FontVariation


# La placa oscura con doble filo dorado. Su filo mide 8 px arriba y abajo:
# en una placa baja se recorta a lo que quepa.
static func placa(alto: float = 36.0, solo_filo: bool = false) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = PLACA
	s.draw_center = not solo_filo
	s.texture_margin_left = 6 if solo_filo else 18
	s.texture_margin_right = 6 if solo_filo else 18
	var mv: float = 8.0 if solo_filo else minf(17.0, floorf(alto * 0.5) - 1.0)
	s.texture_margin_top = mv
	s.texture_margin_bottom = mv
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s


# Un boton con la placa: se aclara al pasar el raton.
static func boton_placa(b: Button, alto: float) -> void:
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s := placa(alto)
		if estado.begins_with("hover") or estado == "pressed":
			s.modulate_color = BRILLO
		elif estado == "disabled":
			s.modulate_color = Color(0.7, 0.66, 0.62)
		b.add_theme_stylebox_override(estado, s)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", CREMA)
	b.add_theme_color_override("font_hover_color", Ui.ORO)
	b.add_theme_color_override("font_pressed_color", Ui.ORO)
	b.add_theme_color_override("font_disabled_color", GRIS)


# Madera con el marco dorado fino: las guias, el tutorial y el resumen de la
# run. Lo de dentro sigue al tamano de la placa si luego cambia.
static func placa_madera(caja: Vector2) -> Control:
	var placa_m := Control.new()
	placa_m.name = "Madera"
	placa_m.size = caja
	placa_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa_m.clip_contents = true
	var tela := TextureRect.new()
	tela.texture = MADERA
	tela.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED   # repetida se veria la junta
	tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa_m.add_child(tela)
	var marco := NinePatchRect.new()
	marco.texture = MARCO_FINO
	marco.draw_center = false
	for lado: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		marco.set_patch_margin(lado, 18)
	marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa_m.add_child(marco)
	return placa_m


# Un texto en su caja: si es largo va en varias lineas y, si aun asi no
# cabe, baja de letra.
static func texto_en(padre: Control, t: String, caja: Rect2, tam: int, color: Color, centrado: bool = false) -> Label:
	t = TranslationServer.translate(t)
	var l := texto(t, tam, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -3)
	if centrado:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	while tam > LETRA_MINIMA and FUENTE.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, caja.size.x, tam).y > caja.size.y:
		tam -= 1
	l.add_theme_font_size_override("font_size", tam)
	l.position = caja.position
	l.size = caja.size
	padre.add_child(l)
	return l


# La letra con un pixel mas entre letras: la de los textos de informacion
# (la barra, la ficha), que a tamano pequeno no se peguen.
static func espaciada() -> FontVariation:
	if _espaciada == null:
		_espaciada = FontVariation.new()
		_espaciada.base_font = FUENTE
		_espaciada.spacing_glyph = 1
	return _espaciada


# Texto con contorno oscuro, el de la mesa de combate. Los titulos y los
# botones van en mayusculas; los textos de informacion, como se escriben y
# con la letra espaciada.
static func rotulo(t: String, tam: int, color: Color = CREMA, contorno: int = 3, espaciado: bool = false) -> Label:
	var l := Ui.texto(t, tam, color)
	l.add_theme_color_override("font_outline_color", SOMBRA)
	l.add_theme_constant_override("outline_size", contorno)
	if espaciado:
		l.add_theme_font_override("font", espaciada())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# Texto crema con sombra (las guias, las pantallas de la run y las pestanas
# del inventario).
static func texto(t: String, tam: int, color: Color = CREMA) -> Label:
	var l := Ui.texto(t, tam, color)
	l.add_theme_color_override("font_shadow_color", SOMBRA)
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# Un icono con detalle (ver DETALLE) de alto pixeles en 1152x640, reducido
# con suavidad. Su tamano va en el minimo, para las filas.
static func icono(tex: Texture2D, alto: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.custom_minimum_size = Vector2(roundf(tex.get_width() * alto / tex.get_height()), alto)
	t.size = t.custom_minimum_size
	return t


# Un precio de la tienda: la moneda pequena y la cifra, en fila y centradas.
# La cifra baja un pixel para quedar a la altura de la moneda.
static func precio() -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.name = "Precio"
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 2)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	var m := icono(MONEDA, ALTO_MONEDA_PRECIO)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(m)
	var l := rotulo("", 8)
	l.name = "Cifra"
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var baja := StyleBoxEmpty.new()
	baja.content_margin_top = 2
	l.add_theme_stylebox_override("normal", baja)
	fila.add_child(l)
	return fila
