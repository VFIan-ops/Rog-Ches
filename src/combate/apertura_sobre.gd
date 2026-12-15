class_name AperturaSobre
extends Control

# =========================================================
#  ABRIR UN SOBRE. Al comprarlo vuela de la vitrina al centro de la pantalla
#  y espera a que lo cortes: arrastras por encima y esa raya, del color de
#  la mejor carta que trae, es el corte (un clic suelto, Espacio o Intro
#  cortan por arriba). Al soltar se parte en dos por ahi; si trae algo mejor
#  que una comun, un aura de ese color crece y estalla. Luego salen las
#  cartas una a una, cada una con su onda y su sonido, a la mesa
#  (MesaCartas), donde se usan, se guardan o se venden. Mientras esta
#  abierta se come el raton y las teclas: no se juega con un sobre en la
#  mano. ensenar() saca a la mesa, sin sobre, las de la bandeja.
#
#  Las cartas ya estan en el inventario al comprarlo (Tienda): esto solo lo
#  ensena. El corte son dos copias del sobre con un shader que tira la mitad
#  que sobra en cada una (un corte en cualquier angulo no es un rectangulo).
# =========================================================

signal cerrada

const ALTO_SOBRE := 440.0          # casi toda la pantalla: es el momento del sobre
const SEPARA := 110.0              # lo que se aparta cada mitad
const CORTE_MINIMO := 24.0         # una raya mas corta es un clic
const CORTE_ARRIBA := 0.2          # el corte de un clic, a esta altura del sobre
const VELO := Color(0.03, 0.02, 0.01, 0.78)
const LLEGA := 0.45                # de la vitrina al centro
const PARTE := 0.55                # las dos mitades se separan y se apagan
const CRECE_AURA := 0.45
const AURA := {Rareza.RARA: 400.0, Rareza.EPICA: 520.0, Rareza.LEGENDARIA: 640.0}
const CORTE := """
shader_type canvas_item;
uniform vec2 a;
uniform vec2 b;
uniform float lado = 1.0;
void fragment() {
	vec2 d = b - a;
	if ((d.x * (UV.y - a.y) - d.y * (UV.x - a.x)) * lado < 0.0) {
		discard;
	}
}
"""

enum Fase { LLEGA, ESPERA, CORTA, ABRE, CARTAS, GUARDA }

static var _shader: Shader

var fase: Fase = Fase.LLEGA
var _ids: Array[String] = []
var _mejor: String = Rareza.COMUN
var _velo: ColorRect
var _sobre: TextureRect
var _base := Rect2()               # donde espera el sobre
var _raya: Line2D
var _brillo: Line2D
var _aviso: Label
var combate: Combate
var bando: String = Bando.BLANCAS
var mesa: MesaCartas
var _tiempo: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_velo = ColorRect.new()
	_velo.color = VELO
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.modulate.a = 0.0
	add_child(_velo)
	_aviso = ArteCombate.rotulo("", 16, ArteCombate.CREMA, 3, true)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.modulate.a = 0.0
	add_child(_aviso)
	mesa = MesaCartas.new()
	mesa.name = "Mesa"
	mesa.hide()
	mesa.cerrada.connect(_al_recoger)
	add_child(mesa)


# Ensena el sobre 'textura' con sus cartas: sale de 'desde' (su dibujo en la
# vitrina; sin el, del centro).
func abrir(textura: Texture2D, ids: Array[String], desde: Rect2) -> void:
	_ids = ids
	for id: String in ids:
		var r: String = Catalogo.carta(id).rareza
		if Rareza.indice(r) > Rareza.indice(_mejor):
			_mejor = r
	var centro: Vector2 = get_viewport_rect().size / 2.0
	var lado := Vector2(textura.get_width() * ALTO_SOBRE / textura.get_height(), ALTO_SOBRE)
	_base = Rect2(centro - lado / 2.0 - Vector2(0, 16), lado)
	_sobre = _dibujo(textura)
	var inicio: Rect2 = desde if desde.has_area() else Rect2(centro - lado * 0.05, lado * 0.1)
	_sobre.position = inicio.position
	_sobre.size = inicio.size
	_raya = _linea(ArteCombate.CREMA if _mejor == Rareza.COMUN else Rareza.COLOR[_mejor], 3.0)
	_brillo = _linea(Color(_raya.default_color, 0.35), 10.0)
	_poner_aviso("Arrastra por el sobre para abrirlo", _base.end.y + 22.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(_velo, "modulate:a", 1.0, 0.25)
	tw.tween_property(_sobre, "position", _base.position, LLEGA).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sobre, "size", _base.size, LLEGA).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		fase = Fase.ESPERA
		_sobre.pivot_offset = _base.size / 2.0)


