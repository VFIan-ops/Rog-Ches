class_name FxExplosion
extends Node2D

# =========================================================
#  UNA EXPLOSION en una casilla (assets/arte/tablero/explosion, 10
#  fotogramas). Las grietas reparten la silueta de la pieza en fragmentos
#  angulosos. Salen despedidos, giran y rebotan antes de apagarse.
# =========================================================

const TIRA := preload("res://assets/arte/tablero/explosion.png")
const FOTOGRAMAS := 10
const COLUMNAS := 5
const POR_SEGUNDO := 18.0
const TAMANO := 1.5        # en casillas
const GRANDE := 2.6        # la de un meteorito
const FOGONAZO := 0.075
const VIDA := 0.92
const DERRAPE := 0.21
const SEMILLAS := [
	Vector2(0.19, 0.13), Vector2(0.65, 0.16), Vector2(0.33, 0.34), Vector2(0.85, 0.40),
	Vector2(0.13, 0.61), Vector2(0.55, 0.54), Vector2(0.46, 0.77), Vector2(0.80, 0.88),
	Vector2(0.20, 0.90),
]

class Pedazo extends Polygon2D:
	var origen: Vector2
	var suelo: Vector2
	var deriva: Vector2
	var vuelo: float
	var altura: float
	var giro: float

var _tamano: float = TAMANO
var _pieza: Sprite2D
var _pose: Transform2D
var _pedazos: Array[Pedazo] = []
var _t: float = 0.0


# 'pieza' es el sprite que vuela en pedazos (pasa a ser suyo).
static func crear(capa: Node2D, centro: Vector2, pieza: Sprite2D = null, tamano: float = TAMANO) -> FxExplosion:
	var fx := FxExplosion.new()
	fx.name = "Explosion"
	fx.position = centro
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fx._tamano = tamano
	capa.add_child(fx)
	if pieza != null:
		pieza.reparent(fx)
		pieza.show_behind_parent = true
		fx._pieza = pieza
		fx._pose = pieza.transform
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _pieza != null and _t >= FOGONAZO:
		_partir()
	_mover()
	if _t >= FOGONAZO + VIDA:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var i: int = int(_t * POR_SEGUNDO)
	if i < FOTOGRAMAS:
		var lado: float = TableroVista.LADO * _tamano
		var alfa: float = 1.0 - 0.45 * smoothstep(FOGONAZO, 0.35, _t)
		Pixeles.fotograma(self, TIRA, i, COLUMNAS, Rect2(-Vector2.ONE * lado * 0.5, Vector2.ONE * lado), Color(1, 1, 1, alfa))


# Cada punto atrae su porcion de la silueta. Las mediatrices entre puntos
# forman el corte, de modo que las piezas encajan antes de separarse.
func _partir() -> void:
	var region := Rect2(Vector2.ZERO, _pieza.texture.get_size()) if not _pieza.region_enabled else _pieza.region_rect
	var silueta: Rect2 = region.intersection(TableroVista.parte_visible(_pieza.texture))
	if silueta.has_area():
		var centro: Vector2 = _en_el_sprite(silueta.get_center(), region)
		var marco := PackedVector2Array([silueta.position, Vector2(silueta.end.x, silueta.position.y),
			silueta.end, Vector2(silueta.position.x, silueta.end.y)])
		var puntos := PackedVector2Array()
		for semilla: Vector2 in SEMILLAS:
			puntos.append(silueta.position + silueta.size * (semilla + Vector2(randf_range(-0.06, 0.06), randf_range(-0.06, 0.06))))
		for punto: Vector2 in puntos:
			var pieza: PackedVector2Array = marco
			for vecino: Vector2 in puntos:
				if vecino != punto:
					pieza = _recortar(pieza, (punto + vecino) * 0.5, vecino - punto)
			if pieza.size() >= 3:
				_crear_pedazo(pieza, region, centro)
	_pieza.queue_free()
	_pieza = null


static func _recortar(poligono: PackedVector2Array, borde: Vector2, normal: Vector2) -> PackedVector2Array:
	var salida := PackedVector2Array()
	for i: int in poligono.size():
		var anterior: Vector2 = poligono[i - 1]
		var actual: Vector2 = poligono[i]
		var a: float = (anterior - borde).dot(normal)
		var b: float = (actual - borde).dot(normal)
		if (a > 0.0) != (b > 0.0):
			salida.append(anterior.lerp(actual, a / (a - b)))
		if b <= 0.0:
			salida.append(actual)
	return salida


func _en_el_sprite(pixel: Vector2, region: Rect2) -> Vector2:
	var uv: Vector2 = (pixel - region.position) / region.size
	if _pieza.flip_h:
		uv.x = 1.0 - uv.x
	if _pieza.flip_v:
		uv.y = 1.0 - uv.y
	var rect: Rect2 = _pieza.get_rect()
	return _pose * (rect.position + uv * rect.size)


func _crear_pedazo(pixeles: PackedVector2Array, region: Rect2, centro: Vector2) -> void:
	var cuerpo := PackedVector2Array()
	var origen := Vector2.ZERO
	for pixel: Vector2 in pixeles:
		var punto: Vector2 = _en_el_sprite(pixel, region)
		cuerpo.append(punto)
		origen += punto
	origen /= cuerpo.size()
	for i: int in cuerpo.size():
		cuerpo[i] -= origen
	var p := Pedazo.new()
	p.name = "Fragmento"
	p.polygon = cuerpo
	p.uv = pixeles
	p.texture = _pieza.texture
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.color = _pieza.modulate * _pieza.self_modulate
	p.position = origen
	p.origen = origen
	var direccion: Vector2 = (origen - centro).normalized().rotated(randf_range(-0.27, 0.27))
	var alcance: float = TableroVista.LADO * lerpf(1.0, 1.35, inverse_lerp(TAMANO, GRANDE, _tamano))
	p.suelo = origen + direccion * alcance * randf_range(0.37, 0.75) + Vector2.DOWN * alcance * 0.17
	p.deriva = direccion * alcance * randf_range(0.07, 0.16)
	p.vuelo = randf_range(0.28, 0.43)
	p.altura = alcance * randf_range(0.16, 0.42)
	p.giro = randf_range(-3.2, 3.2)
	add_child(p, true)
	_pedazos.append(p)


func _mover() -> void:
	var edad: float = _t - FOGONAZO
	var visibilidad: float = 1.0 - smoothstep(0.50, VIDA, edad)
	for p: Pedazo in _pedazos:
		var aire: float = clampf(edad / p.vuelo, 0.0, 1.0)
		var contacto: float = clampf((edad - p.vuelo) / DERRAPE, 0.0, 1.0)
		var desliza: float = 1.0 - pow(1.0 - contacto, 3.0)
		var elevacion: float = 4.0 * aire * (1.0 - aire) * p.altura + sin(contacto * PI) * (1.0 - contacto) * 7.0
		p.position = p.origen.lerp(p.suelo, aire) + p.deriva * desliza + Vector2.UP * elevacion
		p.rotation = p.giro * (aire + desliza * 0.16)
		p.modulate.a = visibilidad
