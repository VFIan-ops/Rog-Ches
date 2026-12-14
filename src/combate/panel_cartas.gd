class_name PanelCartas
extends HBoxContainer

# Las cartas del jugador, en el cajon del inventario: seis casillas con la
# ilustracion de cada carta en el marco de su rareza (el nombre lo dice la
# ficha al pasar el raton). Pulsar una la ensena en grande (CartaGrande),
# que es donde se usa o se vende. Cada hueco lleva dibujada su tecla.

signal elegida(indice: int)
signal encima(id: String)   # para la ficha; "" = nada

var combate: Combate
var bando: String = Bando.BLANCAS
var huecos: Array[Button] = []


func _init() -> void:
	name = "Cartas"
	add_theme_constant_override("separation", 6)


func _ready() -> void:
	for i: int in Economia.HUECOS_CARTAS:
		var b := CasillaRareza.boton("Carta%d" % i)
		b.pressed.connect(func() -> void: elegida.emit(i))
		b.mouse_entered.connect(func() -> void:
			if combate != null and i < combate.economia.cartas[bando].size():
				encima.emit(String(combate.economia.cartas[bando][i])))
		b.mouse_exited.connect(func() -> void: encima.emit(""))
		add_child(b)
		Tecla.en(b, "hueco_%d" % (i + 1), Tecla.ESQUINA)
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
		var casilla: CasillaRareza = b.get_node("Casilla")
		if i < lista.size():
			var id: String = lista[i]
			casilla.poner(Catalogo.carta(id).rareza, Arte.carta(id), "lamina")
			b.disabled = false
		else:
			casilla.poner("", null)
			b.disabled = true
