class_name FxExplosion
extends Node2D

# =========================================================
#  UNA EXPLOSION en una casilla (assets/arte/tablero/explosion, 10
#  fotogramas). Si hay una pieza, tapada por el fogonazo se parte en una
#  rejilla de pedazos que salen despedidos, rozan contra el tablero, se
#  paran y se apagan. Se borra sola.
# =========================================================

const TIRA := preload("res://assets/arte/tablero/explosion.png")
const FOTOGRAMAS := 10
const COLUMNAS := 5
const POR_SEGUNDO := 18.0
const TAMANO := 1.5        # en casillas
const GRANDE := 2.6        # la de un meteorito
const FOGONAZO := 0.09     # cuando se parte la pieza
const REJILLA := 4
const ALCANCE := 0.62      # en casillas, lo que se esparcen los pedazos
const ROCE := 9.0
const VIDA := 1.1
const POSADO := 0.55       # desde aqui (0-1 de su vida) se apagan

var _tamano: float = TAMANO
var _pieza: Sprite2D
var _pedazos: Array[Dictionary] = []   # {nodo, vel, giro}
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
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _pieza != null and _t >= FOGONAZO:
		_partir()
	_mover(delta)
	if _t >= FOGONAZO + VIDA:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var i: int = int(_t * POR_SEGUNDO)
	if i < FOTOGRAMAS:
		var lado: float = TableroVista.LADO * _tamano
		Pixeles.fotograma(self, TIRA, i, COLUMNAS, Rect2(-Vector2.ONE * lado * 0.5, Vector2.ONE * lado))


# Cada pedazo es una ventana sobre la misma textura, en el sitio que ocupaba.
func _partir() -> void:
	var trozo: Vector2 = _pieza.get_rect().size / REJILLA
	var origen: Vector2 = _pieza.region_rect.position if _pieza.region_enabled else Vector2.ZERO
	var tamano_tex: Vector2 = (_pieza.region_rect.size if _pieza.region_enabled else _pieza.texture.get_size()) / REJILLA
	for i: int in REJILLA * REJILLA:
		var celda := Vector2(i % REJILLA, floori(float(i) / REJILLA))
		var s := Sprite2D.new()
		s.texture = _pieza.texture
		s.region_enabled = true
		s.region_rect = Rect2(origen + celda * tamano_tex, tamano_tex)
		s.scale = _pieza.scale
		s.show_behind_parent = true
		s.position = _pieza.transform * (_pieza.get_rect().position + (celda + Vector2.ONE * 0.5) * trozo)
		add_child(s)
		var fuera: Vector2 = Vector2.from_angle(randf() * TAU) if s.position.length() < 0.01 else s.position.normalized()
		_pedazos.append({
			"nodo": s,
			"vel": fuera.rotated(randf_range(-0.45, 0.45)) * TableroVista.LADO * ALCANCE * ROCE * randf_range(0.45, 1.3),
			"giro": randf_range(-9.0, 9.0),
		})
	_pieza.queue_free()
	_pieza = null


func _mover(delta: float) -> void:
	var freno: float = exp(-ROCE * delta)
	var vida: float = (_t - FOGONAZO) / VIDA
	for p: Dictionary in _pedazos:
		var s: Sprite2D = p["nodo"]
		s.position += (p["vel"] as Vector2) * delta
		s.rotation += float(p["giro"]) * delta
		p["vel"] = (p["vel"] as Vector2) * freno
		p["giro"] = float(p["giro"]) * freno
		s.modulate.a = clampf((1.0 - vida) / (1.0 - POSADO), 0.0, 1.0)
