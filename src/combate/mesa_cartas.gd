class_name MesaCartas
extends Control

# =========================================================
#  LAS CARTAS SOBRE LA MESA: las que salen de un sobre (AperturaSobre) o las
#  que esperaban en la bandeja, en grande y en fila. Cada una se usa, se
#  guarda o se vende por separado: la que tiene el raton encima se adelanta y
#  ensena debajo sus botones (y sus teclas, las de la carta abierta). Un clic
#  fuera, el boton de abajo, Espacio o Intro recogen todas.
#
#  Las cartas ya son tuyas: estan en el inventario o, si no caben, en la
#  bandeja, y alli van al recogerlas. Usar una recoge las demas y se lo deja
#  a la escena, que puede tener que pedir una casilla.
# =========================================================

signal aviso(texto: String)
signal vendida(desde: Vector2)         # de donde salen las monedas
signal usar(id: String)                # ya en la mano, la ultima
signal cerrada

const ESCALA := CaraCarta.ESCALA_ARTE
const HUECO := 28.0
const SUBE := 16.0                     # sobre el centro de la pantalla
const SALE := 0.35
const ENTRE := 0.22
const GUARDA := 0.4
const ADELANTA := 1.04                 # la que tiene el raton encima
const APAGADA := Color(0.72, 0.7, 0.68)
const ALTO_BOTON := 32.0
const BAJO_LA_CARTA := 12.0
const BOTON_TODAS := Vector2(230, 34)
const INTRO: Array[Key] = [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]

var combate: Combate
var bando: String = Bando.BLANCAS
var al_inventario := Vector2.ZERO      # a donde vuelan las que guardas
var a_la_bandeja := Vector2.ZERO       # y las que no caben
var lista: bool = false                # ya se pueden tocar
var _cartas: Array[CaraCarta] = []
var _mirada: int = -1
var _botones: HBoxContainer
var _usar: Button
var _guardar: Button
var _vender: Button
var _todas: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_botones = HBoxContainer.new()
	_botones.name = "Botones"
	_botones.add_theme_constant_override("separation", 5)
	_botones.hide()
	add_child(_botones)
	_usar = _boton("USAR", "usar", usar_mirada)
	_guardar = _boton("GUARDAR", "cerrar", guardar_mirada)
	_vender = _boton("VENDER", "vender", vender_mirada)
	_todas = Button.new()
	_todas.name = "Todas"
	_todas.focus_mode = Control.FOCUS_NONE
	_todas.add_theme_font_size_override("font_size", 15)
	ArteCombate.boton_placa(_todas, BOTON_TODAS.y)
	_todas.pressed.connect(recoger)
	_todas.hide()
	add_child(_todas)


func _boton(texto: String, atajo: String, accion: Callable) -> Button:
	var b := Button.new()
	b.name = texto.capitalize()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = ALTO_BOTON
	b.add_theme_font_size_override("font_size", 14)
	ArteCombate.boton_placa(b, ALTO_BOTON)
	b.pressed.connect(accion)
	_botones.add_child(b)
	Tecla.en(b, atajo, Tecla.DENTRO)
	return b


