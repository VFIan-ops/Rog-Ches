class_name CapaMenu
extends ColorRect

# =========================================================
#  LAS CAPAS DEL MENU: opciones (y la pausa, que es la misma) y
#  creditos. Un velo oscuro sobre lo que haya debajo, el titulo en oro
#  arriba con una nota debajo y filas de "ETIQUETA   [valor]", donde lo que
#  se pulsa es la placa de piedra. Se monta a mano sobre la pantalla de
#  1152x640.
#
#  Esc o VOLVER la cierran (cerrar()) y emite 'cerrado'. Funciona tambien
#  con el juego en pausa (PROCESS_MODE_ALWAYS).
# =========================================================

signal cerrado

const VELO := Color(0.05, 0.04, 0.08, 0.95)
const SUAVE := Color("a79ec9")      # la nota de debajo del titulo
const PELIGRO := Color("ff5a4a")    # lo que no tiene vuelta atras
const ANCHO := 1152.0
const CX := 576.0
const FILA_ALTO := 46.0
const PLACA := Vector2(280, 46)

var _raiz: Control


func _init(nombre: String) -> void:
	name = nombre
	color = VELO
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


# Quita lo montado para montarlo de nuevo (otro idioma, otra pregunta...).
func _vaciar() -> void:
	if _raiz != null:
		remove_child(_raiz)
		_raiz.queue_free()
	_raiz = Control.new()
	_raiz.name = "Contenido"
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_raiz)


func titulo(texto: String, nota: String = "", color_nota: Color = SUAVE) -> void:
	rotulo(texto, Rect2(0, 26, ANCHO, 56), 46, Ui.ORO).name = "Titulo"
	if nota != "":
		rotulo(nota, Rect2(0, 84, ANCHO, 26), 18, color_nota).name = "Nota"


# Un texto con contorno oscuro, para que se lea sobre cualquier fondo.
func rotulo(texto: String, caja: Rect2, tam: int, color_texto: Color, centrado: bool = true) -> Label:
	var l := Ui.texto(texto, tam, color_texto, centrado)
	l.position = caja.position
	l.size = caja.size
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(contorno(l))
	return l


# El contorno oscuro de las letras.
static func contorno(l: Label) -> Label:
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05, 0.9))
	return l


# La etiqueta de una fila, a la izquierda.
func etiqueta(texto: String, y: float) -> Label:
	return rotulo(texto, Rect2(CX - 360, y, 380, FILA_ALTO), 22, Color.WHITE, false)


# Donde va el valor de una fila, a la derecha.
func hueco_valor(y: float) -> Rect2:
	return Rect2(Vector2(CX + 80, y), PLACA)


func placa(texto: String, accion: Callable, nombre: String, caja: Rect2, color_texto: Color = Color.WHITE) -> Button:
	var b := Ui.boton(texto, accion, nombre)
	Ui.piedra(b, 20)
	b.add_theme_color_override("font_color", color_texto)
	b.custom_minimum_size = caja.size
	b.position = caja.position
	b.size = caja.size
	_raiz.add_child(b)
	return b


func barra(nombre: String, valor: float, y: float, al_cambiar: Callable) -> BarraVolumen:
	var b := BarraVolumen.new(valor)
	b.name = nombre
	var caja := hueco_valor(y).grow_individual(0, -10, 0, -10)
	b.position = caja.position
	b.size = caja.size
	b.cambiado.connect(al_cambiar)
	_raiz.add_child(b)
	return b


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cerrar()


func cerrar() -> void:
	if is_queued_for_deletion():
		return
	cerrado.emit()
	queue_free()
