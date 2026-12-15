class_name LapidaNigromante
extends AtrezoJefe

# =========================================================
#  EL FAROL Y LA LAPIDA DEL NIGROMANTE: cuando vuelve un peon, un alma sale
#  del farol, rodea la piedra y entra en ella, y el rey tallado se enciende.
# =========================================================

const SHADER := preload("res://src/jefes/shaders/lapida_nigromante.gdshader")
const TALLA := Rect2(105, 78, 111, 118)     # el grabado, en el dibujo
const FAROL := Vector2(63, 128)
const POLVO := Color("71e4d3")
const ALMA := Color("b9fff0")
const SALE := 0.19
const ENTRA := 1.53
const CAMINO: Array = [
	FAROL, Vector2(58, 161), Vector2(38, 182), Vector2(18, 211), Vector2(31, 241),
	Vector2(74, 255), Vector2(123, 250), Vector2(168, 237), Vector2(165, 211),
]

var _senda: Curve2D
var _grabado: Sprite2D


func _preparar() -> void:
	dura = 2.95
	_senda = AtrezoJefe.senda(CAMINO)
	var parte := AtlasTexture.new()
	parte.atlas = dibujo.texture
	parte.region = TALLA
	parte.filter_clip = true
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("talla", Vector4(TALLA.position.x, TALLA.position.y, TALLA.size.x, TALLA.size.y))
	_grabado = Sprite2D.new()
	_grabado.name = "Grabado"
	_grabado.centered = false
	_grabado.texture = parte
	_grabado.position = TALLA.position
	_grabado.material = m
	_grabado.hide()
	add_child(_grabado)


func _animar() -> void:
	var pulso: float = _pulso(ENTRA - 0.05, ENTRA + 0.26, ENTRA + 0.41, dura - 0.08)
	_grabado.visible = pulso > 0.0
	(_grabado.material as ShaderMaterial).set_shader_parameter("pulso", pulso)


func _draw() -> void:
	if not animando():
		return
	_bruma(FAROL, Vector2(86, 90), 0.51 * _pulso(0.0, 0.13, 0.27, 0.75))
	var latido: float = _pulso(ENTRA - 0.15, ENTRA + 0.23, ENTRA + 0.26, dura - 0.11)
	_bruma(Vector2(162, 190), Vector2(90, 104), 0.30 * latido)
	_bruma(Vector2(166, 218), Vector2(73, 33), 0.50 * latido)
	for i: int in 12:
		var avance: float = (_edad - SALE - i * 0.041) / (ENTRA - SALE)
		if avance <= 0.0 or avance >= 1.0:
			continue
		var p: Vector2 = _senda.sample_baked(ease(avance, -1.6) * _senda.get_baked_length(), true)
		p += Vector2(sin(i * 2.4 + avance * 7.0) * i * 0.53, cos(i * 0.84) * i * 0.62)
		var alfa: float = (1.0 - float(i) / 13.0) * (1.0 - smoothstep(0.84, 1.0, avance))
		var radio: float = lerpf(8.5, 1.3, float(i) / 11.0)
		_bruma(p, Vector2.ONE * (radio * 4.0), alfa * 0.64)
		draw_colored_polygon(PackedVector2Array([
			p - Vector2(radio, 0), p - Vector2(0, radio * 0.85), p + Vector2(radio, 0), p + Vector2(0, radio * 0.85)]),
			Color(POLVO.lerp(ALMA, 1.0 - i / 12.0), alfa * 0.85))


func _bruma(centro: Vector2, tam: Vector2, alfa: float) -> void:
	_luz(Rect2(centro - tam * 0.5, tam), Color(POLVO, alfa))
