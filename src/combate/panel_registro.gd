class_name PanelRegistro
extends Control

# =========================================================
#  EL REGISTRO, en el sitio de la ficha: lo que ha pasado (Registro), turno a
#  turno, con lo tuyo en crema y lo del rival en gris azulado. Lo abre y lo
#  cierra su icono de la barra o su tecla, y se queda abierto de un combate a
#  otro. Abierto, deja ver la ficha mientras el raton explica algo y vuelve al
#  apartarlo o al llegar aqui (la rueda sube a lo de antes).
# =========================================================

const ICONO := preload("res://assets/arte/combate/registro.png")
const LADO := 24.0
const CRECE := 1.1
const LLENO := Color(1.18, 1.16, 1.05)
const TITULO := Rect2(12, 14, 298, 24)
const RAYA := Rect2(12, 44, 298, 1)
const TEXTO := Rect2(16, 52, 294, 202)
const LETRA := 13
const VACIO := "Aquí se apunta lo que va pasando en la partida."
const TUYO := Color("f4d99e")
const DEL_RIVAL := Color("a9b8cc")
const DE_NADIE := Color("b99a6a")

static var abierto: bool = false

var ficha: FichaCombate
var icono: Control
var registro: Registro
var _texto: RichTextLabel
var _tw: Tween


func _init(p_ficha: FichaCombate) -> void:
	name = "Registro"
	ficha = p_ficha
	position = Disposicion.FICHA.position
	size = Disposicion.FICHA.size
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var placa := Panel.new()
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_theme_stylebox_override("panel", ArteCombate.placa(size.y))
	_poner_en(placa, Rect2(Vector2.ZERO, size))
	var titulo := ArteCombate.rotulo("REGISTRO", 16, ArteCombate.CREMA, 2)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_poner_en(titulo, TITULO)
	var raya := ColorRect.new()
	raya.color = Color(ArteCombate.ORO, 0.7)
	raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_poner_en(raya, RAYA)
	_texto = RichTextLabel.new()
	_texto.name = "Lineas"
	_texto.bbcode_enabled = true
	_texto.scroll_following = true
	_texto.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # ya viene traducido
	_texto.add_theme_font_override("normal_font", ArteCombate.FUENTE)
	_texto.add_theme_font_size_override("normal_font_size", LETRA)
	_texto.add_theme_color_override("default_color", ArteCombate.CREMA)
	_texto.add_theme_constant_override("line_separation", 2)
	_poner_en(_texto, TEXTO)
	ficha.mostrada.connect(_mirar)
	_montar_icono()
	_mirar()


func _poner_en(n: Control, r: Rect2) -> void:
	add_child(n)
	n.position = r.position
	n.size = r.size


# Para la barra: lo coloca el HUD.
func _montar_icono() -> void:
	icono = TextureRect.new()
	icono.name = "IconoRegistro"
	(icono as TextureRect).texture = ICONO
	(icono as TextureRect).expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icono.custom_minimum_size = Vector2.ONE * LADO
	icono.size = icono.custom_minimum_size
	icono.pivot_offset = icono.size / 2.0
	icono.mouse_filter = Control.MOUSE_FILTER_STOP
	icono.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	icono.tooltip_text = "REGISTRO"
	Tecla.en(icono, "registro", Tecla.IZQUIERDA)
	icono.mouse_entered.connect(_brillar.bind(true))
	icono.mouse_exited.connect(_brillar.bind(false))
	icono.gui_input.connect(func(ev: InputEvent) -> void:
		var b := ev as InputEventMouseButton
		if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
			icono.accept_event()
			alternar())


func montar(r: Registro) -> void:
	if registro != null:
		registro.apuntado.disconnect(_escribir)
	registro = r
	icono.visible = r != null
	if r != null:
		r.apuntado.connect(_escribir)
	_mirar()


func alternar() -> void:
	if registro == null:
		return
	abierto = not abierto
	Sonido.efecto("boton" if abierto else "volver", "", 0.65)
	if abierto:
		ficha.vacia()
	_mirar()


func _mirar() -> void:
	visible = abierto and registro != null and ficha.sin_nada
	_escribir()


# El raton llega a su sitio con la ficha de otra cosa puesta: la quita.
func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and abierto and not visible and registro != null \
			and get_global_rect().has_point((ev as InputEventMouseMotion).position):
		ficha.vacia()


func _escribir() -> void:
	if visible:
		_texto.text = texto()


# Las lineas con sus colores, y un rotulo donde cambia el turno.
func texto() -> String:
	if registro.lineas.is_empty():
		return _color(DE_NADIE, tr(VACIO))
	var partes: PackedStringArray = []
	var turno: Array = []
	for l: Dictionary in registro.lineas:
		if turno != [l["turno"], l["bando"]]:
			turno = [l["turno"], l["bando"]]
			partes.append(_color(ArteCombate.ORO, tr("TU TURNO · %d" if l["bando"] == Bando.BLANCAS else "TURNO RIVAL · %d") % l["turno"]))
		var tono: Color = DE_NADIE if l["de"] == "" else (TUYO if l["de"] == Bando.BLANCAS else DEL_RIVAL)
		partes.append("  " + _color(tono, l["texto"]))
	return "\n".join(partes)


static func _color(c: Color, linea: String) -> String:
	return "[color=#%s]%s[/color]" % [c.to_html(false), linea]


func _brillar(si: bool) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = icono.create_tween().set_parallel()
	_tw.tween_property(icono, "scale", Vector2.ONE * (CRECE if si else 1.0), 0.12)
	_tw.tween_property(icono, "self_modulate", LLENO if si else Color.WHITE, 0.12)
