class_name PanelInventario
extends Control

# =========================================================
#  EL INVENTARIO, bajo el tablero: una pestana plegada (la flecha,
#  "Inventario", cuantas piezas y cartas llevas y su tecla) que al pulsarla,
#  o con la tecla (AtajosCombate), se abre en el cajon: todo en una fila,
#  bajo la ultima fila de casillas, sin tapar ninguna.
#
#  A la izquierda del cajon, la flecha con el titulo (pulsarlos lo pliega) y
#  VENDER; en medio, seis ranuras; a la derecha, las pestanas Piezas y
#  Cartas, una sobre otra. En Piezas, pulsar una la elige para desplegar (el
#  tablero marca donde puede ir y VENDER la vende; volver a pulsarla la
#  suelta) y tambien se puede arrastrar hasta su casilla (ArrastrePieza);
#  Cartas es PanelCartas. Cada ranura lleva dibujada su tecla (1..6).
# =========================================================

signal elegido(indice: int)   # -1 = nada
signal apretada(indice: int)  # el raton baja sobre una pieza: puede ser un arrastre
signal aviso(texto: String)
signal encima(tipo: String, id: String)   # para la ficha; "" = nada
signal vendida(desde: Vector2)              # de donde salen las monedas

const PESTANA := preload("res://assets/arte/combate/pestana.png")
const CUENTAS_X: Array[float] = [277.0, 382.0]   # lo que llevas de cada, en la pestana plegada
# Dentro del cajon.
const TITULO := Rect2(8, 5, 122, 26)
const VENDER := Rect2(8, 33, 122, 26)
const RANURAS := Vector2(136, 6)
const HUECO_RANURAS := 3.0
const PESTANAS := Vector2(588, 5)     # la de Piezas; la de Cartas, debajo
const PESTANAS_PASO := 28.0
const APAGADA := Color(0.45, 0.45, 0.45)   # la pestana que no se ve
const ENCIMA := Color(0.7, 0.7, 0.7)       # esa misma, con el raton encima
const ELEGIDA := Color(1.0, 0.9, 0.5)

var combate: Combate
var bando: String = Bando.BLANCAS
var seleccion: int = -1
var abierto: bool = false
var pestana: String = "piezas"
var cartas: PanelCartas
var _huecos: Array[Button] = []
var _vender: Button
var _lengueta: Button
var _cajon: Panel
var _fila_piezas: HBoxContainer
var _pestanas: Dictionary = {}   # "piezas" / "cartas" -> Button
var _encima_de: String = ""      # la pestana con el raton encima
var _cuenta_piezas: Label
var _cuenta_cartas: Label


func _init() -> void:
	name = "Inventario"
	position = Disposicion.PESTANA.position
	size = Disposicion.PESTANA.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_montar_lengueta()
	_montar_cajon()
	ver("piezas")
	cerrar()


func _montar_lengueta() -> void:
	_lengueta = Button.new()
	_lengueta.name = "Lengueta"
	_lengueta.focus_mode = Control.FOCUS_NONE
	_lengueta.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ArteCombate.boton_placa(_lengueta, size.y)
	_lengueta.pressed.connect(alternar)
	_lengueta.mouse_entered.connect(Sonido.efecto.bind("encima", "", 0.35))
	_poner_en(_lengueta, self, Rect2(Vector2.ZERO, size))
	_lengueta.add_child(PanelInventario._flecha(true, Vector2(16, size.y / 2.0)))
	_poner_en(_rotulo("Inventario"), _lengueta, Rect2(30, 0, 120, size.y))
	_cuenta_piezas = _cuenta(ArteCombate.ICONO_PIEZA, CUENTAS_X[0])
	_cuenta_cartas = _cuenta(ArteCombate.ICONO_CARTA, CUENTAS_X[1])
	var tecla := Tecla.new("inventario")
	_lengueta.add_child(tecla)
	tecla.position = Vector2(size.x - 18.0 - tecla.size.x, roundf((size.y - tecla.size.y) / 2.0))


# Un icono y, a su lado, cuantos llevas.
func _cuenta(icono: Texture2D, x: float) -> Label:
	var t := ArteCombate.icono(icono, icono.get_height() / ArteCombate.DETALLE)
	_poner_en(t, _lengueta, Rect2(Vector2(x, roundf((size.y - t.size.y) / 2.0)), t.size))
	var l := _rotulo("")
	_poner_en(l, _lengueta, Rect2(x + t.size.x + 5.0, 0, 40, size.y))
	return l


