class_name BarraVolumen
extends Control

# =========================================================
#  BARRA DE VOLUMEN: un surco oscuro que se llena de oro, con el
#  tanto por ciento dentro. Se pulsa o se arrastra en cualquier punto y va
#  de 5 en 5. Avisa con 'cambiado' (de 0 a 1).
# =========================================================

signal cambiado(valor: float)

const SURCO := Color(0.12, 0.09, 0.06, 0.95)
const PASO := 0.05

var valor: float = 0.0
var _relleno: ColorRect
var _cifra: Label


func _init(p_valor: float = 0.0) -> void:
	valor = clampf(p_valor, 0.0, 1.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	var surco := ColorRect.new()
	surco.color = SURCO
	surco.set_anchors_preset(Control.PRESET_FULL_RECT)
	surco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(surco)
	_relleno = ColorRect.new()
	_relleno.color = Ui.ORO
	_relleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_relleno)
	_cifra = Ui.texto("", 18, Color.WHITE, true)
	_cifra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cifra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cifra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cifra.add_theme_constant_override("outline_size", 4)
	_cifra.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
	add_child(_cifra)
	resized.connect(_pintar)
	_pintar()


func poner(v: float) -> void:
	v = clampf(snappedf(v, PASO), 0.0, 1.0)
	if is_equal_approx(v, valor):
		return
	valor = v
	_pintar()
	cambiado.emit(valor)


func _gui_input(ev: InputEvent) -> void:
	var boton := ev as InputEventMouseButton
	if boton != null and boton.button_index == MOUSE_BUTTON_LEFT and boton.pressed:
		accept_event()
		poner(boton.position.x / size.x)
		return
	var arrastre := ev as InputEventMouseMotion
	if arrastre != null and (arrastre.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		accept_event()
		poner(arrastre.position.x / size.x)


func _pintar() -> void:
	if _relleno == null:
		return
	_relleno.size = Vector2(size.x * valor, size.y)
	_cifra.text = "%d%%" % roundi(valor * 100.0)
