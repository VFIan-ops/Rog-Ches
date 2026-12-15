class_name FxNevada
extends Control

# =========================================================
#  LA NEVADA DE GELU: antes de helarse, sobre cada casilla elegida cae
#  nieve, cada vez mas, llevada por tres hilos de viento; acaba en un
#  destello y entonces entra el hielo (HieloVista). Nada se sale de su
#  casilla, para que no parezca que se hiela la de al lado.
# =========================================================

const COPOS := preload("res://assets/arte/tablero/gambit_copos.png")   # 4x4 a 3x; los 8 ultimos, los pequenos
const NIEVA := 1.1           # lo que tarda en helar
const SE_VA := 0.65

var _t: float = 0.0
var _por_caer: float = 0.0
var _copos: Array = []       # [pos, vel, fase, edad, vida, alfa, tam, fotograma]
var _lienzo: Node2D          # el recorte de un Control solo vale para sus hijos


static func crear(capa: Node2D, casilla: Rect2) -> FxNevada:
	var fx := FxNevada.new()
	fx.name = "Nevada"
	fx.position = casilla.position
	fx.size = casilla.size
	fx.clip_contents = true
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(fx)
	return fx


func _ready() -> void:
	_lienzo = Node2D.new()
	_lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_lienzo.draw.connect(_pintar)
	add_child(_lienzo)
	for i: int in 5:
		_copo(true)


func _copo(fondo: bool) -> void:
	var vel := Vector2(randf_range(-24.0, -10.0), randf_range(80.0, 140.0))
	_copos.append([Vector2(randf_range(0.0, size.x), randf_range(0.0, size.y) if fondo else -10.0), vel,
		randf_range(0.0, TAU), 0.0, (size.y + 22.0) / vel.y,
		randf_range(0.40, 0.65) if fondo else randf_range(0.70, 0.95),
		randf_range(5.0, 7.0) if fondo else randf_range(8.0, 14.0),
		randi_range(8, 15) if fondo else randi_range(0, 15)])


func _process(delta: float) -> void:
	_t += delta
	if _t < NIEVA:
		_por_caer += (7.0 + 12.0 * _t / NIEVA) * delta
		while _por_caer >= 1.0:
			_por_caer -= 1.0
			_copo(false)
	else:
		modulate.a = clampf(1.0 - (_t - NIEVA) / SE_VA, 0.0, 1.0)
		if _t >= NIEVA + SE_VA:
			queue_free()
			return
	for c: Array in _copos:
		c[3] += delta
		c[0] += (c[1] + Vector2(sin(_t * 5.0 + float(c[2])) * 18.0, 0.0)) * delta
		if c[0].x < -12.0:
			c[0].x = size.x + 10.0
	_copos = _copos.filter(func(c: Array) -> bool: return float(c[3]) < float(c[4]))
	_lienzo.queue_redraw()


func _pintar() -> void:
	var fuerza: float = clampf(_t / NIEVA, 0.0, 1.0)
	for fila: int in 3:
		var viento := PackedVector2Array()
		for i: int in 20:
			var f: float = i / 19.0
			viento.append(Vector2((0.08 + 0.84 * f) * size.x,
				(0.20 + 0.28 * fila) * size.y + sin(f * PI * 1.5 + _t * 4.5 + fila) * 6.0).round())
		_lienzo.draw_polyline(viento, Color(0.61, 0.83, 0.96, 0.06 + fuerza * 0.12), 1.0)
	for c: Array in _copos:
		var alfa: float = float(c[5]) * minf(float(c[3]) / 0.12, 1.0) * minf((float(c[4]) - float(c[3])) / 0.2, 1.0)
		var tam: float = c[6]
		Pixeles.fotograma(_lienzo, COPOS, int(c[7]), 4, Rect2((c[0] as Vector2) - Vector2.ONE * tam * 0.5, Vector2.ONE * tam), Color(1, 1, 1, alfa))
	if _t >= NIEVA:
		_lienzo.draw_rect(Rect2(Vector2.ZERO, size), Color(0.81, 0.94, 1.0, exp(-(_t - NIEVA) * 18.0) * 0.18))