func _montar_cajon() -> void:
	_cajon = Panel.new()
	_cajon.name = "Cajon"
	_cajon.mouse_filter = Control.MOUSE_FILTER_STOP
	_cajon.add_theme_stylebox_override("panel", ArteCombate.placa(Disposicion.CAJON.size.y))
	_poner_en(_cajon, self, Rect2(Disposicion.CAJON.position - position, Disposicion.CAJON.size))
	_cajon.add_child(PanelInventario._flecha(false, Vector2(TITULO.position.x + 14.0, TITULO.get_center().y)))
	_poner_en(_rotulo("Inventario"), _cajon, TITULO.grow_individual(-28, 0, 0, 0))
	var plegar := Control.new()
	plegar.name = "Plegar"
	plegar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	plegar.gui_input.connect(_plegar_con_clic)
	_poner_en(plegar, _cajon, TITULO)
	_vender = Button.new()
	_vender.name = "Vender"
	_vender.focus_mode = Control.FOCUS_NONE
	PanelInventario._con_pestana(_vender)
	_vender.pressed.connect(_vender_elegida)
	_poner_en(_vender, _cajon, VENDER)
	Tecla.en(_vender, "vender", Tecla.DENTRO)
	var iconos: Array[Texture2D] = [ArteCombate.ICONO_PIEZA, ArteCombate.ICONO_CARTA]
	for i: int in 2:
		var p: String = ["piezas", "cartas"][i]
		var b := _pestana(p, ["Piezas", "Cartas"][i], iconos[i])
		_poner_en(b, _cajon, Rect2(PESTANAS + Vector2(0, i * PESTANAS_PASO), PESTANA.get_size()))
		b.get_node("Fila").size = PESTANA.get_size()
	_fila_piezas = HBoxContainer.new()
	_fila_piezas.name = "Piezas"
	_fila_piezas.add_theme_constant_override("separation", int(HUECO_RANURAS))
	_poner_en(_fila_piezas, _cajon, Rect2(RANURAS, Vector2.ZERO))
	for i: int in Economia.HUECOS:
		var b := RanuraInventario.boton("Inv%d" % i)
		b.pressed.connect(_pulsar.bind(i))
		b.button_down.connect(func() -> void: apretada.emit(i))
		b.mouse_entered.connect(func() -> void:
			if combate != null and i < combate.economia.items(bando).size():
				encima.emit("pieza", String(combate.economia.items(bando)[i])))
		b.mouse_exited.connect(func() -> void: encima.emit("", ""))
		_fila_piezas.add_child(b)
		Tecla.en(b, "hueco_%d" % (i + 1), Tecla.ESQUINA)
		_huecos.append(b)
	cartas = PanelCartas.new()
	cartas.add_theme_constant_override("separation", int(HUECO_RANURAS))
	cartas.encima.connect(func(id: String) -> void: encima.emit("carta" if id != "" else "", id))
	_poner_en(cartas, _cajon, Rect2(RANURAS, Vector2.ZERO))
	# los de la escena los buscan con %Inv0, %Vender
	for n: Node in _huecos + [_vender]:
		if owner != null:
			n.owner = owner
			n.unique_name_in_owner = true


# Una pestana de la cabecera: la placa pequena con su icono y su nombre.
func _pestana(p: String, texto: String, icono: Texture2D) -> Button:
	var b := Button.new()
	b.name = "Pestana_" + p
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.pressed.connect(ver.bind(p))
	b.pressed.connect(Sonido.efecto.bind("pestana"))
	b.mouse_entered.connect(func() -> void:
		_encima_de = p
		_pintar_pestanas())
	b.mouse_exited.connect(func() -> void:
		_encima_de = ""
		_pintar_pestanas())
	var placa := TextureRect.new()
	placa.texture = PESTANA
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(placa)
	# el icono y el nombre, centrados juntos (tambien si cambia el idioma)
	var fila := HBoxContainer.new()
	fila.name = "Fila"
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 3)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(fila)
	var t := ArteCombate.icono(icono, icono.get_height() / ArteCombate.DETALLE)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(t)
	var l := ArteCombate.texto(texto, 12)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(l)
	_pestanas[p] = b
	return b


# La placa pequena de las pestanas como fondo de un boton: se estira a lo
# ancho y se aclara al pasar el raton.
static func _con_pestana(b: Button) -> void:
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s := StyleBoxTexture.new()
		s.texture = PESTANA
		s.texture_margin_left = 13
		s.texture_margin_right = 13
		if estado.begins_with("hover") or estado == "pressed":
			s.modulate_color = ArteCombate.BRILLO
		elif estado == "disabled":
			s.modulate_color = Color(0.7, 0.66, 0.62)
		b.add_theme_stylebox_override(estado, s)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", ArteCombate.CREMA)
	b.add_theme_color_override("font_hover_color", ArteCombate.ORO)
	b.add_theme_color_override("font_pressed_color", ArteCombate.ORO)
	b.add_theme_color_override("font_disabled_color", ArteCombate.GRIS)
	b.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
	b.add_theme_constant_override("outline_size", 2)


# Flecha crema con borde oscuro: hacia arriba (abrir) o hacia abajo (plegar).
static func _flecha(arriba: bool, centro: Vector2) -> Polygon2D:
	var s: float = 1.0 if arriba else -1.0
	var borde := Polygon2D.new()
	borde.polygon = PackedVector2Array([Vector2(-8, 5 * s), Vector2(8, 5 * s), Vector2(0, -6 * s)])
	borde.color = ArteCombate.SOMBRA
	borde.position = centro
	var cara := Polygon2D.new()
	cara.polygon = PackedVector2Array([Vector2(-5.5, 3.5 * s), Vector2(5.5, 3.5 * s), Vector2(0, -4 * s)])
	cara.color = ArteCombate.CREMA
	borde.add_child(cara)
	return borde


