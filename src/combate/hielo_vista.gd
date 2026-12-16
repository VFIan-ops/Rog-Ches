class_name HieloVista
extends Node2D

# =========================================================
#  EL HIELO DE LAS PIEZAS Y LAS CASILLAS. El mismo shader sube desde abajo
#  y se agrieta al deshelarse. La casilla es translucida para conservar
#  su color, y la pieza lleva el azul de su bando. Gelu y el emperador
#  tambien pueden cubrir una casilla vacia.
# =========================================================

const HIELO_PIEZA := preload("res://src/combate/shaders/hielo_pieza.gdshader")
const ALFA_CASILLA := 0.36
const COLOR_CASILLA_CLARA := Color(0.43, 0.75, 1.0)
const COLOR_BLANCAS := Color(0.80, 0.94, 1.0)
const COLOR_NEGRAS := Color(0.36, 0.70, 1.0)
const ENTRA := 0.5           # lo que tarda en cuajar
const GRIETA := 0.22         # lo que tarda en agrietarse antes de romper
const SALE := 0.28           # lo que tarda en irse una vez roto
const ESQUIRLAS := 10

var vista: TableroVista
var _t: float = 0.0
var _piezas_heladas: Dictionary[Pieza, Vector2i] = {}
var _nevando: Dictionary = {}  # casilla -> segundos que faltan para que se hiele
var _casillas: Dictionary[Vector2i, ColorRect] = {}
var _efectos: Dictionary[Vector2i, Tween] = {}   # null mientras Gelu la cubre


func reiniciar() -> void:
	_t = 0.0
	for salida: Tween in _efectos.values():
		if salida != null:
			salida.kill()
	for efecto: Node in get_children():
		efecto.queue_free()
	_piezas_heladas.clear()
	_nevando.clear()
	_casillas.clear()
	_efectos.clear()


func onda(centro: Vector2i, casillas: Array[Vector2i]) -> void:
	for q: Vector2i in casillas:
		var paso: int = maxi(absi(q.x - centro.x), absi(q.y - centro.y))
		var retraso: float = TableroVista.DURACION_JUGADA + float(paso - 1) * 0.10
		esperar(q, retraso)
		helar_casilla(q, retraso, ENTRA + 0.12)


# La pieza de 'c' no se vera helada hasta que llegue la onda del emperador.
func esperar(c: Vector2i, segundos: float) -> void:
	_nevando[c] = segundos


func nevando(c: Vector2i) -> bool:
	return _nevando.has(c)


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	_t += delta
	for c: Vector2i in _casillas:
		_casillas[c].visible = not vista.oculta(c)
	for c: Vector2i in _nevando.keys():
		_nevando[c] -= delta
		if _nevando[c] <= 0.0:
			_nevando.erase(c)
	var t: TableroEstado = vista.combate.tablero
	var anteriores: Dictionary[Pieza, Vector2i] = _piezas_heladas
	_piezas_heladas = {}
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for c: Vector2i in t.casillas_de(b):
			var p: Pieza = t.pieza_en(c)
			if p.congelada <= 0 or (nevando(c) and not anteriores.has(p)):
				continue
			_piezas_heladas[p] = c
			# solo se anima la que se hiela ahora; un sprite rehecho sale helado
			var animar: bool = not anteriores.has(p) and _t > 0.2
			_asegurar_casilla(c, animar)
			var s: Sprite2D = vista.sprite_en(c)
			if s != null and not _helada(s):
				_helar(s, p.bando, animar)
	for p: Pieza in anteriores:
		var anterior: Vector2i = anteriores[p]
		if _piezas_heladas.get(p, TableroVista.SIN_CASILLA) != anterior:
			_retirar_casilla(anterior)
		if _piezas_heladas.has(p):
			continue
		var c: Vector2i = t.casilla_de(p)
		var s: Sprite2D = vista.sprite_en(c)
		if s != null and _helada(s):
			_romper(s)


func _centro(c: Vector2i) -> Vector2:
	return vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0


# ------------------------------------------------------------ la casilla

