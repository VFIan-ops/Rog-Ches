class_name PanelInventario
extends Control

# =========================================================
#  EL INVENTARIO, bajo el tablero: una pestana plegada (INVENTARIO, cuantas
#  piezas y cartas llevas, y su tecla) que al pulsarla, o con la tecla
#  (AtajosCombate), abre hacia arriba el cajon, encima del borde de abajo
#  del tablero.
#
#  El cajon tiene dos pestanas: PIEZAS (los seis huecos; pulsar uno lo elige
#  para desplegar, el tablero marca donde puede ir y deja venderlo; volver a
#  pulsarlo lo suelta) y CARTAS (PanelCartas). Al elegir algo se pliega,
#  para que se vea el tablero. Cada hueco lleva dibujada su tecla (1..6).
# =========================================================

signal elegido(indice: int)   # -1 = nada
signal aviso(texto: String)
signal encima(tipo: String, id: String)   # para la ficha; "" = nada

var combate: Combate
var bando: String = Bando.BLANCAS
var seleccion: int = -1
var abierto: bool = false
var pestana: String = "piezas"
var cartas: PanelCartas
var _huecos: Array[Button] = []
var _vender: Button
var _despliegues: Label
var _cajon: Control
var _fila_piezas: HBoxContainer
var _pestanas: Dictionary = {}   # "piezas" / "cartas" -> Button
var _cuenta_piezas: Label
var _cuenta_cartas: Label


func _init() -> void:
	name = "Inventario"
	position = Disposicion.PESTANA.position
	size = Disposicion.PESTANA.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_montar_cajon()
	_montar_lengueta()
	ver("piezas")
	cerrar()


func _montar_cajon() -> void:
	_cajon = Control.new()
	_cajon.name = "Cajon"
	_cajon.position = Vector2(0, -Disposicion.CAJON_ALTO)
	_cajon.size = Vector2(size.x, Disposicion.CAJON_ALTO)
	_cajon.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_cajon)
	_cajon.add_child(ArteCombate.placa_madera(_cajon.size))
	var cabecera := HBoxContainer.new()
	cabecera.position = Vector2(12, 10)
	cabecera.size = Vector2(size.x - 24, 26)
	cabecera.add_theme_constant_override("separation", 6)
	_cajon.add_child(cabecera)
	for p: String in ["piezas", "cartas"]:
		var b := Ui.boton(p.to_upper(), ver.bind(p), "Pestana_" + p)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(90, 24)
		b.add_theme_font_size_override("font_size", 14)
		Ui.marco_dorado(b)
		cabecera.add_child(b)
		_pestanas[p] = b
	cabecera.add_child(Ui.hueco_ancho())
	_despliegues = ArteCombate.texto("", 14)
	_despliegues.name = "Despliegues"
	_despliegues.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecera.add_child(_despliegues)
	_vender = Button.new()
	_vender.name = "Vender"
	_vender.focus_mode = Control.FOCUS_NONE
	_vender.custom_minimum_size = Vector2(118, 24)
	_vender.add_theme_font_size_override("font_size", 14)
	_vender.pressed.connect(_vender_elegida)
	cabecera.add_child(_vender)
	Tecla.en(_vender, "vender", Tecla.DENTRO)
	_fila_piezas = HBoxContainer.new()
	_fila_piezas.name = "Piezas"
	_fila_piezas.position = Vector2(_x_casillas(), 44)
	_fila_piezas.add_theme_constant_override("separation", 6)
	_cajon.add_child(_fila_piezas)
	for i: int in Economia.HUECOS:
		var b := CasillaRareza.boton("Inv%d" % i)
		b.pressed.connect(_pulsar.bind(i))
		b.mouse_entered.connect(func() -> void:
			if combate != null and i < combate.economia.items(bando).size():
				encima.emit("pieza", String(combate.economia.items(bando)[i])))
		b.mouse_exited.connect(func() -> void: encima.emit("", ""))
		_fila_piezas.add_child(b)
		Tecla.en(b, "hueco_%d" % (i + 1), Tecla.ESQUINA)
		_huecos.append(b)
	cartas = PanelCartas.new()
	cartas.position = Vector2(_x_casillas(), 44)
	cartas.encima.connect(func(id: String) -> void: encima.emit("carta" if id != "" else "", id))
	_cajon.add_child(cartas)
	# los de la escena los buscan con %Inv0, %Vender
	for n: Node in _huecos + [_vender, _despliegues]:
		if owner != null:
			n.owner = owner
			n.unique_name_in_owner = true


# Las seis casillas, centradas en el cajon.
func _x_casillas() -> float:
	var ancho: float = Economia.HUECOS * CasillaRareza.TAM.x + (Economia.HUECOS - 1) * 6.0
	return roundf((size.x - ancho) / 2.0)