func _rotulo(texto: String) -> Label:
	var l := ArteCombate.rotulo(texto, 14)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


# El tamano, una vez dentro: fuera del arbol un texto se mide con la letra
# por defecto, mas alta.
func _poner_en(n: Control, padre: Node, r: Rect2) -> void:
	padre.add_child(n)
	n.position = r.position
	if r.size != Vector2.ZERO:
		n.size = r.size


func _plegar_con_clic(e: InputEvent) -> void:
	var clic := e as InputEventMouseButton
	if clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT:
		Sonido.efecto("volver", "", 0.65)
		cerrar()


func alternar() -> void:
	if abierto:
		cerrar()
	else:
		abrir()


func abrir() -> void:
	if abierto:
		return
	abierto = true
	Sonido.efecto("boton", "", 0.65)
	_cajon.create_tween().tween_property(_cajon, "modulate:a", 1.0, 0.12).from(0.6)
	_cajon.show()
	_lengueta.hide()


func cerrar() -> void:
	abierto = false
	_cajon.hide()
	_lengueta.show()


func ver(p: String) -> void:
	pestana = p
	_fila_piezas.visible = p == "piezas"
	_vender.visible = p == "piezas"
	cartas.visible = p == "cartas"
	_pintar_pestanas()


# La pestana que se ve, encendida; la otra, apagada (algo menos con el raton).
func _pintar_pestanas() -> void:
	for k: String in _pestanas:
		var b: Button = _pestanas[k]
		b.set_pressed_no_signal(k == pestana)
		b.modulate = Color.WHITE if k == pestana else (ENCIMA if k == _encima_de else APAGADA)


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
		var ranura: RanuraInventario = b.get_node("Ranura")
		if i < inv.size():
			ranura.poner(TableroVista.textura_de(Pieza.new(String(inv[i]), bando)))
			b.disabled = not mi_turno
		else:
			ranura.poner(null)
			b.disabled = true
		b.modulate = ELEGIDA if i == seleccion else Color.WHITE
	if seleccion >= 0 and seleccion < inv.size():
		_vender.text = tr("VENDER (+%d)") % Economia.precio_venta(String(inv[seleccion]))
		_vender.disabled = not mi_turno
	else:
		_vender.text = tr("VENDER")
		_vender.disabled = true
	_cuenta_piezas.text = str(inv.size())
	_cuenta_cartas.text = str((combate.economia.cartas[bando] as Array).size())


func _pulsar(i: int) -> void:
	if i == seleccion:
		Sonido.efecto("volver", "", 0.6)
		soltar()
	else:
		elegir(i)


# Elige la pieza de la ranura i para desplegarla, en tu turno.
func elegir(i: int) -> bool:
	if combate == null or combate.acabado or combate.turno.bando != bando or i >= combate.economia.items(bando).size():
		return false
	if i == seleccion:
		return true
	if not combate.economia.puede_desplegar_mas(bando):
		aviso.emit("LIMITE DE PIEZAS POR TURNO")
	else:
		Sonido.efecto("seleccionar")
	seleccion = i
	elegido.emit(i)
	refrescar()
	return true


func textura_de(i: int) -> Texture2D:
	return (_huecos[i].get_node("Ranura") as RanuraInventario).textura


func rareza_de(i: int) -> String:
	var def: PiezaDef = Catalogo.pieza(String(combate.economia.items(bando)[i]))
	return def.rareza if def != null else Rareza.COMUN


# La de ese hueco va en la mano (-1: ninguna): en la ranura queda su silueta.
func en_mano(i: int) -> void:
	for j: int in _huecos.size():
		(_huecos[j].get_node("Ranura") as RanuraInventario).en_mano = j == i


func _vender_elegida() -> void:
	if seleccion >= 0:
		vender(seleccion)


# Vende la pieza de la ranura i, en tu turno.
func vender(i: int) -> bool:
	if combate == null or combate.acabado or combate.turno.bando != bando:
		return false
	if combate.economia.vender(bando, i) <= 0:
		return false
	vendida.emit(_huecos[i].get_global_rect().get_center())
	Sonido.efecto("monedas")
	soltar()
	return true


# A donde van las cartas de un sobre: la pestana de las cartas, o su cuenta
# si el cajon esta plegado.
func destino_cartas() -> Vector2:
	var donde: Control = _pestanas["cartas"] if _cajon.visible else _cuenta_cartas
	return donde.get_global_rect().get_center()


func destino_piezas(indice: int) -> Vector2:
	if abierto and pestana == "piezas" and indice >= 0 and indice < _huecos.size():
		return _huecos[indice].get_global_rect().get_center()
	var donde: Control = _pestanas["piezas"] if abierto else _cuenta_piezas
	return donde.get_global_rect().get_center()


func boton_vender() -> Button:
	return _vender


func boton_pestana(p: String) -> Button:
	return _pestanas.get(p) as Button


# Las seis ranuras de una pestana: las de las piezas o las de las cartas.
func huecos_de(p: String) -> Array[Button]:
	return _huecos if p == "piezas" else cartas.huecos
