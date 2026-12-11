class_name TableroVista
extends Node2D

# =========================================================
#  Dibuja un TableroEstado y recoge los clics. No decide nada: pregunta a
#  Combate que jugadas valen y le pasa la elegida.
#
#  Las casillas, las marcas y la tormenta se pintan en _draw (una llamada,
#  sin un nodo por casilla). Las piezas son Sprite2D hijos, para poder
#  animarlas; van en un nodo con y_sort para que la de delante tape a la de
#  detras, que en estos sprites altos se nota.
# =========================================================

signal pieza_seleccionada(casilla: Vector2i)
signal despliegue_cancelado   # clic fuera de las casillas marcadas

const LADO := 64
const ESCALA_PIEZA := 0.55          # tamano del sprite dentro de la casilla
const BASE_PIEZA := 58.0            # altura, dentro de la casilla, donde apoya la pieza
const DURACION_JUGADA := 0.18
const SIN_CASILLA := Vector2i(-1, -1)

const TEX_CLARA := preload("res://assets/arte/tablero/casilla_clara.png")
const TEX_OSCURA := preload("res://assets/arte/tablero/casilla_oscura.png")
const TEX_MOVER := preload("res://assets/arte/tablero/marca_movimiento.png")
const TEX_COMER := preload("res://assets/arte/tablero/marca_captura.png")

const COLOR_BLOQUEADA := Color(0.16, 0.08, 0.22, 1.0)   # tormenta: morado oscuro
const COLOR_AVISO := Color(0.72, 0.45, 1.0)              # el morado de la tormenta
const COLOR_SELECCION := Color(1.0, 0.85, 0.3)
const COLOR_ULTIMA := Color(1.0, 0.95, 0.6, 0.18)
const COLOR_DESPLIEGUE := Color(0.45, 1.0, 0.55)

## Quien puede tocar piezas con el raton. Vacio = nadie (turno de la IA).
var bandos_humanos: Array[String] = [Bando.BLANCAS]

var combate: Combate
var seleccion: Vector2i = SIN_CASILLA
var _jugadas: Array[Vector2i] = []
var _ultima: Array[Vector2i] = []
## Hueco del inventario que se va a desplegar (-1 = ninguno).
var despliegue: int = -1
var _casillas_despliegue: Array[Vector2i] = []
var _sprites: Dictionary = {}       # Vector2i -> Sprite2D
var _capa_piezas: Node2D


func _ready() -> void:
	_capa_piezas = Node2D.new()
	_capa_piezas.name = "Piezas"
	_capa_piezas.y_sort_enabled = true
	add_child(_capa_piezas)


func montar(c: Combate) -> void:
	combate = c
	seleccion = SIN_CASILLA
	_jugadas.clear()
	_ultima.clear()
	despliegue = -1
	_casillas_despliegue.clear()
	for s: Node in _capa_piezas.get_children():
		_capa_piezas.remove_child(s)
		s.queue_free()
	_sprites.clear()
	var t: TableroEstado = c.tablero
	for bando: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for casilla: Vector2i in t.casillas_de(bando):
			_crear_sprite(casilla, t.pieza_en(casilla))
	t.pieza_capturada.connect(_al_capturar)
	t.pieza_movida.connect(_al_mover)
	t.pieza_retirada.connect(_al_retirar)
	t.pieza_puesta.connect(_al_poner)
	c.coronada.connect(_al_coronar)
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: _deseleccionar())
	c.tormenta.anillo_caido.connect(func(_a: int, _cs: Array[Vector2i]) -> void: queue_redraw())
	queue_redraw()


func tamano() -> Vector2:
	if combate == null:
		return Vector2(8, 8) * LADO
	return Vector2(combate.tablero.ancho, combate.tablero.alto) * LADO


func casilla_en(local: Vector2) -> Vector2i:
	return Vector2i(floori(local.x / LADO), floori(local.y / LADO))


func origen(c: Vector2i) -> Vector2:
	return Vector2(c) * LADO


func sprite_en(c: Vector2i) -> Sprite2D:
	return _sprites.get(c, null) as Sprite2D


# Modo despliegue: marca donde puede ir la pieza del hueco 'indice' del
# inventario. -1 lo apaga.
func preparar_despliegue(indice: int) -> void:
	despliegue = indice
	_casillas_despliegue = combate.casillas_despliegue(indice) if (indice >= 0 and combate != null) else ([] as Array[Vector2i])
	if indice >= 0:
		seleccion = SIN_CASILLA
		_jugadas.clear()
	queue_redraw()


func casillas_despliegue() -> Array[Vector2i]:
	return _casillas_despliegue


# Lo que hace un clic en esa casilla. Publico para las pruebas.
func pulsar(c: Vector2i) -> void:
	if combate == null or combate.acabado:
		return
	if not combate.turno.bando in bandos_humanos:
		return
	if despliegue >= 0:
		var indice: int = despliegue
		var validas: Array[Vector2i] = _casillas_despliegue
		preparar_despliegue(-1)
		if not (c in validas and combate.desplegar(indice, c)):
			despliegue_cancelado.emit()
		return
	if seleccion != SIN_CASILLA and c in _jugadas:
		var desde: Vector2i = seleccion
		_deseleccionar()
		combate.jugar(desde, c)
		return
	var p: Pieza = combate.tablero.pieza_en(c)
	if p != null and p.bando == combate.turno.bando and c != seleccion:
		_jugadas = combate.jugadas(c)
		seleccion = c
		pieza_seleccionada.emit(c)
		queue_redraw()
		return
	_deseleccionar()


