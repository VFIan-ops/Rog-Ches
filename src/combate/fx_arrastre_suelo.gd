class_name FxArrastreSuelo
extends Node2D

# =========================================================
#  LO QUE UNA PIEZA ARRASTRADA DEJA EN EL TABLERO, por debajo de las piezas:
#  su silueta en la casilla de donde sale, la sombra que la sigue y cuatro
#  esquinas que se cierran sobre la casilla donde caeria si la soltaras
#  (doradas; rojas si captura, celestes si se despliega). Donde se posa,
#  levanta polvo.
# =========================================================

const PX := 2.0
const SILUETA := Color(0.06, 0.04, 0.03, 0.42)
const RADIO := 27.0              # de las esquinas, ya cerradas
const ABIERTO := 38.0            # y al llegar a una casilla
const CIERRA := 16.0             # lo deprisa que se cierran y saltan de casilla
const POLVO: Array[Color] = [Color("e8c98a"), Color("fff1c4"), Color("a8743c")]
# media anchura de cada fila de la sombra, de arriba abajo
const SOMBRA: Array[int] = [7, 10, 11, 10, 7]

var tablero: TableroVista
var _origen: Vector2i = TableroVista.SIN_CASILLA
var _textura: Texture2D
var _activo: bool = false
var _sombra := Vector2.ZERO
var _altura: float = 0.0
var _destino: Vector2i = TableroVista.SIN_CASILLA
var _color: Color = Color.WHITE
var _marco := Vector2.ZERO
var _radio: float = ABIERTO
var _polvo: PolvoPixel


func _init(p_tablero: TableroVista) -> void:
	name = "ArrastreSuelo"
	tablero = p_tablero
	_polvo = PolvoPixel.new()
	_polvo.name = "Polvo"
	add_child(_polvo)


# 'origen' es SIN_CASILLA si viene del inventario.
func empezar(origen: Vector2i, textura: Texture2D) -> void:
	_origen = origen
	_textura = textura
	_activo = true
	_destino = TableroVista.SIN_CASILLA


func terminar() -> void:
	_activo = false
	_destino = TableroVista.SIN_CASILLA
	queue_redraw()


# Ha vuelto a su casilla: ya no hace falta su silueta.
func borrar_silueta() -> void:
	_textura = null
	queue_redraw()


# La casilla donde caeria. true si es otra que antes.
func apuntar(c: Vector2i, color: Color) -> bool:
	if c == _destino:
		return false
	if c != TableroVista.SIN_CASILLA:
		var centro: Vector2 = _centro(c)
		if _destino == TableroVista.SIN_CASILLA or _marco.distance_to(centro) > TableroVista.LADO * 2.5:
			_marco = centro
		_radio = ABIERTO
		_color = color
	_destino = c
	queue_redraw()
	return c != TableroVista.SIN_CASILLA


# Donde da la sombra (la base de la pieza) y lo alta que va, de 0 a 1.
func seguir(base: Vector2, altura: float) -> void:
	_sombra = base
	_altura = altura
	queue_redraw()


func posarse(c: Vector2i, retraso: float, cuantas: int = 14) -> void:
	var tw := create_tween()
	tw.tween_interval(retraso)
	tw.tween_callback(func() -> void: _polvo.golpe(tablero.pos_pieza(c), POLVO, cuantas))


func _process(delta: float) -> void:
	if _destino == TableroVista.SIN_CASILLA:
		return
	var paso: float = 1.0 - exp(-CIERRA * delta)
	_marco = _marco.lerp(_centro(_destino), paso)
	_radio = lerpf(_radio, RADIO, paso)
	queue_redraw()


func _centro(c: Vector2i) -> Vector2:
	return tablero.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0


func _draw() -> void:
	if _textura != null and _origen != TableroVista.SIN_CASILLA:
		var parte: Rect2 = TableroVista.parte_visible(_textura)
		var tam: Vector2 = parte.size * TableroVista.escala_para(parte.size)
		draw_texture_rect_region(_textura, Rect2(tablero.pos_pieza(_origen) - Vector2(tam.x / 2.0, tam.y), tam), parte, SILUETA)
	if not _activo:
		return
	if _destino != TableroVista.SIN_CASILLA:
		var radio: Vector2 = Vector2.ONE * _radio
		Pixeles.esquinas(self, _marco + Vector2.ONE * PX, radio, PX, Color(MarcasCasilla.TINTA, 0.6), Color.TRANSPARENT)
		Pixeles.esquinas(self, _marco, radio, PX, _color, MarcasCasilla.LUZ)
	if Rect2(Vector2.ZERO, tablero.tamano()).has_point(_sombra):
		var centro: Vector2 = (_sombra / PX).round() * PX
		for i: int in SOMBRA.size():
			# cuanto mas alta, mas pequena y mas clara
			var mitad: float = (SOMBRA[i] - roundf(2.0 * _altura)) * PX
			draw_rect(Rect2(centro.x - mitad, centro.y + (i - 2) * PX, mitad * 2.0, PX), Color(MarcasCasilla.TINTA, 0.5 - 0.12 * _altura))