# Sin sobre: las cartas de la bandeja, a la mesa.
func ensenar(ids: Array[String], desde: Vector2) -> void:
	fase = Fase.CARTAS
	create_tween().tween_property(_velo, "modulate:a", 1.0, 0.2)
	mesa.poner(combate, bando, ids, desde, false)
	mesa.show()


func _dibujo(textura: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = textura
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


func _linea(color: Color, ancho: float) -> Line2D:
	var l := Line2D.new()
	l.default_color = color
	l.width = ancho
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	l.visible = false
	add_child(l)
	return l


func _poner_aviso(texto: String, y: float) -> void:
	_aviso.text = tr(texto)
	_aviso.position = Vector2(0, y)
	_aviso.size = Vector2(get_viewport_rect().size.x, 20)
	move_child(_aviso, -1)


# Mientras espera, el sobre se mece y el aviso late.
func _process(delta: float) -> void:
	_tiempo += delta
	if fase == Fase.ESPERA:
		_sobre.rotation = sin(_tiempo * 2.0) * 0.03
		_sobre.position = _base.position + Vector2(0, sin(_tiempo * 1.6) * 4.0)
		_aviso.modulate.a = 0.65 + 0.35 * sin(_tiempo * 3.0)


func _gui_input(ev: InputEvent) -> void:
	var boton := ev as InputEventMouseButton
	if boton != null and boton.button_index == MOUSE_BUTTON_LEFT:
		if boton.pressed and fase == Fase.ESPERA:
			_empezar_corte(boton.position)
		elif not boton.pressed and fase == Fase.CORTA:
			_soltar_corte(boton.position)
		accept_event()
	elif ev is InputEventMouseMotion and fase == Fase.CORTA:
		_raya.set_point_position(1, (ev as InputEventMouseMotion).position)
		_brillo.set_point_position(1, _raya.get_point_position(1))


# Espacio o Intro cortan; ninguna tecla llega al combate.
func _input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or fase == Fase.CARTAS:
		return
	if fase == Fase.ESPERA and k.pressed and not k.echo and k.keycode in MesaCartas.INTRO:
		cortar_por_arriba()
	get_viewport().set_input_as_handled()


func _empezar_corte(donde: Vector2) -> void:
	fase = Fase.CORTA
	_sobre.rotation = 0.0
	_sobre.position = _base.position
	for l: Line2D in [_brillo, _raya]:
		l.points = PackedVector2Array([donde, donde])
		l.visible = true
		move_child(l, -1)


func _soltar_corte(donde: Vector2) -> void:
	var a: Vector2 = _raya.get_point_position(0)
	if a.distance_to(donde) < CORTE_MINIMO:
		if _base.has_point(a):
			cortar_por_arriba()
		else:
			_volver_a_esperar()
		return
	if not _cruza(a, donde):
		_volver_a_esperar()
		return
	cortar(a, donde)


func _volver_a_esperar() -> void:
	_raya.visible = false
	_brillo.visible = false
	fase = Fase.ESPERA


# Si la raya pasa por encima del sobre.
func _cruza(a: Vector2, b: Vector2) -> bool:
	for i: int in 33:
		if _base.has_point(a.lerp(b, i / 32.0)):
			return true
	return false


func cortar_por_arriba() -> void:
	var y: float = _base.position.y + _base.size.y * CORTE_ARRIBA
	cortar(Vector2(_base.position.x - 10.0, y), Vector2(_base.end.x + 10.0, y))


# Parte el sobre por la recta a-b: dos mitades que se separan y se apagan,
# el aura si trae algo bueno y, detras, las cartas.
func cortar(a: Vector2, b: Vector2) -> void:
	fase = Fase.ABRE
	_aviso.modulate.a = 0.0
	_sobre.rotation = 0.0
	_sobre.position = _base.position
	Sonido.efecto("abrir_sobre")
	var ua: Vector2 = (a - _base.position) / _base.size
	var ub: Vector2 = (b - _base.position) / _base.size
	var d: Vector2 = (b - a).normalized()
	var normal := Vector2(-d.y, d.x)
	for lado: float in [1.0, -1.0]:
		var mitad: TextureRect = _dibujo(_sobre.texture)
		mitad.position = _base.position
		mitad.size = _base.size
		mitad.pivot_offset = _base.size / 2.0
		var m := ShaderMaterial.new()
		m.shader = AperturaSobre._corte()
		m.set_shader_parameter("a", ua)
		m.set_shader_parameter("b", ub)
		m.set_shader_parameter("lado", lado)
		mitad.material = m
		var tw := mitad.create_tween().set_parallel()
		tw.tween_property(mitad, "position", _base.position + normal * lado * SEPARA + d * lado * 12.0, PARTE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mitad, "rotation", lado * 0.2, PARTE)
		tw.tween_property(mitad, "modulate:a", 0.0, PARTE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(mitad.queue_free)
	_sobre.hide()
	for l: Line2D in [_brillo, _raya]:
		l.points = PackedVector2Array([a, b])
		l.visible = true
		move_child(l, -1)
		var tw2 := l.create_tween().set_parallel()
		tw2.tween_property(l, "width", l.width * 2.0, 0.2)
		tw2.tween_property(l, "modulate:a", 0.0, 0.3)
	var centro: Vector2 = _base.get_center()
	if AURA.has(_mejor):
		_aura(centro)
		get_tree().create_timer(CRECE_AURA).timeout.connect(_sacar_cartas)
	else:
		get_tree().create_timer(PARTE * 0.6).timeout.connect(_sacar_cartas)


# Un resplandor del color de la mejor carta que crece, late y estalla.
func _aura(centro: Vector2) -> void:
	var color: Color = Rareza.COLOR[_mejor]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(color, 0.9), Color(color, 0.35), Color(color, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var aura := TextureRect.new()
	aura.texture = tex
	aura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(aura)
	move_child(aura, 1)   # sobre el velo, bajo todo lo demas
	var lado: float = AURA[_mejor]
	aura.size = Vector2.ONE * lado
	aura.pivot_offset = aura.size / 2.0
	aura.position = centro - aura.size / 2.0
	aura.scale = Vector2.ONE * 0.2
	var tw := aura.create_tween()
	tw.tween_property(aura, "scale", Vector2.ONE, CRECE_AURA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		Fx.estallido(self, centro, color, 18 + 10 * Rareza.indice(_mejor), 260.0)
		Fx.anillo(self, centro, color, lado * 0.35, 5.0, 0.6))
	tw.tween_property(aura, "scale", Vector2.ONE * 1.25, 0.2)
	tw.tween_property(aura, "modulate:a", 0.0, 0.6)
	tw.tween_callback(aura.queue_free)


# Las cartas salen del sobre a la mesa (MesaCartas), y cuando se recogen se va
# el velo.
func _sacar_cartas() -> void:
	fase = Fase.CARTAS
	mesa.poner(combate, bando, _ids, _base.get_center(), true)
	move_child(mesa, -1)
	mesa.show()


func _al_recoger() -> void:
	fase = Fase.GUARDA
	var fin := create_tween()
	fin.tween_property(_velo, "modulate:a", 0.0, 0.25)
	fin.tween_callback(func() -> void:
		cerrada.emit()
		queue_free())


static func _corte() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CORTE
	return _shader