func _unhandled_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b == null or not b.pressed:
		return
	if b.button_index == MOUSE_BUTTON_RIGHT:
		_deseleccionar()
		if despliegue >= 0:
			preparar_despliegue(-1)
			despliegue_cancelado.emit()
		return
	if b.button_index != MOUSE_BUTTON_LEFT or combate == null:
		return
	var c: Vector2i = casilla_en(to_local(get_global_mouse_position()))
	if combate.tablero.dentro(c):
		pulsar(c)
		get_viewport().set_input_as_handled()


func _deseleccionar() -> void:
	seleccion = SIN_CASILLA
	_jugadas.clear()
	queue_redraw()


func _process(_delta: float) -> void:
	# Solo hace falta repintar seguido mientras parpadea el aviso de tormenta.
	if combate != null and combate.tormenta.activa:
		queue_redraw()


func _draw() -> void:
	if combate == null:
		return
	var t: TableroEstado = combate.tablero
	var latido: float = 0.35 + 0.25 * sin(Time.get_ticks_msec() / 180.0)
	for y: int in t.alto:
		for x: int in t.ancho:
			var c := Vector2i(x, y)
			var r := Rect2(origen(c), Vector2(LADO, LADO))
			if t.esta_bloqueada(c):
				draw_rect(r, COLOR_BLOQUEADA)
				continue
			draw_texture_rect(TEX_CLARA if (x + y) % 2 == 0 else TEX_OSCURA, r, false)
			if combate.tormenta.activa and Tormenta.anillo_de(t, c) == combate.tormenta.siguiente_anillo:
				draw_rect(r, Color(COLOR_AVISO, latido))
	for c: Vector2i in _ultima:
		draw_rect(Rect2(origen(c), Vector2(LADO, LADO)), COLOR_ULTIMA)
	if seleccion != SIN_CASILLA:
		draw_rect(Rect2(origen(seleccion) + Vector2(2, 2), Vector2(LADO - 4, LADO - 4)), COLOR_SELECCION, false, 3.0)
	for c: Vector2i in _casillas_despliegue:
		var r := Rect2(origen(c), Vector2(LADO, LADO))
		draw_rect(r, Color(COLOR_DESPLIEGUE, 0.22 + latido * 0.3))
		draw_rect(r.grow(-3), COLOR_DESPLIEGUE, false, 2.0)
	for c: Vector2i in _jugadas:
		var tex: Texture2D = TEX_COMER if t.hay_pieza(c) else TEX_MOVER
		draw_texture_rect(tex, Rect2(origen(c) + Vector2(16, 16), Vector2(32, 32)), false, Color(1, 1, 1, 0.75))


# ------------------------------------------------------------ piezas

static func textura_de(p: Pieza) -> Texture2D:
	var ruta: String = "res://assets/arte/piezas/%s_%s.png" % [p.tipo, p.bando]
	if not ResourceLoader.exists(ruta):
		push_warning("Sin sprite para %s" % ruta)
		return null
	return load(ruta) as Texture2D


func _pos_pieza(c: Vector2i) -> Vector2:
	return origen(c) + Vector2(LADO / 2.0, BASE_PIEZA)


func _crear_sprite(c: Vector2i, p: Pieza) -> void:
	var s := Sprite2D.new()
	s.texture = textura_de(p)
	s.scale = Vector2(ESCALA_PIEZA, ESCALA_PIEZA)
	# El sprite apoya en su borde de abajo: asi la y_sort ordena por la base.
	if s.texture != null:
		s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	s.position = _pos_pieza(c)
	_capa_piezas.add_child(s)
	_sprites[c] = s


# Llega antes que _al_mover: el sprite de 'c' aun es el de la victima.
func _al_capturar(c: Vector2i, _p: Pieza) -> void:
	var comida: Sprite2D = _sprites.get(c, null) as Sprite2D
	if comida == null:
		return
	_sprites.erase(c)
	var tw_c := comida.create_tween()
	tw_c.tween_property(comida, "modulate:a", 0.0, DURACION_JUGADA)
	tw_c.tween_callback(comida.queue_free)


func _al_mover(desde: Vector2i, hasta: Vector2i) -> void:
	var s: Sprite2D = _sprites.get(desde, null) as Sprite2D
	_sprites.erase(desde)
	if s != null:
		_sprites[hasta] = s
		var tw := s.create_tween()
		tw.tween_property(s, "position", _pos_pieza(hasta), DURACION_JUGADA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ultima = [desde, hasta]
	queue_redraw()


func _al_retirar(c: Vector2i, _p: Pieza) -> void:
	var s: Sprite2D = _sprites.get(c, null) as Sprite2D
	if s == null:
		return
	_sprites.erase(c)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate", Color(COLOR_AVISO, 0.0), 0.4)
	tw.tween_callback(s.queue_free)


func _al_poner(c: Vector2i, p: Pieza) -> void:
	if _sprites.has(c):
		(_sprites[c] as Sprite2D).queue_free()
	_crear_sprite(c, p)
	var s: Sprite2D = _sprites[c]
	s.modulate.a = 0.0
	s.position.y -= 12
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "modulate:a", 1.0, DURACION_JUGADA)
	tw.tween_property(s, "position", _pos_pieza(c), DURACION_JUGADA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _al_coronar(c: Vector2i, p: Pieza) -> void:
	var s: Sprite2D = sprite_en(c)
	if s != null:
		s.texture = textura_de(p)
