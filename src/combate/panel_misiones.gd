class_name PanelMisiones
extends Control

# =========================================================
#  LAS MISIONES, en la barra de arriba: su icono y, al pasar el raton, el
#  cuadro con las tres (lo que piden, lo que pagan y una barra con lo que
#  llevas). El cuadro se queda abierto hasta que se mira otra cosa
#  (soltar) o se pulsa el icono o su tecla asignada (fijar). Un clic en una mision
#  la cambia por otra pagando: pregunta en la propia placa. La cumplida se
#  ve un momento, con su barra en verde, y deja su sitio a otra.
#
#  Las reglas, en Misiones; sin ellas (el tutorial) no se ve nada.
# =========================================================

signal aviso(texto: String)
signal cumplida(oro: int, desde: Vector2)

const ICONO := preload("res://assets/arte/combate/misiones.png")
const FONDO := preload("res://assets/arte/combate/cuadro_misiones.webp")
const LADO := 24.0
const CRECE := 1.1
const LLENO := Color(1.18, 1.16, 1.05)
# El cuadro, a la mitad de su dibujo; su filo derecho no llega a la tienda.
const CUADRO := Rect2(435, 50, 375, 208)
# Las tres placas de dentro (medidas del cuadro).
const PLACAS: Array[Rect2] = [
	Rect2(35, 39, 307, 35), Rect2(35, 88, 307, 35), Rect2(35, 137, 307, 35),
]
const LETRA := 13
const ALTO_BARRA := 4.0
const SE_VE := 1.2                # lo que tarda en irse la cumplida
const PREMIO := Color("ffbb33")
const ENCIMA := Color(1, 0.9, 0.6, 0.12)
const VIENE := 0.25

