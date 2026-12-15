class_name HieloVista
extends Node2D

# =========================================================
#  EL HIELO DE LAS PIEZAS CONGELADAS (dentro de TableroVista, debajo de las
#  piezas). Al congelarse una pieza:
#   - su casilla se cubre de escarcha desde una esquina y queda una losa de
#     hielo (assets/arte/tablero/hielo), translucida para que se vea el tablero
#   - la pieza se hiela desde los pies (shaders/hielo_pieza), con el azul de
#     su bando: claro las blancas, mas hondo las negras
#  Al deshelarse la pieza se agrieta y tirita, el hielo salta en esquirlas y
#  la losa se derrite (tira de 8 fotogramas, assets/arte/tablero/deshielo).
#  Lo que ya estaba helado al montar sale helado, sin animacion.
# =========================================================

const LOSA := preload("res://assets/arte/tablero/hielo.png")
const DESHIELO := preload("res://assets/arte/tablero/deshielo.png")
const ESCARCHA := preload("res://src/combate/shaders/escarcha_casilla.gdshader")
const HIELO_PIEZA := preload("res://src/combate/shaders/hielo_pieza.gdshader")
const ALFA_LOSA := 0.6
const COLOR_BLANCAS := Color(0.80, 0.94, 1.0)
const COLOR_NEGRAS := Color(0.36, 0.70, 1.0)
const ENTRA := 0.5           # lo que tarda en cuajar
const GRIETA := 0.22         # lo que tarda en agrietarse antes de romper
const SALE := 0.28           # lo que tarda en irse una vez roto
const FOTOGRAMA_DESHIELO := 0.125
const ESQUIRLAS := 10

var vista: TableroVista
var _t: float = 0.0
var _losas: Dictionary = {}    # Pieza -> Sprite2D (la losa de su casilla)
var _nevando: Dictionary = {}  # casilla -> segundos que faltan para que se hiele


func reiniciar() -> void:
	_t = 0.0
	for s: Variant in _losas.values():
		(s as Node).queue_free()
	_losas.clear()
	_nevando.clear()


# La pieza de 'c' no se vera helada hasta dentro de 'segundos' (FxNevada).
func esperar(c: Vector2i, segundos: float) -> void:
	_nevando[c] = segundos


func nevando(c: Vector2i) -> bool:
	return _nevando.has(c)


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	_t += delta
	for c: Vector2i in _nevando.keys():
		_nevando[c] -= delta
		if _nevando[c] <= 0.0:
			_nevando.erase(c)
	var t: TableroEstado = vista.combate.tablero
	var heladas: Dictionary = {}
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for c: Vector2i in t.casillas_de(b):
			var p: Pieza = t.pieza_en(c)
			if p.congelada <= 0 or (nevando(c) and not _losas.has(p)):
				continue
			heladas[p] = true
			# solo se anima la que se hiela ahora; un sprite rehecho sale helado
			var nueva: bool = not _losas.has(p)
			var animar: bool = nueva and _t > 0.2
			if nueva:
				_losas[p] = _losa(c, animar)
			var losa: Sprite2D = _losas[p]
			losa.position = _centro(c)
			losa.visible = not vista.oculta(c)
			var s: Sprite2D = vista.sprite_en(c)
			if s != null and not _helada(s):
				_helar(s, p.bando, animar)
	for p: Variant in _losas.keys():
		if heladas.has(p):
			continue
		var losa: Sprite2D = _losas[p]
		_losas.erase(p)
		var c: Vector2i = t.casilla_de(p)
		if c == Vector2i(-1, -1):
			losa.queue_free()   # ya no esta: no hay nada que deshelar
			continue
		_derretir(losa)
		var s: Sprite2D = vista.sprite_en(c)
		if s != null and _helada(s):
			_romper(s)


func _centro(c: Vector2i) -> Vector2:
	return vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0


# ------------------------------------------------------------ la losa

