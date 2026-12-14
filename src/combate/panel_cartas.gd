class_name PanelCartas
extends GridContainer

# Las cartas del jugador, en el cajon del inventario: seis huecos con el
# nombre de la carta en el color de su rareza. Pulsar una la ensena en grande
# (CartaGrande), que es donde se usa o se vende.

signal elegida(indice: int)
signal encima(id: String)   # para la ficha; "" = nada

var combate: Combate
var bando: String = Bando.BLANCAS
var huecos: Array[Button] = []


func _init() -> void:
	name = "Cartas"
	columns = 3
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 6)


func _ready() -> void:
	for i: int in Economia.HUECOS_CARTAS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(152, 30)
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func() -> void: elegida.emit(i))
		b.mouse_entered.connect(func() -> void:
			if combate != null and i < combate.economia.cartas[bando].size():
				encima.emit(String(combate.economia.cartas[bando][i])))
		b.mouse_exited.connect(func() -> void: encima.emit(""))
		add_child(b)
		huecos.append(b)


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
	for i: int in huecos.size():
		var b: Button = huecos[i]
		if i < lista.size():
			var def: CartaDef = Catalogo.carta(String(lista[i]))
			b.text = tr(def.nombre).to_upper()
			b.disabled = false
			b.add_theme_color_override("font_color", Rareza.COLOR[def.rareza])
			b.add_theme_color_override("font_hover_color", Rareza.COLOR[def.rareza].lightened(0.3))
		else:
			b.text = ""
			b.disabled = true
