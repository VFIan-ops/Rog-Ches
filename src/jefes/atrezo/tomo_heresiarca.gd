class_name TomoHeresiarca
extends AtrezoJefe

# =========================================================
#  EL TOMO DEL HERESIARCA: cuando un alfil suyo atraviesa una pieza, las
#  cadenas tintinean, se prenden las velas y del libro sale el espectro de un
#  alfil que sube y se deshace.
# =========================================================

const SHADER := preload("res://src/jefes/shaders/tomo_heresiarca.gdshader")
const SHADER_ESPECTRO := preload("res://src/jefes/shaders/alfil_espectral.gdshader")
const ALFIL := preload("res://assets/arte/piezas/alfil_negras.png")
const AMATISTA := Color("bd80f4")
const FUEGO := Color("f0c6ff")
const ESPECTRO := Color("dce8ff")
const CIERRE := Vector2(108, 146)
# Cada eco del alfil: lo que tarda, su opacidad y lo que se aparta.
const ECOS: Array = [[0.21, 0.15, Vector2(7, 9)], [0.13, 0.22, Vector2(-4, 4)], [0.07, 0.82, Vector2.ZERO]]

var _ecos: Array[Sprite2D] = []
var _silueta: Rect2


func _preparar() -> void:
	_con_shader(SHADER)
	_silueta = Rect2(ALFIL.get_image().get_used_rect())
	for i: int in ECOS.size():
		var m := ShaderMaterial.new()
		m.shader = SHADER_ESPECTRO
		var eco := Sprite2D.new()
		eco.name = "Espectro%d" % i
		eco.texture = ALFIL
		eco.centered = false
		eco.offset = -_silueta.position
		eco.material = m
		eco.hide()
		add_child(eco)
		_ecos.append(eco)


func _empezar(_casilla: Vector2i) -> void:
	Sonido.efecto("susurro", "", 0.58)


func _animar() -> void:
	_parametro("tintineo", sin(_edad * TAU * 7.0) * exp(-_edad * 8.0))
	_parametro("luz", _brillo())
	for i: int in _ecos.size():
		_mover_eco(_ecos[i], _edad - float(ECOS[i][0]), float(ECOS[i][1]), ECOS[i][2])


func _brillo() -> float:
	return _pulso(0.02, 0.19, 0.72, 1.55)


# Solo se ve la parte que ya ha salido de la cubierta del tomo.
func _mover_eco(eco: Sprite2D, edad: float, fuerza: float, aparte: Vector2) -> void:
	eco.visible = edad > 0.0 and edad < 1.27
	if not eco.visible:
		return
	var viaje: float = smoothstep(0.0, 0.95, edad)
	var alto: float = lerpf(83.0, 119.0, viaje)
	var ancho: float = alto * _silueta.size.x / _silueta.size.y
	var pie: Vector2 = CIERRE + Vector2(-30.0 * viaje, lerpf(52.0, -89.0, viaje)) + aparte
	eco.position = (pie - Vector2(ancho * 0.5, alto)).round()
	eco.scale = Vector2.ONE * (alto / _silueta.size.y)
	eco.modulate.a = fuerza * smoothstep(0.02, 0.21, edad) * (1.0 - smoothstep(0.68, 1.27, edad))
	var fuera: float = clampf((CIERRE.y - eco.position.y) / alto, 0.0, 1.0)
	(eco.material as ShaderMaterial).set_shader_parameter("corte", (_silueta.position.y + _silueta.size.y * fuera) / ALFIL.get_height())


func _draw() -> void:
	if not animando():
		return
	var brillo: float = _brillo()
	_luz(Rect2(CIERRE - Vector2(76, 63), Vector2(152, 126)), Color(AMATISTA, brillo * 0.44))
	_llama(Vector2(220, 136), brillo, 0.0)
	_llama(Vector2(191, 170), brillo * smoothstep(0.07, 0.32, _edad), 1.7)
	_ceniza(brillo)


func _llama(mecha: Vector2, fuerza: float, fase: float) -> void:
	if fuerza <= 0.0:
		return
	var vaiven: float = roundf(sin(_edad * 28.0 + fase) * 4.0)
	_luz(Rect2(mecha - Vector2(32, 38), Vector2(64, 59)), Color(AMATISTA, fuerza * 0.62))
	draw_set_transform(mecha, 0.0, Vector2(1, lerpf(0.52, 1.0, fuerza) + cos(_edad * 35.0 + fase) * 0.14))
	draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(-7, -5), Vector2(-4, -13),
		Vector2(vaiven, -24), Vector2(7, -9), Vector2(4, 0)]), Color(AMATISTA, fuerza))
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -2), Vector2(-3, -7),
		Vector2(vaiven * 0.5, -13), Vector2(3, -3)]), Color(FUEGO, fuerza))
	draw_set_transform(Vector2.ZERO)


func _ceniza(brillo: float) -> void:
	for i: int in 12:
		var semilla: int = i * 19
		var edad: float = _edad - 0.15 - float(i % 4) * 0.06
		if edad <= 0.0:
			continue
		var p: Vector2 = CIERRE + Vector2(semilla % 53 - 27, -7) + Vector2(semilla % 65 - 33, -72.0 - float(semilla % 64)) * edad
		var alfa: float = brillo * smoothstep(0.0, 0.12, edad) * (1.0 - smoothstep(0.3, 0.91, edad))
		draw_rect(Rect2(p.round(), Vector2.ONE * float(2 + i % 4)), Color(ESPECTRO, alfa))
