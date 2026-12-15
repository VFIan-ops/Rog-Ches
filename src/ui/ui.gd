class_name Ui
extends RefCounted

# =========================================================
#  PIEZAS DE INTERFAZ: lo que montan en codigo todas las
#  pantallas (Encrucijada, menu, opciones, pausa), con los colores y el
#  arte del juego. Estatico: Ui.texto("HOLA", 20, Ui.ORO, true).
# =========================================================

const ORO := Color(1, 0.85, 0.3)
const CREMA := Color(1, 0.95, 0.8)
const APAGADO := Color(0.45, 0.35, 0.38)

# El arte de la interfaz: madera con filo dorado (botones), piedra con filo
# dorado (los botones del menu, las opciones y las guias), marco dorado
# (paneles), el fondo de pantalla de madera y burdeos y la medalla.
const TEX_BOTON := preload("res://assets/arte/interfaz/boton_madera.png")
const TEX_BOTON_PULSADO := preload("res://assets/arte/interfaz/boton_madera_pulsado.png")
const TEX_PIEDRA := preload("res://assets/arte/interfaz/menu/boton_piedra.png")
const TEX_PIEDRA_PULSADO := preload("res://assets/arte/interfaz/menu/boton_piedra_pulsado.png")
const TEX_MARCO := preload("res://assets/arte/interfaz/marco_dorado.png")
const TEX_FONDO := preload("res://assets/arte/interfaz/fondo_pantalla.webp")
const TEX_MEDALLA := preload("res://assets/arte/interfaz/medalla.png")
const LETRAS_NOTA := 52                    # por linea, en las notas del raton
const BRILLO := Color(1.3, 1.2, 1.05)      # al pasar el raton
const MARCADO := Color(1.6, 1.35, 0.9)     # lo elegido, que se vea a la primera
const GRIS := Color(0.55, 0.5, 0.5)        # desactivado


static func texto(t: String, tam: int, color: Color, centrado: bool = false) -> Label:
	var l := Label.new()
	l.text = TranslationServer.translate(t)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if centrado:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# Una nota para el raton (tooltip_text), partida en lineas: Godot las pone
# en una sola, que puede ser mas ancha que la pantalla.
static func nota(t: String) -> String:
	var lineas: Array[String] = []
	for parrafo: String in t.split("\n"):
		var linea: String = ""
		for palabra: String in parrafo.split(" "):
			if linea != "" and linea.length() + palabra.length() >= LETRAS_NOTA:
				lineas.append(linea)
				linea = palabra
			else:
				linea = palabra if linea == "" else linea + " " + palabra
		lineas.append(linea)
	return "\n".join(lineas)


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


# El tema comun: botones de madera con filo dorado (se iluminan al pasar el
# raton) y paneles con marco dorado. Lo pone el autoload Transicion en la
# ventana.
static func tema() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal", "Button", caja(TEX_BOTON))
	t.set_stylebox("hover", "Button", caja(TEX_BOTON, BRILLO))
	t.set_stylebox("pressed", "Button", caja(TEX_BOTON_PULSADO, BRILLO))
	t.set_stylebox("hover_pressed", "Button", caja(TEX_BOTON_PULSADO, BRILLO))
	t.set_stylebox("disabled", "Button", caja(TEX_BOTON, GRIS))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", marco())
	# Los interruptores heredarian la madera del boton: van sin caja.
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var nada := StyleBoxEmpty.new()
		nada.set_content_margin_all(4)
		t.set_stylebox(estado, "CheckButton", nada)
	t.set_color("font_color", "Button", CREMA)
	t.set_color("font_hover_color", "Button", ORO)
	t.set_color("font_pressed_color", "Button", ORO)
	t.set_color("font_hover_pressed_color", "Button", ORO)
	t.set_color("font_disabled_color", "Button", APAGADO)
	return t


# Un dibujo estirado por los bordes (nueve trozos): las esquinas no se
# deforman. El tinte multiplica el color; por encima de 1 aclara.
static func caja(tex: Texture2D, tinte: Color = Color.WHITE, borde: int = 14) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.modulate_color = tinte
	s.set_texture_margin_all(borde)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


# El panel de siempre: fondo oscuro con marco dorado.
static func marco() -> StyleBoxTexture:
	var s := caja(TEX_MARCO, Color.WHITE, 12)
	s.set_content_margin_all(6)
	return s


# Cada boton suena a lo suyo: VOLVER y MENU a puerta, las pestanas a tick,
# el resto a madera.
static func sonido_de_boton(nombre: String) -> String:
	if nombre in ["Volver", "Menu", "VolverMenu", "SalirMenu"]:
		return "volver"
	if nombre.begins_with("Pestana_") or nombre.begins_with("Rareza_"):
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


# Lo mismo a lo ancho, para empujar a la derecha lo que va detras en una fila.
static func hueco_ancho() -> Control:
	var h := Control.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


# Fondo de pantalla entera (madera con el centro burdeos), que no se come
# los clics.
static func fondo() -> TextureRect:
	var f := TextureRect.new()
	f.name = "Fondo"
	f.texture = TEX_FONDO
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_SCALE
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f


# Las medallas que tienes: la medalla y el numero.
static func medallas(n: int, tam: int = 20) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.name = "Medallas"
	fila.add_theme_constant_override("separation", 6)
	var m := TextureRect.new()
	m.texture = TEX_MEDALLA
	m.custom_minimum_size = Vector2(tam, tam * 1.5)
	m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fila.add_child(m)
	var l := texto(str(n), tam + 4, ORO)
	l.name = "Cuenta"
	fila.add_child(l)
	return fila


# Viste un boton de placa de piedra: letra blanca, y al pasar el raton se
# aclara la placa y la letra se vuelve dorada.
static func piedra(b: Button, tam_letra: int = 20) -> void:
	b.add_theme_stylebox_override("normal", caja(TEX_PIEDRA))
	b.add_theme_stylebox_override("hover", caja(TEX_PIEDRA, BRILLO))
	b.add_theme_stylebox_override("pressed", caja(TEX_PIEDRA_PULSADO, BRILLO))
	b.add_theme_stylebox_override("hover_pressed", caja(TEX_PIEDRA_PULSADO, BRILLO))
	b.add_theme_stylebox_override("disabled", caja(TEX_PIEDRA, GRIS))
	b.add_theme_font_size_override("font_size", tam_letra)
	b.add_theme_color_override("font_color", Color.WHITE)


# Lo marcado (un boton que se queda pulsado), bien encendido: el pulsado
# normal casi no se distingue.
static func marco_dorado(b: Button) -> void:
	b.add_theme_stylebox_override("pressed", caja(TEX_BOTON_PULSADO, MARCADO))
	b.add_theme_stylebox_override("hover_pressed", caja(TEX_BOTON_PULSADO, MARCADO))