func _montar_lengueta() -> void:
	var b := Button.new()
	b.name = "Lengueta"
	b.focus_mode = Control.FOCUS_NONE
	b.size = size
	ArteCombate.boton_placa(b, size.y)
	b.pressed.connect(alternar)
	b.mouse_entered.connect(Sonido.efecto.bind("encima", "", 0.35))
	add_child(b)
	var fila := HBoxContainer.new()
	fila.position = Vector2(18, 0)
	fila.size = Vector2(size.x - 36, size.y)
	fila.add_theme_constant_override("separation", 8)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(fila)
	fila.add_child(ArteCombate.texto("INVENTARIO", 18))
	fila.add_child(Ui.hueco_ancho())
	_cuenta_piezas = _cuenta(fila, ArteCombate.ICONO_PIEZA)
	_cuenta_cartas = _cuenta(fila, ArteCombate.ICONO_CARTA)
	var tecla := Tecla.new("inventario")
	tecla.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(tecla)


func _cuenta(fila: HBoxContainer, icono: Texture2D) -> Label:
	var t := TextureRect.new()
	t.texture = icono
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(t)
	var l := ArteCombate.texto("", 16)
	l.custom_minimum_size = Vector2(36, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(l)
	return l


func alternar() -> void:
	if abierto:
		cerrar()
	else:
		abrir()


func abrir() -> void:
	abierto = true
	_cajon.show()


func cerrar() -> void:
	abierto = false
	_cajon.hide()


func ver(p: String) -> void:
	pestana = p
	_fila_piezas.visible = p == "piezas"
	_vender.visible = p == "piezas"
	_despliegues.visible = p == "piezas"
	cartas.visible = p == "cartas"
	for k: String in _pestanas:
		(_pestanas[k] as Button).set_pressed_no_signal(k == p)


func montar(c: Combate) -> void:
	combate = c
	seleccion = -1
	cartas.bando = bando
	cartas.montar(c)
	c.economia.inventario_cambiado.connect(func(_b: String) -> void: refrescar())
	c.economia.cartas_cambiadas.connect(func(_b: String) -> void: refrescar())
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: soltar())
	c.desplegada.connect(func(_c: Vector2i, _p: Pieza) -> void: soltar())
	refrescar()


func soltar() -> void:
	seleccion = -1
	elegido.emit(-1)
	refrescar()


func refrescar() -> void:
	if combate == null:
		return
	var inv: Array = combate.economia.items(bando)
	var mi_turno: bool = combate.turno.bando == bando and not combate.acabado
	for i: int in _huecos.size():
		var b: Button = _huecos[i]
		var casilla: CasillaRareza = b.get_node("Casilla")
		if i < inv.size():
			var tipo: String = inv[i]
			casilla.poner(Catalogo.pieza(tipo).rareza, TableroVista.textura_de(Pieza.new(tipo, bando)))
			b.disabled = not mi_turno
		else:
			casilla.poner("", null)
			b.disabled = true
		b.modulate = Color(1.0, 0.9, 0.5) if i == seleccion else Color.WHITE
	if seleccion >= 0 and seleccion < inv.size():
		_vender.text = tr("VENDER (+%d)") % Economia.precio_venta(String(inv[seleccion]))
		_vender.disabled = not mi_turno
	else:
		_vender.text = tr("VENDER")
		_vender.disabled = true
	_despliegues.text = tr("DESPLIEGUES: %d/%d") % [combate.economia.despliegues[bando], combate.economia.limite_despliegues[bando]]
	_cuenta_piezas.text = "%d/%d" % [inv.size(), Economia.HUECOS]
	_cuenta_cartas.text = "%d/%d" % [(combate.economia.cartas[bando] as Array).size(), Economia.HUECOS_CARTAS]


func _pulsar(i: int) -> void:
	if i == seleccion:
		soltar()
		return
	if not combate.economia.puede_desplegar_mas(bando):
		aviso.emit("LIMITE DE PIEZAS POR TURNO")
	seleccion = i
	cerrar()
	elegido.emit(i)
	refrescar()


func _vender_elegida() -> void:
	if seleccion >= 0:
		vender(seleccion)


# Vende la pieza del hueco i, en tu turno.
func vender(i: int) -> bool:
	if combate == null or combate.acabado or combate.turno.bando != bando:
		return false
	if combate.economia.vender(bando, i) <= 0:
		return false
	Sonido.efecto("monedas")
	soltar()
	return true


func boton_vender() -> Button:
	return _vender


func boton_pestana(p: String) -> Button:
	return _pestanas.get(p) as Button


# Los seis huecos de una pestana: los de las piezas o los de las cartas.
func huecos_de(p: String) -> Array[Button]:
	return _huecos if p == "piezas" else cartas.huecos
