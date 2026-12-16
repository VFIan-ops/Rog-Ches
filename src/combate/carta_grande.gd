class_name CartaGrande
extends Control

# La carta en grande, encima del tablero: su cara (CaraCarta, a la escala de
# la ilustracion) y debajo USAR, VENDER y CERRAR. USAR y VENDER llevan
# dibujada su tecla (AtajosCombate).

signal usar(indice: int)
signal vender(indice: int)

var indice: int = -1
var cara: CaraCarta
var _usar: Button
var _vender: Button
var _cerrar: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	cara = CaraCarta.new()
	cara.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # la fila de botones es mas ancha
	col.add_child(cara)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(fila)
	_usar = _boton(fila, "USAR")
	_vender = _boton(fila, "VENDER")
	_cerrar = _boton(fila, "CERRAR")
	_usar.pressed.connect(func() -> void: usar.emit(indice))
	_vender.pressed.connect(func() -> void: vender.emit(indice))
	_cerrar.pressed.connect(cerrar_carta)
	_cerrar.pressed.connect(Sonido.efecto.bind("volver", "", 0.65))
	Tecla.en(_usar, "usar", Tecla.DENTRO)
	Tecla.en(_vender, "vender", Tecla.DENTRO)
	Tecla.en(_cerrar, "cerrar", Tecla.DENTRO)
	size = col.get_combined_minimum_size()
	hide()


func _boton(padre: Control, texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 32)
	b.add_theme_font_size_override("font_size", 15)
	ArteCombate.boton_placa(b, 32)
	padre.add_child(b)
	return b


func mostrar(c: Combate, bando: String, i: int) -> void:
	var lista: Array = c.economia.cartas[bando]
	if i < 0 or i >= lista.size():
		cerrar_carta()
		return
	indice = i
	var id: String = lista[i]
	cara.poner(id, String(c.reyes[bando]))
	var mi_turno: bool = c.turno.bando == bando and not c.acabado
	_usar.disabled = not mi_turno
	_vender.disabled = not mi_turno
	_vender.text = tr("VENDER (+%d)") % Economia.venta_carta(id)
	show()
	# centrada sobre el tablero
	size = (get_child(0) as Control).get_combined_minimum_size()
	position = (Disposicion.TABLERO.get_center() - size / 2.0).round()


func boton_usar() -> Button:
	return _usar


func boton_vender() -> Button:
	return _vender


func boton_cerrar() -> Button:
	return _cerrar


func cerrar_carta() -> void:
	indice = -1
	hide()
