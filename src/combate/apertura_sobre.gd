class_name AperturaSobre
extends Control

# =========================================================
#  ABRIR UN SOBRE. Al comprarlo vuela de la vitrina al centro de la pantalla
#  y espera el corte. La estela sigue el ratón. Al cruzar el sobre se
#  enciende su filo, cae la tapa y las cartas asoman de la funda.
#  Un clic en el sobre, Espacio o Intro cortan por arriba. Luego salen las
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
const CORTE_MINIMO := 18.0         # una raya mas corta es un clic
const CORTE_ARRIBA := 0.34
const PUNTOS_HOJA := 24
const PAUSA_FILO := [0.18, 0.36, 0.54, 0.756]   # de común a legendaria
const TIEMPO_TAPA := 0.77
const TIEMPO_FUNDA := 0.32          # las cartas asoman antes de salir
const VELO := Color(0.03, 0.02, 0.01, 0.78)
const LLEGA := 0.45                # de la vitrina al centro
const PARTE := 0.55                # las dos mitades se separan y se apagan
const CRECE_AURA := 0.45
const AURA := {Rareza.RARA: 400.0, Rareza.EPICA: 520.0, Rareza.LEGENDARIA: 640.0}
const CORTE := preload("res://src/combate/shaders/corte_sobre.gdshader")

enum Fase { LLEGA, ESPERA, CORTA, ABRE, CARTAS, GUARDA }

var fase: Fase = Fase.LLEGA
var _ids: Array[String] = []
var _mejor: String = Rareza.COMUN
var _velo: ColorRect
var _sobre: TextureRect
var _base := Rect2()               # donde espera el sobre
var _raya: Line2D
var _brillo: Line2D
var _estela := PackedVector2Array()
var _ultimo := Vector2.ZERO
var _recorrido: float
var _entrada := Vector2.ZERO
var _salida := Vector2.ZERO
var _tramo_valido := PackedVector2Array()
var _asoman: Control
var _boca := Vector2.ZERO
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
	_brillo = _linea(Rareza.COLOR[_mejor] if _mejor != Rareza.COMUN else ArteCombate.CREMA, 20.0)
	_raya = _linea(Color("fff7e6"), 7.0)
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
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	var perfil := Curve.new()
	perfil.add_point(Vector2(0, 0.12))
	perfil.add_point(Vector2(0.6, 0.56))
	perfil.add_point(Vector2(1, 1))
	l.width_curve = perfil
	var cola := Gradient.new()
	cola.colors = PackedColorArray([Color(color, 0.12), color])
	l.gradient = cola
	l.antialiased = true
	l.z_index = 6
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
		_seguir_corte((ev as InputEventMouseMotion).position)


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
	_estela = PackedVector2Array([donde])
	_ultimo = donde
	_recorrido = 0.0
	_tramo_valido.clear()
	for l: Line2D in [_brillo, _raya]:
		l.points = _estela
		l.visible = true
		l.modulate.a = 1.0


func _seguir_corte(donde: Vector2) -> void:
	if donde.is_equal_approx(_ultimo):
		return
	var tramo: PackedVector2Array = _recortar_tramo(_base, _ultimo, donde)
	if tramo.size() == 2:
		if _tramo_valido.is_empty():
			_entrada = tramo[0]
		_salida = tramo[1]
		_tramo_valido = tramo
	_recorrido += _ultimo.distance_to(donde)
	_ultimo = donde
	_estela.append(donde)
	if _estela.size() > PUNTOS_HOJA:
		_estela.remove_at(0)
	_brillo.points = _estela
	_raya.points = _estela


func _soltar_corte(donde: Vector2) -> void:
	_seguir_corte(donde)
	if _recorrido < CORTE_MINIMO:
		if _base.has_point(donde):
			cortar_por_arriba()
		else:
			_volver_a_esperar()
		return
	if _tramo_valido.is_empty():
		_volver_a_esperar()
		return
	if _recortar_tramo(_base, _entrada, _salida).is_empty():
		cortar(_tramo_valido[0], _tramo_valido[1])
	else:
		cortar(_entrada, _salida)


func _volver_a_esperar() -> void:
	_raya.visible = false
	_brillo.visible = false
	fase = Fase.ESPERA


