class_name RosaVista
extends Node2D

# =========================================================
#  LA ROSA DE LOS VIENTOS (dentro de TableroVista):
#   - su aura: las casillas de alrededor de cada rosa, en turquesa, con el
#     borde latiendo y un aspa en la esquina. Va debajo de las piezas; si hay
#     varias rosas juntas, es una sola mancha
#   - encima de cada pieza que gira (Movimientos.esta_girada, de los dos
#     bandos), una chapa que cambia de cruz a aspa: lo recto pasa a diagonal
#     y al reves
#   - cuando una pieza empieza a girar, dos flechas dan la vuelta a su
#     alrededor; cuando deja de hacerlo, la dan al reves
#  Con niebla, lo que no se ve no se marca.
# =========================================================

const COLOR := Color(0.45, 0.95, 0.85)
const LUZ := Color("e6fff8")
const COLORES := {"x": Color("0d2b2c"), "f": Color("1f6f6b"), "c": LUZ}
const CRUZ := [
	"..xxxxx..", ".xfffffx.", "xfffcfffx", "xfffcfffx", "xfcccccfx",
	"xfffcfffx", "xfffcfffx", ".xfffffx.", "..xxxxx..",
]
const ASPA := [
	"..xxxxx..", ".xfffffx.", "xfcfffcfx", "xffcfcffx", "xfffcfffx",
	"xffcfcffx", "xfcfffcfx", ".xfffffx.", "..xxxxx..",
]
const CAMBIO := 0.7          # lo que dura cada cara de la chapa
const VUELTA := 0.6          # lo que tardan las flechas
const RADIO := 24.0
const PX := 2.0              # cada pixel del dibujo, en pantalla

var vista: TableroVista
var _t: float = 0.0
var _cruz: Texture2D
var _aspa: Texture2D
var _frente: Node2D
var _aura: Dictionary = {}      # casilla -> true
var _giradas: Dictionary = {}   # Pieza -> true, las que giran ahora
var _vueltas: Array = []        # [Pieza, vida, sentido]


func _ready() -> void:
	_cruz = Pixeles.sello(CRUZ, COLORES)
	_aspa = Pixeles.sello(ASPA, COLORES)
	_frente = Node2D.new()
	_frente.name = "Frente"
	_frente.z_index = 1   # encima de las piezas
	_frente.draw.connect(_dibujar_frente)
	add_child(_frente)


func reiniciar() -> void:
	_t = 0.0
	_aura.clear()
	_giradas.clear()
	_vueltas.clear()


# Las piezas que llevan la chapa.
func giradas() -> Array:
	return _giradas.keys()


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	_t += delta
	for v: Array in _vueltas:
		v[1] -= delta
	_vueltas = _vueltas.filter(func(v: Array) -> bool: return float(v[1]) > 0.0)
	_mirar()
	queue_redraw()
	_frente.queue_redraw()


# Rehace el aura y apunta las piezas que empiezan o dejan de girar.
func _mirar() -> void:
	var t: TableroEstado = vista.combate.tablero
	var ahora: Dictionary = {}
	_aura.clear()
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for c: Vector2i in t.casillas_de(b):
			if vista.oculta(c):
				continue
			var p: Pieza = t.pieza_en(c)
			if p.tipo == "rosa_de_los_vientos":
				_rodear(t, c)
			if Movimientos.esta_girada(t, c):
				ahora[p] = true
				if not _giradas.has(p):
					_vueltas.append([p, VUELTA, 1.0])
	for p: Pieza in _giradas:
		if not ahora.has(p) and t.casilla_de(p) != TableroVista.SIN_CASILLA:
			_vueltas.append([p, VUELTA, -1.0])
	_giradas = ahora


func _rodear(t: TableroEstado, rosa: Vector2i) -> void:
	_aura[rosa] = true
	for d: Vector2i in Movimientos.OCHO:
		if t.dentro(rosa + d) and not t.esta_bloqueada(rosa + d):
			_aura[rosa + d] = true


# ------------------------------------------------------------ dibujo

func _draw() -> void:
	var lado: float = TableroVista.LADO
	var pulso: float = 0.75 + 0.25 * sin(_t * 2.5)
	for c: Vector2i in _aura:
		var r := Rect2(vista.origen(c), Vector2(lado, lado))
		draw_rect(r, Color(COLOR, 0.20 * pulso))
		# el borde, solo por fuera de la mancha
		for d: Vector2i in Movimientos.RECTAS:
			if _aura.has(c + d):
				continue
			var ancho := Vector2(lado if d.x == 0 else PX, lado if d.y == 0 else PX)
			var esquina := Vector2(lado - PX if d.x > 0 else 0.0, lado - PX if d.y > 0 else 0.0)
			draw_rect(Rect2(r.position + esquina, ancho), Color(COLOR, 0.95 * pulso))
		if vista.combate.tablero.hay_pieza(c):
			continue
		for i: int in range(-2, 3):
			for s: int in ([1, -1] if i != 0 else [1]):
				Pixeles.pixel(self, r.position + Vector2(lado - 10.0 + i * PX, 10.0 + i * s * PX), PX, Color(COLOR, 0.8 * pulso))


func _dibujar_frente() -> void:
	if vista == null or vista.combate == null:
		return
	var t: TableroEstado = vista.combate.tablero
	var chapa: Texture2D = _aspa if fmod(_t, CAMBIO * 2.0) >= CAMBIO else _cruz
	for p: Pieza in _giradas:
		Pixeles.estampar(_frente, chapa, vista.origen(t.casilla_de(p)) + Vector2(TableroVista.LADO - 11.0, 11.0), PX)
	for v: Array in _vueltas:
		var c: Vector2i = t.casilla_de(v[0])
		if c != TableroVista.SIN_CASILLA and not vista.oculta(c):
			_flechas(vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0, 1.0 - float(v[1]) / VUELTA, float(v[2]))


# Dos flechas enfrentadas que dan media vuelta frenando y se apagan.
func _flechas(centro: Vector2, avance: float, sentido: float) -> void:
	var giro: float = PI * (1.0 - pow(1.0 - avance, 3.0))
	var alfa: float = clampf((1.0 - avance) * 2.5, 0.0, 1.0)
	for mitad: int in 2:
		var punta: float = (mitad * PI + giro) * sentido
		for i: int in 18:
			var cola: Vector2 = centro + Vector2.from_angle(punta - i * 0.08 * sentido) * RADIO
			Pixeles.pixel(_frente, cola, PX, Color(COLOR, alfa * (1.0 - i / 20.0)))
			Pixeles.pixel(_frente, cola + Vector2(0, PX), PX, Color(COLORES["x"], alfa * 0.6 * (1.0 - i / 20.0)))
		# la punta: un triangulo que mira a donde gira
		var base: Vector2 = centro + Vector2.from_angle(punta) * RADIO
		var delante: Vector2 = Vector2.from_angle(punta + PI * 0.5 * sentido)
		var lado: Vector2 = Vector2.from_angle(punta)
		for crece: Array in [[9.0, COLORES["x"]], [6.0, LUZ]]:
			var r: float = crece[0]
			_frente.draw_colored_polygon(PackedVector2Array([base + delante * r * 1.3, base - delante * r * 0.6 + lado * r, base - delante * r * 0.6 - lado * r]), Color(crece[1], alfa))
