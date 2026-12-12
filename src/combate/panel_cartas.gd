class_name PanelCartas
extends VBoxContainer

# Las cartas del jugador: seis huecos con el nombre de la carta en
# el color de su rareza. Pulsar una la ensena en grande (CartaGrande), que es
# donde se usa o se vende. Se monta por codigo debajo del inventario.

signal elegida(indice: int)

var combate: Combate
var bando: String = Bando.BLANCAS
var _titulo: Label
var _huecos: Array[Button] = []


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_titulo = Label.new()
	_titulo.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	add_child(_titulo)
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 6)
	rejilla.add_theme_constant_override("v_separation", 4)
	add_child(rejilla)
	for i: int in Economia.HUECOS_CARTAS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(130, 24)
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void: elegida.emit(i))
		rejilla.add_child(b)
		_huecos.append(b)


func montar(c: Combate) -> void:
	combate = c
	c.economia.cartas_cambiadas.connect(func(_b: String) -> void: refrescar())
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: refrescar())
	c.carta_usada.connect(func(_b: String, _id: String) -> void: refrescar())
	refrescar()


func refrescar() -> void:
	if combate == null:
		return
	var lista: Array = combate.economia.cartas[bando]
	var mi_turno: bool = combate.turno.bando == bando and not combate.acabado
	_titulo.text = tr("CARTAS %d/%d") % [combate.cartas_usadas if mi_turno else 0, Cartas.LIMITE_POR_TURNO]
	for i: int in _huecos.size():
		var b: Button = _huecos[i]
		if i < lista.size():
			var def: CartaDef = Catalogo.carta(String(lista[i]))
			b.text = tr(def.nombre).to_upper()
			b.tooltip_text = tr(def.texto)
			b.disabled = false
			b.add_theme_color_override("font_color", Rareza.COLOR[def.rareza])
			b.add_theme_color_override("font_hover_color", Rareza.COLOR[def.rareza].lightened(0.3))
		else:
			b.text = ""
			b.tooltip_text = ""
			b.disabled = true
