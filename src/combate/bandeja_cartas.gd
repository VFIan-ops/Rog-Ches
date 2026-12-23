class_name BandejaCartas
extends Control

# =========================================================
#  LA BANDEJA: las cartas de un sobre que no te caben en el inventario
#  (Economia.bandeja). A la derecha del tablero, bajo los gambits del rival:
#  apiladas en pequeno, con el borde de cada una a la vista para contarlas
#  de un vistazo, y en abanico con el raton encima. Solo se ve si hay alguna.
#  VENDER va arriba: el cajon del inventario, abierto, le tapa el pie.
#
#     clic (o la tecla B)  salen a la mesa en grande (MesaCartas), para
#                          usarlas, guardarlas o venderlas una a una
#     VENDER (+oro)        se venden todas de golpe
#     raton encima         la ficha dice que hace
#
#  Mientras quede alguna no se abre otro sobre (lo dice la tienda). Se toca
#  en tu turno, como el inventario.
# =========================================================

signal abierta(desde: Vector2)         # se quieren ver en la mesa
signal encima(id: String)              # para la ficha; "" = nada
signal vendida(desde: Vector2)         # de donde salen las monedas

const ESCALA := 0.15                   # las cartas, CaraCarta en pequeno
const ASOMA := 12.0                    # lo que se ve de cada una bajo la siguiente
const ABANICO := 16.0                  # y con el raton encima
const ALTO_BOTON := 22.0

var combate: Combate
var bando: String = Bando.BLANCAS
var _caras: Array[CaraCarta] = []
var _vender: Button
var _titulo: Label
var _abierta: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titulo = ArteCombate.rotulo("", 12, ArteCombate.CREMA, 3, true)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_titulo)
	_titulo.position = Vector2.ZERO
	_titulo.size = Vector2(size.x, 14)
	_vender = Button.new()
	_vender.name = "Vender"
	_vender.focus_mode = Control.FOCUS_NONE
	_vender.add_theme_font_size_override("font_size", 12)
	ArteCombate.boton_placa(_vender, ALTO_BOTON)
	add_child(_vender)
	_vender.position = Vector2(0, 16)
	_vender.size = Vector2(size.x, ALTO_BOTON)
	_vender.pressed.connect(_vender_todas)
	hide()


func montar(c: Combate, p_bando: String) -> void:
	combate = c
	bando = p_bando
	c.economia.cartas_cambiadas.connect(func(_b: String) -> void: refrescar())
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: refrescar())
	refrescar()


func refrescar() -> void:
	if combate == null:
		return
	var lista: Array = combate.economia.bandeja[bando]
	visible = not lista.is_empty()
	for cara: CaraCarta in _caras:
		cara.queue_free()
	_caras.clear()
	for i: int in lista.size():
		var cara := CaraCarta.new(ESCALA)
		cara.clip_contents = true   # en pequeno, el texto se saldria
		cara.mouse_filter = Control.MOUSE_FILTER_STOP
		cara.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_child(cara)
		cara.poner(String(lista[i]), String(combate.reyes[bando]))
		cara.size = CaraCarta.TAM * ESCALA
		cara.gui_input.connect(_al_pulsar)
		cara.mouse_entered.connect(func() -> void:
			_abanico(true)
			encima.emit(String(lista[i])))
		cara.mouse_exited.connect(func() -> void:
			_abanico(false)
			encima.emit(""))
		_caras.append(cara)
	_titulo.text = tr("BANDEJA") + " (%d)" % lista.size()
	_vender.text = tr("VENDER (+%d)") % combate.economia.valor_bandeja(bando)
	_vender.disabled = combate.turno.bando != bando or combate.acabado
	_colocar(false)


# En lo que queda bajo el boton, pegadas a la izquierda; con
# el raton encima se abren lo que quepa.
func _colocar(animar: bool) -> void:
	var n: int = _caras.size()
	if n == 0:
		return
	var lado: Vector2 = CaraCarta.TAM * ESCALA
	var paso: float = ABANICO if _abierta else ASOMA
	paso = minf(paso, (size.x - lado.x) / maxf(n - 1, 1))
	var ancho: float = lado.x + paso * (n - 1)
	var x0: float = (size.x - ancho) / 2.0
	for i: int in n:
		var sitio := Vector2(x0 + paso * i, size.y - lado.y)
		if animar:
			_caras[i].create_tween().tween_property(_caras[i], "position", sitio, 0.12)
		else:
			_caras[i].position = sitio


func _abanico(abierto: bool) -> void:
	_abierta = abierto
	_colocar(true)


func _al_pulsar(ev: InputEvent) -> void:
	var b := ev as InputEventMouseButton
	if b == null or not b.pressed or b.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	abrir()


# A la mesa, si es tu turno. Devuelve si habia algo que sacar.
func abrir() -> bool:
	if not visible or combate.acabado or combate.turno.bando != bando:
		return false
	encima.emit("")
	Sonido.efecto("carta")
	abierta.emit(get_global_rect().get_center())
	return true


func _vender_todas() -> void:
	if combate.acabado or combate.turno.bando != bando:
		return
	var desde: Vector2 = get_global_rect().get_center()
	if combate.economia.vender_bandeja(bando) > 0:
		vendida.emit(desde)
		Sonido.efecto("monedas")


func boton_vender() -> Button:
	return _vender