# Recorta un tramo exacto. También cuenta un tajo rápido que salta el sobre
# entero entre dos eventos de ratón.
static func _recortar_tramo(caja: Rect2, a: Vector2, b: Vector2) -> PackedVector2Array:
	var d: Vector2 = b - a
	var entra: float = 0.0
	var sale: float = 1.0
	for eje: int in 2:
		if is_zero_approx(d[eje]):
			if a[eje] <= caja.position[eje] or a[eje] >= caja.end[eje]:
				return []
			continue
		var t0: float = (caja.position[eje] - a[eje]) / d[eje]
		var t1: float = (caja.end[eje] - a[eje]) / d[eje]
		entra = maxf(entra, minf(t0, t1))
		sale = minf(sale, maxf(t0, t1))
	if (sale - entra) * d.length() < 1.0:
		return []
	return PackedVector2Array([a.lerp(b, entra), a.lerp(b, sale)])


func cortar_por_arriba() -> void:
	var y: float = _base.position.y + _base.size.y * CORTE_ARRIBA
	cortar(Vector2(_base.position.x - 10.0, y), Vector2(_base.end.x + 10.0, y))


# La recta del gesto es la costura. La tapa cae primero y la funda se queda.
func cortar(a: Vector2, b: Vector2) -> void:
	if fase != Fase.ESPERA and fase != Fase.CORTA:
		return
	var d: Vector2 = (b - a).normalized()
	var alcance: float = _base.size.length() + a.distance_to(_base.get_center()) + b.distance_to(_base.get_center())
	var costura: PackedVector2Array = _recortar_tramo(_base, a - d * alcance, b + d * alcance)
	if costura.is_empty():
		_volver_a_esperar()
		return
	fase = Fase.ABRE
	_aviso.modulate.a = 0.0
	_sobre.rotation = 0.0
	_sobre.position = _base.position
	Sonido.efecto("abrir_sobre")
	_boca = (costura[0] + costura[1]) * 0.5
	var normal := Vector2(-d.y, d.x)
	var lado_tapa: float = -1.0 if normal.y >= 0.0 else 1.0
	var hacia_tapa: Vector2 = normal * lado_tapa
	var pausa: float = PAUSA_FILO[Rareza.indice(_mejor)]
	var funda: TextureRect = _mitad(normal, -lado_tapa, false)
	var tapa: TextureRect = _mitad(normal, lado_tapa, true)
	_sobre.hide()
	for l: Line2D in [_brillo, _raya]:
		l.create_tween().tween_property(l, "modulate:a", 0.0, 0.16)
	_encender_filo(tapa, pausa)
	_encender_filo(funda, pausa)
	_dejar_caer_tapa(tapa, hacia_tapa, pausa)
	_asomar_cartas(hacia_tapa, pausa)
	var salida: float = pausa + TIEMPO_TAPA + TIEMPO_FUNDA
	if AURA.has(_mejor):
		_aura(salida)
	var apertura := create_tween()
	apertura.tween_interval(salida)
	apertura.tween_callback(_sacar_cartas)
	var caer := funda.create_tween()
	caer.tween_interval(salida + 0.12)
	caer.tween_property(funda, "position:y", _base.position.y + _base.size.y, PARTE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	caer.parallel().tween_property(funda, "rotation", -0.16, PARTE)
	caer.parallel().tween_property(funda, "modulate:a", 0.0, PARTE * 0.7).set_delay(PARTE * 0.3)
	caer.tween_callback(funda.queue_free)


func _mitad(normal: Vector2, lado: float, tapa: bool) -> TextureRect:
	var mitad: TextureRect = _dibujo(_sobre.texture)
	mitad.name = "Tapa" if tapa else "Funda"
	mitad.position = _base.position
	mitad.size = _base.size
	mitad.pivot_offset = _boca - _base.position
	mitad.z_index = 4 if tapa else 2
	var m := ShaderMaterial.new()
	m.shader = CORTE
	m.set_shader_parameter("punto", (_boca - _base.position) / _base.size)
	m.set_shader_parameter("medida", _base.size)
	m.set_shader_parameter("normal", normal)
	m.set_shader_parameter("lado", lado)
	m.set_shader_parameter("color_filo", _brillo.default_color)
	mitad.material = m
	return mitad


func _encender_filo(mitad: TextureRect, pausa: float) -> void:
	var mat := mitad.material as ShaderMaterial
	var tw := mitad.create_tween()
	tw.tween_method(func(ancho: float) -> void: mat.set_shader_parameter("ancho_luz", ancho),
		2.0, 54.0, pausa * 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(pausa * 0.45)
	tw.tween_method(func(luz: float) -> void: mat.set_shader_parameter("luz", luz), 1.0, 0.0, 0.20)


func _dejar_caer_tapa(tapa: TextureRect, hacia: Vector2, pausa: float) -> void:
	var rebote := tapa.create_tween()
	rebote.tween_interval(pausa)
	rebote.tween_property(tapa, "position", _base.position + hacia * 22.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	rebote.tween_property(tapa, "position", _base.position + Vector2(hacia.x * 64.0 + 28.0, _base.size.y * 1.12),
		TIEMPO_TAPA - 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	rebote.parallel().tween_property(tapa, "rotation", 0.47 if hacia.x >= 0.0 else -0.47, TIEMPO_TAPA - 0.14)
	rebote.parallel().tween_property(tapa, "modulate:a", 0.0, 0.24).set_delay(0.39)
	rebote.tween_callback(tapa.queue_free)


func _asomar_cartas(hacia: Vector2, pausa: float) -> void:
	_asoman = Control.new()
	_asoman.name = "CartasEnLaFunda"
	_asoman.position = _base.position
	_asoman.size = _base.size
	_asoman.clip_contents = true
	_asoman.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_asoman.z_index = 1
	_asoman.modulate.a = 0.0
	add_child(_asoman)
	var escala: float = minf(0.48, _base.size.x * 0.62 / CaraCarta.TAM.x)
	var boca_local: Vector2 = _boca - _base.position
	for i: int in _ids.size():
		var carta := CaraCarta.new(escala)
		carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_asoman.add_child(carta)
		carta.poner(_ids[i], String(combate.reyes[bando]))
		var centro: Vector2 = boca_local - hacia * 58.0 + Vector2(i * 19.0 - (_ids.size() - 1) * 9.5, 0)
		carta.position = centro - carta.size * 0.5
		var tw := carta.create_tween()
		tw.tween_interval(pausa + 0.22)
		tw.tween_property(carta, "position", carta.position + hacia * 48.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var muestra := _asoman.create_tween()
	muestra.tween_interval(pausa + 0.14)
	muestra.tween_property(_asoman, "modulate:a", 1.0, 0.18)


# Un resplandor del color de la mejor carta que crece, late y estalla.
func _aura(salida: float) -> void:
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
	aura.position = _boca - aura.size / 2.0
	aura.scale = Vector2.ONE * 0.2
	var tw := aura.create_tween()
	tw.tween_property(aura, "scale", Vector2.ONE, CRECE_AURA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(aura, "position", _base.get_center() - aura.size / 2.0, salida)
	tw.tween_property(aura, "scale", Vector2.ONE * 1.25, 0.2)
	tw.tween_property(aura, "modulate:a", 0.0, 0.6)
	tw.tween_callback(aura.queue_free)


# Las cartas salen del sobre a la mesa (MesaCartas), y cuando se recogen se va
# el velo.
func _sacar_cartas() -> void:
	if fase != Fase.ABRE:
		return
	fase = Fase.CARTAS
	if _asoman != null:
		_asoman.hide()
		_asoman.queue_free()
		_asoman = null
	if AURA.has(_mejor):
		var color: Color = Rareza.COLOR[_mejor]
		Fx.estallido(self, _boca, color, 18 + 10 * Rareza.indice(_mejor), 260.0)
		Fx.anillo(self, _boca, color, float(AURA[_mejor]) * 0.35, 5.0, 0.6)
	mesa.poner(combate, bando, _ids, _boca, true)
	move_child(mesa, -1)
	mesa.show()


func _al_recoger() -> void:
	fase = Fase.GUARDA
	var fin := create_tween()
	fin.tween_property(_velo, "modulate:a", 0.0, 0.25)
	fin.tween_callback(func() -> void:
		cerrada.emit()
		queue_free())