# Gelu la mantiene hasta el cambio de turno. La onda del emperador tiene
# una duracion propia y puede cruzar una casilla que Gelu ya ha congelado.
func helar_casilla(c: Vector2i, retraso: float = 0.0, duracion: float = -1.0) -> void:
	if _efectos.has(c):
		var salida: Tween = _efectos[c]
		if duracion < 0.0 and salida != null:
			salida.kill()
			_efectos[c] = null
		return
	var hielo: ColorRect = _asegurar_casilla(c, true, retraso)
	_efectos[c] = null
	if duracion >= 0.0:
		var salir := hielo.create_tween()
		salir.tween_interval(retraso + duracion)
		salir.tween_callback(deshelar_casilla.bind(c))
		_efectos[c] = salir


func _asegurar_casilla(c: Vector2i, animar: bool, retraso: float = 0.0) -> ColorRect:
	if _casillas.has(c):
		return _casillas[c]
	var hielo := ColorRect.new()
	hielo.name = "HieloCasilla"
	hielo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hielo.position = vista.origen(c) + Vector2.ONE
	hielo.size = Vector2.ONE * (TableroVista.LADO - 2.0)
	hielo.visible = not vista.oculta(c)
	var clara: bool = (c.x + c.y) % 2 == 0
	var mat: ShaderMaterial = _material_hielo(clara, animar)
	if clara:
		mat.set_shader_parameter("color_hielo", COLOR_CASILLA_CLARA)
	mat.set_shader_parameter("borde", 0.0)
	mat.set_shader_parameter("opacidad_casilla", ALFA_CASILLA)
	hielo.material = mat
	add_child(hielo, true)
	_casillas[c] = hielo
	if animar:
		_animar_entrada(hielo, mat, retraso)
	return hielo


func deshelar_casilla(c: Vector2i) -> void:
	_efectos.erase(c)
	_retirar_casilla(c)


# Una casilla comparte el mismo hielo aunque coincidan una pieza helada
# y un efecto de zona. Se rompe cuando termina el ultimo de los dos.
func _retirar_casilla(c: Vector2i) -> void:
	if _efectos.has(c) or c in _piezas_heladas.values():
		return
	var hielo: ColorRect = _casillas.get(c)
	if hielo == null:
		return
	_casillas.erase(c)
	var mat := hielo.material as ShaderMaterial
	var tw := _animar_rotura(hielo, mat, _centro(c))
	tw.tween_callback(hielo.queue_free)


# ------------------------------------------------------------ la pieza

static func _helada(s: Sprite2D) -> bool:
	var m := s.material as ShaderMaterial
	return m != null and m.shader == HIELO_PIEZA


func _helar(s: Sprite2D, bando: String, animar: bool) -> void:
	var mat: ShaderMaterial = _material_hielo(bando == Bando.BLANCAS, animar)
	s.material = mat
	if animar:
		_animar_entrada(s, mat)


static func _material_hielo(claro: bool, animar: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HIELO_PIEZA
	mat.set_shader_parameter("color_hielo", COLOR_BLANCAS if claro else COLOR_NEGRAS)
	mat.set_shader_parameter("congelacion", 0.0 if animar else 1.0)
	return mat


static func _animar_entrada(nodo: CanvasItem, mat: ShaderMaterial, retraso: float = 0.0) -> void:
	nodo.create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("congelacion", v),
		0.0, 1.0, ENTRA).set_delay(retraso).set_ease(Tween.EASE_OUT)


# El hielo no se funde: se parte. Primero se agrieta y la pieza tirita;
# luego salta en esquirlas y se va.
func _romper(s: Sprite2D) -> void:
	var mat := s.material as ShaderMaterial
	var tw := _animar_rotura(s, mat, s.position + Vector2(0, -TableroVista.LADO * 0.3))
	tw.tween_callback(func() -> void:
		if s.material == mat:
			s.material = null)
	var giro := s.create_tween()
	for i: int in 5:
		giro.tween_property(s, "rotation", deg_to_rad(2.2) * (1.0 if i % 2 == 0 else -1.0), GRIETA / 5.0)
	giro.tween_property(s, "rotation", 0.0, 0.06)


func _animar_rotura(nodo: CanvasItem, mat: ShaderMaterial, centro: Vector2) -> Tween:
	var tw := nodo.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("rotura", v), 0.0, 1.0, GRIETA) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if nodo.visible:
			_esquirlas(centro, mat))
	tw.tween_property(mat, "shader_parameter/congelacion", 0.0, SALE) \
		.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	return tw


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
