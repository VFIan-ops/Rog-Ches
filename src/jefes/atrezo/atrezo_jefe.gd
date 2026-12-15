class_name AtrezoJefe
extends Node2D

# =========================================================
#  LO QUE TIENE EL JEFE EN LA MESA: un objeto junto a sus gambits que se
#  mueve cuando su rey hace lo suyo (Combate.rey_actua). Cada rey tiene el
#  suyo, en una clase aparte (src/jefes/atrezo/) que solo dice como se anima;
#  aqui esta lo comun: el dibujo, su material mientras dura y el reloj.
#
#  Se dibuja en las medidas del objeto (LADO x LADO) y se reduce a CAJA.
# =========================================================

const LADO := 256.0
const CAJA := Rect2(686, 94, 105, 105)
const SIN_CASILLA := Vector2i(-1, -1)

static var _halo: GradientTexture2D

var dura: float = 1.65
var ambiente: AmbienteJefe
var dibujo: Sprite2D
var _acabado: ShaderMaterial      # solo mientras se anima
var _edad: float = INF


func montar(p_ambiente: AmbienteJefe, objeto: Texture2D) -> void:
	ambiente = p_ambiente
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	position = CAJA.position
	scale = CAJA.size / LADO
	dibujo = Sprite2D.new()
	dibujo.name = "Objeto"
	dibujo.centered = false
	dibujo.texture = objeto
	dibujo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	dibujo.show_behind_parent = true
	add_child(dibujo)
	set_process(false)
	_preparar()


# El rey ha hecho lo suyo en esa casilla (SIN_CASILLA si no es en ninguna).
func saltar(casilla: Vector2i = SIN_CASILLA) -> void:
	_edad = 0.0
	dibujo.material = _acabado
	_empezar(casilla)
	_animar()
	queue_redraw()
	set_process(true)


func animando() -> bool:
	return _edad < dura


func _process(delta: float) -> void:
	_edad += delta
	_animar()
	queue_redraw()
	if not animando():
		dibujo.material = null
		set_process(false)


# ------------------------------------------------------------ lo de cada uno

func _preparar() -> void:
	pass


func _empezar(_casilla: Vector2i) -> void:
	pass


func _animar() -> void:
	pass


# ------------------------------------------------------------ comun

func _con_shader(shader: Shader) -> void:
	_acabado = ShaderMaterial.new()
	_acabado.shader = shader


func _parametro(nombre: String, valor: Variant) -> void:
	_acabado.set_shader_parameter(nombre, valor)


# Sube entre a y b y baja entre c y d.
func _pulso(a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, _edad) * (1.0 - smoothstep(c, d, _edad))


# Una luz redonda que se apaga hacia fuera.
func _luz(caja: Rect2, color: Color) -> void:
	if color.a > 0.0:
		draw_texture_rect(AtrezoJefe.halo(), caja, false, color)


static func halo() -> GradientTexture2D:
	if _halo == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
		_halo = GradientTexture2D.new()
		_halo.gradient = g
		_halo.width = 96
		_halo.height = 96
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
	return _halo


# Una curva suave que pasa por esos puntos.
static func senda(puntos: Array) -> Curve2D:
	var c := Curve2D.new()
	c.bake_interval = 2.0
	for i: int in puntos.size():
		var antes: Vector2 = puntos[maxi(i - 1, 0)]
		var despues: Vector2 = puntos[mini(i + 1, puntos.size() - 1)]
		var tangente: Vector2 = (despues - antes) * 0.19
		c.add_point(puntos[i], -tangente, tangente)
	return c
