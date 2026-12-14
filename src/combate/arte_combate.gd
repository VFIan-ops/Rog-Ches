class_name ArteCombate
extends RefCounted

# =========================================================
#  EL ARTE DE LA PANTALLA DE COMBATE y las piezas que se montan con el:
#  la placa de madera (ficha, cajon del inventario), la placa oscura con
#  doble filo dorado (barra, PASAR TURNO, pestana) y la moneda con su cifra.
# =========================================================

const MESA := preload("res://assets/arte/combate/mesa.webp")
const MADERA := preload("res://assets/arte/combate/madera.png")
const MARCO_FINO := preload("res://assets/arte/combate/marco_fino.png")
const PLACA := preload("res://assets/arte/combate/placa.png")
const MONEDA := preload("res://assets/arte/combate/moneda.png")
const MONEDA_CHICA := preload("res://assets/arte/combate/moneda_chica.png")
const ENGRANAJE := preload("res://assets/arte/combate/engranaje.png")
const ICONO_PIEZA := preload("res://assets/arte/combate/icono_pieza.png")
const ICONO_CARTA := preload("res://assets/arte/combate/icono_carta.png")

const CREMA := Color("fbeabf")
const SOMBRA := Color("1b1008")
const VERDE := Color("8fd98f")
const GRIS := Color("a08f78")
const BRILLO := Color(1.16, 1.16, 1.08)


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


# Madera con el marco dorado fino: la ficha, el cajon del inventario y las
# guias. Lo de dentro sigue al tamano de la placa si luego cambia.
static func placa_madera(caja: Vector2) -> Control:
	var placa_m := Control.new()
	placa_m.name = "Madera"
	placa_m.size = caja
	placa_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa_m.clip_contents = true
	var tela := TextureRect.new()
	tela.texture = MADERA
	tela.stretch_mode = TextureRect.STRETCH_TILE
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


# Texto crema con sombra, como el de la barra.
static func texto(t: String, tam: int, color: Color = CREMA) -> Label:
	var l := Ui.texto(t, tam, color)
	l.add_theme_color_override("font_shadow_color", SOMBRA)
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# La moneda y la cifra, en fila: los precios y el oro.
static func precio(tam_moneda: int = 10, tam_letra: int = 14) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.name = "Precio"
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 3)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	var m := TextureRect.new()
	m.texture = MONEDA if tam_moneda > 10 else MONEDA_CHICA
	m.custom_minimum_size = Vector2(tam_moneda, tam_moneda)
	m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(m)
	var l := texto("", tam_letra, Ui.ORO)
	l.name = "Cifra"
	fila.add_child(l)
	return fila