func _losa(c: Vector2i, animar: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = LOSA
	s.scale = Vector2.ONE * TableroVista.LADO / float(LOSA.get_width())
	s.modulate.a = ALFA_LOSA
	s.position = _centro(c)
	add_child(s)
	if animar:
		var mat := ShaderMaterial.new()
		mat.shader = ESCARCHA
		mat.set_shader_parameter("lienzo", LOSA.get_size())
		mat.set_shader_parameter("semilla", float(posmod(c.x * 17 + c.y * 11, 23)) / 23.0)
		s.material = mat
		var tw := s.create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("avance", v), 0.0, 1.0, ENTRA)
		tw.tween_callback(func() -> void: s.material = null)
	return s


func _derretir(losa: Sprite2D) -> void:
	losa.material = null
	losa.texture = DESHIELO
	losa.hframes = floori(float(DESHIELO.get_width()) / DESHIELO.get_height())
	losa.frame = 0
	var tw := losa.create_tween()
	tw.tween_property(losa, "frame", losa.hframes - 1, FOTOGRAMA_DESHIELO * (losa.hframes - 1))
	tw.tween_interval(FOTOGRAMA_DESHIELO)
	tw.tween_callback(losa.queue_free)


# ------------------------------------------------------------ la pieza

static func _helada(s: Sprite2D) -> bool:
	var m := s.material as ShaderMaterial
	return m != null and m.shader == HIELO_PIEZA


func _helar(s: Sprite2D, bando: String, animar: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = HIELO_PIEZA
	mat.set_shader_parameter("color_hielo", COLOR_NEGRAS if bando == Bando.NEGRAS else COLOR_BLANCAS)
	mat.set_shader_parameter("congelacion", 0.0 if animar else 1.0)
	s.material = mat
	if animar:
		s.create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("congelacion", v), 0.0, 1.0, ENTRA) \
			.set_ease(Tween.EASE_OUT)


# El hielo no se funde: se parte. Primero se agrieta y la pieza tirita;
# luego salta en esquirlas y se va.
func _romper(s: Sprite2D) -> void:
	var mat := s.material as ShaderMaterial
	var tw := s.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("rotura", v), 0.0, 1.0, GRIETA) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _esquirlas(s.position + Vector2(0, -TableroVista.LADO * 0.3), mat))
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("congelacion", v), 1.0, 0.0, SALE) \
		.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if s.material == mat:
			s.material = null)
	var giro := s.create_tween()
	for i: int in 5:
		giro.tween_property(s, "rotation", deg_to_rad(2.2) * (1.0 if i % 2 == 0 else -1.0), GRIETA / 5.0)
	giro.tween_property(s, "rotation", 0.0, 0.06)


func _esquirlas(centro: Vector2, mat: ShaderMaterial) -> void:
	var col: Color = mat.get_shader_parameter("color_hielo")
	for i: int in ESQUIRLAS:
		var q := Polygon2D.new()
		var lado: float = randf_range(3.0, 6.0)
		var alto: float = lado * randf_range(0.6, 1.4)
		q.polygon = PackedVector2Array([Vector2(-lado, -alto), Vector2(lado, -alto), Vector2(lado, alto), Vector2(-lado, alto)]) \
			if i % 2 == 0 else PackedVector2Array([Vector2(0, -alto), Vector2(lado, alto), Vector2(-lado, alto)])
		q.scale = Vector2.ONE * 0.5
		q.color = col.lightened(randf_range(0.0, 0.45))
		q.position = centro
		vista.capa_fx.add_child(q)
		var dir: Vector2 = Vector2.from_angle(randf_range(-PI * 0.95, -PI * 0.05))
		var lejos: Vector2 = centro + dir * randf_range(16.0, 34.0)
		var dura: float = randf_range(0.35, 0.55)
		var tw := q.create_tween().set_parallel()
		tw.tween_property(q, "position:x", lejos.x, dura)
		tw.tween_property(q, "position:y", lejos.y, dura * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(q, "position:y", lejos.y + 26.0, dura * 0.6).set_delay(dura * 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(q, "rotation", randf_range(-4.0, 4.0), dura)
		tw.tween_property(q, "modulate:a", 0.0, dura * 0.5).set_delay(dura * 0.5)
		tw.chain().tween_callback(q.queue_free)
