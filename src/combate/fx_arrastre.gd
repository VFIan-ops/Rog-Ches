class_name FxArrastre
extends Node2D

# =========================================================
#  LA PIEZA EN LA MANO: al cogerla se levanta con un tiron y cuelga de los
#  dedos, asi que se balancea al llevarla y se asienta al parar; suelta
#  chispas de oro y del color de su rareza. Al soltarla cae en su casilla
#  (la jugada la anima el tablero), vuelve por el aire a su sitio o se
#  encoge en VENDER.
#
#  Vale para las dos: la del tablero es su propio sprite; la del inventario
#  se dibuja aqui. Va en coordenadas de la pantalla. Lo del suelo (silueta,
#  sombra, marco, polvo) es FxArrastreSuelo. Cuando y donde se suelta lo
#  decide ArrastrePieza.
# =========================================================

const COGIDA := Vector2(0, TableroVista.LADO * 0.32)   # de la mano a la base de la pieza
const ALZADA := 1.12             # lo que crece en la mano
const SUBE := 0.14
const ALTURA := 9.0              # de su base a la sombra
const SIGUE := 32.0              # lo pegada que va al raton
const MUELLE := 210.0
const ROCE := 12.0
const ARRASTRE := 0.00042        # radianes por pixel por segundo
const GIRO_MAX := 0.32
const ENTRE_CHISPAS := 11.0      # pixeles de camino
const VUELVE := 0.24
const SALTO := 26.0              # el arco de la vuelta
const NADA := Vector2i(-1, -1)

var tablero: TableroVista
var suelo: FxArrastreSuelo
var en_mano: bool = false
var _sprite: Sprite2D            # la del tablero...
var _textura: Texture2D          # ...o el dibujo de la del inventario
var _escala := Vector2.ONE       # la suya, sin levantar
var _raton := Vector2.ZERO
var _mano := Vector2.ZERO        # va detras del raton
var _base := Vector2.ZERO        # donde apoya la pieza
var _giro: float = 0.0
var _impulso: float = 0.0
var _tam: float = 1.0
var _alza: float = 0.0
var _camino: float = 0.0
var _colores: Array[Color] = []
var _vuelo: Tween
var _al_llegar: Callable
var _polvo: PolvoPixel


func _init(p_tablero: TableroVista) -> void:
	name = "Mano"
	tablero = p_tablero
	suelo = FxArrastreSuelo.new(p_tablero)
	p_tablero.suelo.add_child(suelo)
	_polvo = PolvoPixel.new()
	_polvo.name = "Estela"
	add_child(_polvo)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func coger_del_tablero(sprite: Sprite2D, casilla: Vector2i, rareza: String, punto: Vector2) -> void:
	_acabar_vuelo()
	Fx.parar_rebote(sprite)
	_sprite = sprite
	_sprite.z_index = 1
	_escala = sprite.scale
	suelo.empezar(casilla, sprite.texture)
	_coger(rareza, punto)


func coger_del_inventario(textura: Texture2D, rareza: String, punto: Vector2) -> void:
	_acabar_vuelo()
	_textura = textura
	var parte: Rect2 = TableroVista.parte_visible(textura)
	_escala = Vector2.ONE * TableroVista.escala_para(parte.size) * tablero.scale
	suelo.empezar(NADA, null)
	_coger(rareza, punto)


