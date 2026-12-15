class_name FxBoca
extends Node2D

# =========================================================
#  LA BOCA DE TABULA POSSESUM: la casilla se abre en una boca de madera con
#  colmillos (assets/arte/tablero/gambit_boca, 8 fotogramas). O se traga la
#  pieza que tiene encima, que se hunde y se pierde tras la ranura, o te
#  devuelve una caida: la misma boca con la magia en oro. Va debajo de las
#  piezas. La que cierra casillas no se va: la dibuja GambitsVista.
# =========================================================

const BOCA := preload("res://assets/arte/tablero/gambit_boca.png")
const MAGIA_ORO := preload("res://src/combate/shaders/magia_oro.gdshader")
const DURACION := 1.0
const VIOLETA := Color("d84bda")
const ORO := Color("ffd878")

var _devuelve: bool = false
var _t: float = 0.0
var _presa: Sprite2D
var _corte: Control        # recorta la presa por abajo, por donde se hunde
var _escala := Vector2.ONE
var _asiento := Vector2.ZERO


# 'presa' es el sprite que se come (pasa a ser suyo); sin ella, devuelve.
static func crear(capa: Node2D, centro: Vector2, presa: Sprite2D = null) -> FxBoca:
	var fx := FxBoca.new()
	fx.name = "Boca"
	fx.position = centro
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fx._devuelve = presa == null
	if fx._devuelve:
		var mat := ShaderMaterial.new()
		mat.shader = MAGIA_ORO
		fx.material = mat
	capa.add_child(fx)
	if presa != null:
		fx._tragar(presa)
	return fx


func _tragar(presa: Sprite2D) -> void:
	var lado: float = TableroVista.LADO
	_corte = Control.new()
	_corte.position = -Vector2.ONE * lado * 0.5
	_corte.size = Vector2.ONE * lado
	_corte.clip_contents = true
	_corte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corte)
	_presa = presa
	_presa.reparent(_corte)
	_escala = _presa.scale
	_asiento = _presa.position


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURACION:
		queue_free()
		return
	if _presa != null:
		var lado: float = TableroVista.LADO
		var caida: float = clampf((_t / DURACION - 0.18) / 0.44, 0.0, 1.0)
		var hundir: float = caida * caida
		_presa.scale = _escala * Vector2(lerpf(1.0, 0.18, hundir), lerpf(1.0, 0.10, hundir))
		_presa.position = _asiento.lerp(Vector2(lado * 0.5, lado * 0.58), hundir)
		_presa.rotation = sin(caida * PI) * 0.10
		_presa.visible = caida < 1.0
		_corte.size.y = lerpf(lado, lado * 0.54, hundir)
	queue_redraw()


func _draw() -> void:
	var lado: float = TableroVista.LADO
	var f: float = _t / DURACION
	var alfa: float = minf(_t / 0.04, 1.0) * minf((1.0 - f) / 0.12, 1.0)
	Pixeles.fotograma(self, BOCA, mini(7, int(f * 8.0)), 4, Rect2(-Vector2.ONE * lado * 0.5, Vector2.ONE * lado), Color(1, 1, 1, alfa))
	for i: int in 10:
		var radio: float = lado * (lerpf(0.14, 0.42, f) if _devuelve else lerpf(0.44, 0.16, f))
		Pixeles.pixel(self, Vector2.from_angle(i * TAU / 10.0) * radio, 2.0 if i % 3 == 0 else 1.0,
			Color(ORO if _devuelve else VIOLETA, sin(f * PI)))