var misiones: Misiones
var fijo: bool = false
var _cuadro: TextureRect
var _placas: Array[Control] = []
var _pregunta: int = -1           # la placa que pregunta si se cambia
var _tw: Tween
var _reloj_renovar: Timer


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * LADO
	size = custom_minimum_size
	pivot_offset = size / 2.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Tecla.en(self, "misiones", Tecla.IZQUIERDA)
	mouse_entered.connect(func() -> void:
		_brillar(true)
		abrir())
	mouse_exited.connect(func() -> void: _brillar(false))
	_cuadro = TextureRect.new()
	_cuadro.name = "Cuadro"
	_cuadro.texture = FONDO
	_cuadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cuadro.mouse_filter = Control.MOUSE_FILTER_STOP
	_cuadro.top_level = true
	_cuadro.z_index = 40
	_cuadro.position = CUADRO.position
	_cuadro.size = CUADRO.size
	_cuadro.hide()
	add_child(_cuadro)
	var titulo := ArteCombate.rotulo("MISIONES", 14, ArteCombate.ORO, 3, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cuadro.add_child(titulo)
	titulo.position = Vector2(0, 13)
	titulo.size = Vector2(CUADRO.size.x, 20)
	for i: int in PLACAS.size():
		var p := Control.new()
		p.name = "Mision%d" % i
		p.position = PLACAS[i].position
		p.size = PLACAS[i].size
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.gui_input.connect(_al_tocar.bind(i))
		p.mouse_entered.connect(func() -> void: p.self_modulate = LLENO; p.queue_redraw())
		p.mouse_exited.connect(func() -> void: p.self_modulate = Color.WHITE; p.queue_redraw())
		p.draw.connect(_pintar_placa.bind(i))
		_cuadro.add_child(p)
		_placas.append(p)
	_reloj_renovar = Timer.new()
	_reloj_renovar.one_shot = true
	_reloj_renovar.wait_time = SE_VE
	_reloj_renovar.timeout.connect(_renovar_cumplidas)
	add_child(_reloj_renovar)


func _draw() -> void:
	draw_texture_rect(ICONO, Rect2(Vector2.ZERO, size), false)


func _gui_input(ev: InputEvent) -> void:
	var b := ev as InputEventMouseButton
	if b != null and b.pressed and b.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		fijar()
		accept_event()


func montar(m: Misiones) -> void:
	_reloj_renovar.stop()
	if misiones != null:
		misiones.cambiadas.disconnect(refrescar)
		misiones.cumplida.disconnect(_al_cumplir)
	misiones = m
	visible = m != null
	fijo = false
	_cuadro.hide()
	_pregunta = -1
	if m != null:
		m.cambiadas.connect(refrescar)
		m.cumplida.connect(_al_cumplir)
	refrescar()


func abierto() -> bool:
	return _cuadro.visible


func abrir() -> void:
	if misiones == null:
		return
	refrescar()
	_cuadro.show()


# Mirar otra cosa (una pieza, una carta...) lo cierra, si no esta fijo.
func soltar() -> void:
	if not fijo:
		_cerrar()


# Su atajo o un clic en el icono: lo deja fijo, o lo cierra.
func fijar() -> void:
	if misiones == null:
		return
	fijo = not fijo
	Sonido.efecto("boton" if fijo else "volver", "", 0.65)
	if fijo:
		abrir()
	else:
		_cerrar()


func _cerrar() -> void:
	_pregunta = -1
	_cuadro.hide()


func _brillar(si: bool) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_parallel()
	_tw.tween_property(self, "scale", Vector2.ONE * (CRECE if si else 1.0), 0.12)
	_tw.tween_property(self, "self_modulate", LLENO if si else Color.WHITE, 0.12)


# ------------------------------------------------------------ las placas

func refrescar() -> void:
	if misiones == null:
		return
	for i: int in _placas.size():
		_rellenar(i)


func _rellenar(i: int) -> void:
	var p: Control = _placas[i]
	for h: Node in p.get_children():
		p.remove_child(h)
		h.queue_free()
	p.queue_redraw()
	var id: String = misiones.activas[i]
	if id == "":
		return
	if i == _pregunta:
		_rellenar_pregunta(p)
		return
	var datos: Array = Misiones.LISTA[id]
	var l := ArteCombate.rotulo(datos[0], LETRA, ArteCombate.CREMA, 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	l.position = Vector2(4, 0)
	l.size = Vector2(p.size.x - 8, 16)
	_que_quepa(l)
	var hecha: bool = misiones.hecha(i)
	var pie: String = tr("CUMPLIDA") + "   " if hecha else ""
	pie += tr("+%d oro") % int(datos[1])
	if misiones.meta(i) > 1:
		pie += "   %d/%d" % [misiones.progreso[i], misiones.meta(i)]
	var l2 := ArteCombate.rotulo(pie, LETRA, ArteCombate.VERDE if hecha else PREMIO, 2)
	l2.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l2)
	l2.position = Vector2(4, 14)
	l2.size = Vector2(p.size.x - 8, 16)


# "¿Cambiarla por otra?" con su precio, SI y NO.
func _rellenar_pregunta(p: Control) -> void:
	var l := ArteCombate.rotulo("¿Cambiarla por otra?", LETRA, ArteCombate.CREMA, 2)
	p.add_child(l)
	l.position = Vector2(12, 8)
	var moneda: TextureRect = ArteCombate.icono(ArteCombate.MONEDA, 13)
	p.add_child(moneda)
	moneda.position = Vector2(167, 11)
	var precio := ArteCombate.rotulo(str(Misiones.PRECIO_CAMBIO), LETRA, PREMIO, 2)
	p.add_child(precio)
	precio.position = Vector2(183, 8)
	for n: int in 2:
		var b := Button.new()
		b.name = ["Si", "No"][n]
		b.text = ["SÍ", "NO"][n]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", LETRA)
		ArteCombate.boton_placa(b, 24)
		b.position = Vector2(200 + 52 * n, 3)
		b.size = Vector2(48, 24)
		b.pressed.connect(_responder.bind(n == 0))
		p.add_child(b)


func _que_quepa(l: Label) -> void:
	var tam: int = LETRA
	while tam > 9 and l.get_theme_font("font").get_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > l.size.x:
		tam -= 1
		l.add_theme_font_size_override("font_size", tam)


# Debajo de la placa, lo que llevas (las de un solo paso no tienen barra).
func _pintar_placa(i: int) -> void:
	var p: Control = _placas[i]
	if p.self_modulate != Color.WHITE:
		p.draw_rect(Rect2(Vector2(2, 1), p.size - Vector2(4, 2)), ENCIMA)
	if misiones == null or misiones.activas[i] == "" or misiones.meta(i) <= 1:
		return
	var caja := Rect2(10, p.size.y + 3, p.size.x - 20, ALTO_BARRA)
	p.draw_rect(caja, ArteCombate.SOMBRA)
	var k: float = float(misiones.progreso[i]) / misiones.meta(i)
	var dentro: Rect2 = caja.grow(-1)
	dentro.size.x *= k
	p.draw_rect(dentro, ArteCombate.VERDE if misiones.hecha(i) else ArteCombate.ORO)


func _al_tocar(ev: InputEvent, i: int) -> void:
	var b := ev as InputEventMouseButton
	if b == null or not b.pressed or not b.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	if misiones.activas[i] == "" or misiones.hecha(i) or i == _pregunta:
		return
	_pregunta = i
	Sonido.efecto("boton")
	refrescar()


func _responder(si: bool) -> void:
	var i: int = _pregunta
	_pregunta = -1
	if not si:
		Sonido.efecto("volver")
	elif misiones.cambiar(i):
		Sonido.efecto("cambiar_tienda")
		_entrar(i)
	else:
		aviso.emit(PanelTienda.SIN_ORO)
	refrescar()


# La mision nueva aparece en su hueco.
func _entrar(i: int) -> void:
	_placas[i].modulate.a = 0.0
	_placas[i].create_tween().tween_property(_placas[i], "modulate:a", 1.0, VIENE)


func _al_cumplir(_i: int, oro: int) -> void:
	cumplida.emit(oro, get_global_rect().get_center())
	if _reloj_renovar.is_stopped():
		_reloj_renovar.start()


func _renovar_cumplidas() -> void:
	if misiones == null:
		return
	for i: int in _placas.size():
		if misiones.hecha(i):
			_entrar(i)
	misiones.renovar()