func _coger(rareza: String, punto: Vector2) -> void:
	_colores = [MarcasCasilla.ORO, MarcasCasilla.LUZ, Rareza.COLOR.get(rareza, MarcasCasilla.ORO)]
	en_mano = true
	_raton = punto
	_mano = punto
	_giro = 0.0
	_impulso = 0.0
	_alza = 0.0
	_camino = 0.0
	_colocar_en_mano()
	_polvo.golpe(_base, _colores, 8, 70.0)
	var tw := create_tween()
	tw.tween_property(self, "_alza", 1.0, SUBE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func llevar(punto: Vector2) -> void:
	_raton = punto


func _process(delta: float) -> void:
	if not en_mano:
		return
	var paso: float = minf(delta, 1.0 / 30.0)
	var antes: Vector2 = _mano
	_mano = _mano.lerp(_raton, 1.0 - exp(-SIGUE * paso))
	var velocidad: Vector2 = (_mano - antes) / maxf(paso, 0.001)
	# un pendulo: la base se queda atras y vuelve sola
	var quiere: float = clampf(velocidad.x * ARRASTRE, -GIRO_MAX, GIRO_MAX)
	_impulso += ((quiere - _giro) * MUELLE - _impulso * ROCE) * paso
	_giro = clampf(_giro + _impulso * paso, -GIRO_MAX, GIRO_MAX)
	_colocar_en_mano()
	_camino += antes.distance_to(_mano)
	while _camino > ENTRE_CHISPAS:
		_camino -= ENTRE_CHISPAS
		_polvo.mota(_base + Vector2(randf_range(-9, 9), randf_range(-8, 2)), velocidad * 0.06 + Vector2(randf_range(-14, 14), -randf_range(8, 34)),
			_colores.pick_random(), randf_range(0.3, 0.55), randi_range(1, 2), 110.0)


func _colocar_en_mano() -> void:
	_tam = lerpf(1.0, ALZADA, _alza)
	_base = _mano + (COGIDA * tablero.scale).rotated(_giro)
	_pintar()
	suelo.seguir(tablero.a_local(_base) + Vector2(0, ALTURA * _alza), _alza)


# Pone la pieza como dicen _base, _giro y _tam.
func _pintar() -> void:
	if is_instance_valid(_sprite):
		_sprite.position = tablero.a_local(_base)
		_sprite.rotation = _giro
		_sprite.scale = _escala * _tam
	queue_redraw()


func _draw() -> void:
	if _textura == null:
		return
	var parte: Rect2 = TableroVista.parte_visible(_textura)
	var tam: Vector2 = parte.size
	draw_set_transform(_base, _giro, _escala * _tam)
	draw_texture_rect_region(_textura, Rect2(-Vector2(tam.x / 2.0, tam.y), tam), parte)


# ------------------------------------------------------------ al soltarla

# La base de la pieza, en el tablero: desde ahi cae la que se despliega.
func desde_donde_cae() -> Vector2:
	return tablero.a_local(_base)


# La del tablero, justo antes de su jugada: a su tamano, y el tablero la
# lleva. 'caer' o 'volver' despues, segun si se ha movido.
func soltar_del_todo() -> void:
	en_mano = false
	suelo.terminar()
	if is_instance_valid(_sprite):
		_sprite.scale = _escala


# Ha ido a parar a 'c': se endereza al caer y levanta polvo.
func caer(c: Vector2i) -> void:
	en_mano = false
	suelo.terminar()
	suelo.borrar_silueta()
	suelo.posarse(c, TableroVista.DURACION_JUGADA)
	if is_instance_valid(_sprite):
		var s: Sprite2D = _sprite
		var tw := s.create_tween()
		tw.tween_property(s, "rotation", 0.0, TableroVista.DURACION_JUGADA)
		tw.tween_callback(func() -> void: s.z_index = 0)
	_soltar_pieza()


# Por el aire hasta su casilla.
func volver_a_casilla(c: Vector2i) -> void:
	en_mano = false
	suelo.terminar()
	if not is_instance_valid(_sprite):
		suelo.borrar_silueta()
		_soltar_pieza()
		return
	_volar(tablero.get_global_transform_with_canvas() * tablero.pos_pieza(c), 1.0, VUELVE, SALTO, func() -> void:
		suelo.borrar_silueta()
		if not is_instance_valid(_sprite):
			return
		_sprite.z_index = 0
		_sprite.rotation = 0.0
		_sprite.scale = _escala
		if tablero.sprite_en(c) == _sprite:
			_sprite.position = tablero.pos_pieza(c)
			Fx.rebote(_sprite)
			suelo.posarse(c, 0.0, 8))


# Por el aire hasta su hueco, a la escala de la ranura.
func volver_al_hueco(centro: Vector2, al_llegar: Callable) -> void:
	en_mano = false
	suelo.terminar()
	var alto: float = TableroVista.parte_visible(_textura).size.y
	var escala: float = minf(RanuraInventario.ESCALA_PIEZA, (RanuraInventario.FONDO.size.y - 2.0) / alto)
	_volar(centro + Vector2(0, alto * escala / 2.0), escala / _escala.y, VUELVE, SALTO, al_llegar)


# Se encoge dentro del boton de vender y salta en oro.
func vender(centro: Vector2) -> void:
	en_mano = false
	suelo.terminar()
	_volar(centro, 0.12, 0.15, 0.0, func() -> void:
		_polvo.golpe(centro, [MarcasCasilla.ORO, MarcasCasilla.LUZ], 18, 110.0))


func _volar(hasta: Vector2, tam: float, segundos: float, salto: float, al_llegar: Callable) -> void:
	_acabar_vuelo(false)
	var de: Vector2 = _base
	var giro: float = _giro
	var de_tam: float = _tam
	_al_llegar = al_llegar
	_vuelo = create_tween()
	_vuelo.tween_method(func(v: float) -> void:
		_base = de.lerp(hasta, v) - Vector2(0, sin(v * PI) * salto)
		_giro = giro * (1.0 - v)
		_tam = lerpf(de_tam, tam, v)
		_pintar(), 0.0, 1.0, segundos).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_vuelo.tween_callback(_acabar_vuelo)


# Si se coge otra a mitad del vuelo, esta llega de golpe.
func _acabar_vuelo(llega: bool = true) -> void:
	if _vuelo != null:
		_vuelo.kill()
		_vuelo = null
	if not llega or not _al_llegar.is_valid():
		return
	var fin: Callable = _al_llegar
	_al_llegar = Callable()
	fin.call()
	_soltar_pieza()


func _soltar_pieza() -> void:
	_sprite = null
	_textura = null
	queue_redraw()