# Saca las cartas desde 'origen' a su sitio, una tras otra. 'revelar': con su
# onda y su sonido (las de un sobre).
func poner(c: Combate, p_bando: String, ids: Array[String], origen: Vector2, revelar: bool) -> void:
	combate = c
	bando = p_bando
	var lado: Vector2 = (CaraCarta.TAM * ESCALA).round()
	for i: int in ids.size():
		var cara := CaraCarta.new(ESCALA)
		cara.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(cara)
		cara.poner(ids[i], String(c.reyes[bando]))
		cara.size = lado
		cara.pivot_offset = lado / 2.0
		cara.position = origen - lado / 2.0
		cara.scale = Vector2.ONE * 0.15
		cara.modulate.a = 0.0
		cara.mouse_entered.connect(func() -> void: mirar(_cartas.find(cara)))
		cara.gui_input.connect(_al_tocar.bind(cara))
		_cartas.append(cara)
	var n: int = ids.size()
	for i: int in n:
		var tw := _cartas[i].create_tween()
		tw.tween_interval(ENTRE * i if revelar else 0.05 * i)
		tw.tween_property(_cartas[i], "modulate:a", 1.0, 0.1)
		tw.parallel().tween_property(_cartas[i], "position", _sitio(i, n), SALE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_cartas[i], "scale", Vector2.ONE, SALE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if revelar:
			tw.tween_callback(_revelar.bind(_sitio(i, n) + lado / 2.0, Catalogo.carta(ids[i]).rareza))
	get_tree().create_timer((ENTRE if revelar else 0.05) * (n - 1) + SALE + 0.05).timeout.connect(_dejar_tocar)


func _dejar_tocar() -> void:
	lista = true
	_todas.text = "GUARDAR TODAS" if _cartas.size() > 1 else "GUARDAR"
	_todas.size = BOTON_TODAS
	_todas.position = Vector2((size.x - BOTON_TODAS.x) / 2.0, size.y - 52.0)
	Tecla.en(_todas, "pasar_turno", Tecla.DENTRO)
	_todas.show()
	for i: int in _cartas.size():
		if _cartas[i].get_global_rect().has_point(get_global_mouse_position()):
			mirar(i)


func _sitio(i: int, n: int) -> Vector2:
	var lado: Vector2 = (CaraCarta.TAM * ESCALA).round()
	var ancho: float = lado.x * n + HUECO * (n - 1)
	return Vector2(size.x / 2.0 - ancho / 2.0 + (lado.x + HUECO) * i, size.y / 2.0 - SUBE - lado.y / 2.0).round()


func _revelar(centro: Vector2, r: String) -> void:
	var color: Color = Rareza.COLOR[r]
	Fx.anillo(self, centro, color, 110.0, 4.0, 0.5)
	if Rareza.indice(r) >= Rareza.indice(Rareza.RARA):
		Fx.estallido(self, centro, color, 10 + 8 * Rareza.indice(r), 180.0)
	Sonido.efecto("carta", "" if r == Rareza.COMUN else r)


# La carta i se adelanta, con sus botones debajo; las demas se apagan un poco.
func mirar(i: int) -> void:
	if not lista or i < 0 or i >= _cartas.size():
		return
	_mirada = i
	for k: int in _cartas.size():
		var tw := _cartas[k].create_tween().set_parallel()
		tw.tween_property(_cartas[k], "scale", Vector2.ONE * (ADELANTA if k == i else 1.0), 0.1)
		tw.tween_property(_cartas[k], "modulate", Color.WHITE if k == i else APAGADA, 0.1)
	_vender.text = tr("VENDER (+%d)") % Economia.venta_carta(_cartas[i].id)
	_usar.disabled = combate.puede_usar_id(_cartas[i].id) != ""
	_botones.show()
	_botones.size = Vector2.ZERO
	_botones.size = _botones.get_combined_minimum_size()
	var sitio: Vector2 = _sitio(i, _cartas.size())
	var lado: Vector2 = (CaraCarta.TAM * ESCALA).round()
	_botones.position = Vector2(sitio.x + (lado.x - _botones.size.x) / 2.0, sitio.y + lado.y + BAJO_LA_CARTA).round()


func _al_tocar(ev: InputEvent, cara: CaraCarta) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
		mirar(_cartas.find(cara))
		accept_event()


func _gui_input(ev: InputEvent) -> void:
	var b := ev as InputEventMouseButton
	if b != null and b.pressed and lista and b.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		recoger()
	accept_event()


# Las de la carta abierta, con la que miras; Espacio o Intro recogen. Ninguna
# llega al combate.
func _input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null:
		return
	get_viewport().set_input_as_handled()
	if not lista or not k.pressed or k.echo:
		return
	var aj: Node = get_node_or_null("/root/Ajustes")
	var atajo: String = aj.call("atajo_de", k.keycode) if aj != null else ""
	if k.keycode in INTRO or atajo in ["pasar_turno", "bandeja"]:
		recoger()
	elif atajo == "usar":
		usar_mirada()
	elif atajo == "vender":
		vender_mirada()
	elif atajo == "cerrar":
		guardar_mirada()


# ------------------------------------------------------------ con cada una

func usar_mirada() -> void:
	if not lista or _mirada < 0:
		return
	var id: String = _cartas[_mirada].id
	var pega: String = combate.puede_usar_id(id)
	if pega != "":
		aviso.emit(pega)
		return
	combate.economia.traer_a_la_mano(bando, id)
	var cara: CaraCarta = _cartas[_mirada]
	_cartas.remove_at(_mirada)
	var tw := cara.create_tween().set_parallel()
	tw.tween_property(cara, "scale", Vector2.ONE * 1.15, 0.2)
	tw.tween_property(cara, "modulate:a", 0.0, 0.2)
	cerrada.connect(func() -> void: usar.emit(id), CONNECT_ONE_SHOT)
	recoger()


func guardar_mirada() -> void:
	if not lista or _mirada < 0:
		return
	var id: String = _cartas[_mirada].id
	if not combate.economia.asegurar_en_inventario(bando, id):
		aviso.emit("HAZ SITIO EN EL INVENTARIO")
		return
	Sonido.efecto("volver")
	_llevar(_cartas[_mirada], al_inventario, 0.0)
	_quitar_mirada()


func vender_mirada() -> void:
	if not lista or _mirada < 0:
		return
	var cara: CaraCarta = _cartas[_mirada]
	vendida.emit(cara.get_global_rect().get_center())
	if not combate.economia.vender_una(bando, cara.id):
		return
	Sonido.efecto("monedas")
	Fx.estallido(self, cara.position + cara.size / 2.0, ArteCombate.ORO, 18, 200.0)
	var tw := cara.create_tween().set_parallel()
	tw.tween_property(cara, "scale", Vector2.ONE * 0.6, 0.2)
	tw.tween_property(cara, "modulate:a", 0.0, 0.2)
	tw.chain().tween_callback(cara.queue_free)
	_quitar_mirada()


# Las que quedan se juntan; sin ninguna, se acabo.
func _quitar_mirada() -> void:
	_cartas.remove_at(_mirada)
	_mirada = -1
	_botones.hide()
	if _cartas.is_empty():
		_cerrar(GUARDA)
		return
	for i: int in _cartas.size():
		var tw := _cartas[i].create_tween().set_parallel()
		tw.tween_property(_cartas[i], "position", _sitio(i, _cartas.size()), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_cartas[i], "modulate", Color.WHITE, 0.15)
		tw.tween_property(_cartas[i], "scale", Vector2.ONE, 0.15)


# Cada una a su sitio: el inventario o, si no cabe, la bandeja.
func recoger() -> void:
	if not lista:
		return
	for i: int in _cartas.size():
		var dentro: bool = combate.economia.asegurar_en_inventario(bando, _cartas[i].id)
		_llevar(_cartas[i], al_inventario if dentro else a_la_bandeja, 0.06 * i)
	_cerrar(0.06 * _cartas.size() + GUARDA * 0.6)
	_cartas.clear()


func _llevar(cara: CaraCarta, destino: Vector2, retardo: float) -> void:
	cara.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := cara.create_tween()
	tw.tween_interval(retardo)
	tw.tween_property(cara, "position", destino - cara.size / 2.0, GUARDA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(cara, "scale", Vector2.ONE * 0.1, GUARDA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(cara, "modulate:a", 0.3, GUARDA)
	tw.tween_callback(cara.queue_free)


func _cerrar(espera: float) -> void:
	lista = false
	_botones.hide()
	_todas.hide()
	get_tree().create_timer(espera).timeout.connect(func() -> void: cerrada.emit())
