class_name CartaGrande
extends PanelContainer

# La carta en grande, encima del tablero: nombre, rareza, duracion, texto y
# los botones USAR, VENDER y CERRAR. La cara la compone el juego con los
# datos (CartaDef); el dibujo de cada carta llegara con el arte (fase 9).

signal usar(indice: int)
signal vender(indice: int)

const ANCHO := 300.0

var indice: int = -1
var _nombre: Label
var _rareza: Label
var _texto: Label
var _usar: Button
var _vender: Button


func _ready() -> void:
	custom_minimum_size = Vector2(ANCHO, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.11, 0.06, 0.08, 0.97)
	estilo.set_border_width_all(4)
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 20
	estilo.content_margin_right = 20
	estilo.content_margin_top = 18
	estilo.content_margin_bottom = 18
	add_theme_stylebox_override("panel", estilo)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	_nombre = _etiqueta(col, 26)
	_rareza = _etiqueta(col, 16)
	_texto = _etiqueta(col, 18)
	_texto.custom_minimum_size = Vector2(ANCHO - 40, 90)
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(fila)
	_usar = _boton(fila, "USAR")
	_vender = _boton(fila, "VENDER")
	var cerrar: Button = _boton(fila, "CERRAR")
	_usar.pressed.connect(func() -> void: usar.emit(indice))
	_vender.pressed.connect(func() -> void: vender.emit(indice))
	cerrar.pressed.connect(cerrar_carta)
	hide()


func _etiqueta(padre: Control, tam: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(ANCHO - 40, 0)   # sin ancho, el autowrap la estira hacia abajo
	padre.add_child(l)
	return l


func _boton(padre: Control, texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 36)
	padre.add_child(b)
	return b


func mostrar(c: Combate, bando: String, i: int) -> void:
	var lista: Array = c.economia.cartas[bando]
	if i < 0 or i >= lista.size():
		cerrar_carta()
		return
	indice = i
	var id: String = lista[i]
	var def: CartaDef = Catalogo.carta(id)
	var col: Color = Rareza.COLOR[def.rareza]
	(get_theme_stylebox("panel") as StyleBoxFlat).border_color = col
	_nombre.text = tr(def.nombre).to_upper()
	_nombre.add_theme_color_override("font_color", col)
	var dur: String = def.duracion_texto()
	_rareza.text = tr(Rareza.NOMBRE[def.rareza]).to_upper() + ("  ·  " + dur.to_upper() if dur != "" else "")
	_rareza.add_theme_color_override("font_color", col.darkened(0.15))
	_texto.text = tr(def.texto)
	var mi_turno: bool = c.turno.bando == bando and not c.acabado
	_usar.disabled = not mi_turno
	_vender.disabled = not mi_turno
	_vender.text = tr("VENDER (+%d)") % Economia.venta_carta(id)
	show()
	# centrada sobre el tablero
	reset_size()
	position = (Vector2(586, 340) - size / 2.0).round()


func cerrar_carta() -> void:
	indice = -1
	hide()
