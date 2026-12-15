class_name CadenasVista
extends Node2D

# =========================================================
#  LAS CADENAS DEL GRILLETE (dentro de TableroVista). Pixel a pixel, en
#  hierro:
#   - cada grillete con presa: una cadena de eslabones de el a ella, por
#     detras de las piezas, y una argolla en los pies de la presa (la mitad de
#     atras debajo de la pieza y la de delante encima)
#   - al encadenar, la cadena sale a tirones hasta la presa, la argolla se
#     cierra y saltan chispas
#   - con un grillete elegido: una cadena floja hacia cada pieza que puede
#     encadenar y esquinas de hierro alrededor de ella
#  Los eslabones se preparan en cuatro orientaciones (recta, diagonal,
#  vertical y la otra diagonal), sin girar pixeles en pantalla.
# =========================================================

const HIERRO := Color("8c9aaa")
const HIERRO_OSCURO := Color("475565")
const BORDE := Color("1b202c")
const LUZ := Color("e2e8ee")
const COLORES := {"x": BORDE, "s": HIERRO_OSCURO, "b": HIERRO, "l": LUZ}
const ESLABON := [".xxxxx.", "xllbbbx", "xb...sx", "xbbsssx", ".xxxxx."]
const CANTO := [".xxxxx.", "xlbbbsx", ".xxxxx."]
const DIAGONAL := ["xxx....", "xlbx...", "xb.bs..", ".xb.sx.", "..sb.sx", "...xsxx", "....xxx"]
const CANTO_DIAGONAL := ["xx.....", "xlx....", ".xbx...", "..xbx..", "...xsx.", "....xsx", ".....xx"]
const ARGOLLA_TRASERA := [
	"..xxxxxxxxx..", ".xbsbbbbbsbx.", "xbsx.....xsbx",
	".............", ".............", ".............",
]
const ARGOLLA_DELANTERA := [
	".............", ".............", ".............",
	"xbllllllllsbx", ".xbbssssssbx.", "..xxxxxxxxx..",
]
const GOLPE := 0.44          # lo que dura el encadenar
const PX := 2.0              # cada pixel del dibujo, en pantalla

var vista: TableroVista
var _t: float = 0.0
var _eslabones: Array[Texture2D] = []
var _cantos: Array[Texture2D] = []
var _argolla_trasera: Texture2D
var _argolla_delantera: Texture2D
var _frente: Node2D
var _cadenas: Array = []        # [desde, pie, presa (casilla), avance]
var _vistas: Dictionary = {}    # [grillete, presa] (Piezas) que ya estaban
var _golpes: Array = []         # [casilla, vida]


func _ready() -> void:
	_eslabones = _direcciones(ESLABON, DIAGONAL)
	_cantos = _direcciones(CANTO, CANTO_DIAGONAL)
	_argolla_trasera = Pixeles.sello(ARGOLLA_TRASERA, COLORES)
	_argolla_delantera = Pixeles.sello(ARGOLLA_DELANTERA, COLORES)
	_frente = Node2D.new()
	_frente.name = "Frente"
	_frente.z_index = 1   # encima de las piezas
	_frente.draw.connect(_dibujar_frente)
	add_child(_frente)


func reiniciar() -> void:
	_t = 0.0
	_vistas.clear()
	_golpes.clear()


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	_t += delta
	for g: Array in _golpes:
		g[1] -= delta
	_golpes = _golpes.filter(func(g: Array) -> bool: return float(g[1]) > 0.0)
	_buscar_cadenas()
	queue_redraw()
	_frente.queue_redraw()


func _buscar_cadenas() -> void:
	_cadenas.clear()
	var t: TableroEstado = vista.combate.tablero
	var ahora: Dictionary = {}
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for g: Vector2i in t.casillas_de(b):
			var presa: Vector2i = Movimientos.presa_de(t, g)
			if presa == TableroVista.SIN_CASILLA or vista.oculta(g) or vista.oculta(presa):
				continue
			var par: Array = [t.pieza_en(g), t.pieza_en(presa)]
			ahora[par] = true
			if not _vistas.has(par) and _t > 0.2:
				_golpes.append([presa, GOLPE])
			_cadenas.append([_desde(g), _pie(presa), presa, _cierre(presa)])
	_vistas = ahora


# La cadena sale del cuerpo del grillete y acaba en los pies de la presa.
func _desde(c: Vector2i) -> Vector2:
	return vista.origen(c) + Vector2(TableroVista.LADO * 0.5, TableroVista.LADO * 0.61)


func _pie(c: Vector2i) -> Vector2:
	return vista.origen(c) + Vector2(TableroVista.LADO * 0.5, TableroVista.LADO * 0.83)


# Lo que ha salido de la cadena (a tirones de un cuarto) mientras encadena.
func _cierre(presa: Vector2i) -> float:
	for g: Array in _golpes:
		if g[0] == presa:
			return minf(1.0, float(floori((GOLPE - float(g[1])) * 20.0)) / 4.0)
	return 1.0


# ------------------------------------------------------------ dibujo

func _draw() -> void:
	if vista == null or vista.combate == null:
		return
	for k: Array in _cadenas:
		_cadena(k[0], k[1], 1.0, 0.0, float(k[3]))
		if float(k[3]) >= 1.0:
			Pixeles.estampar(self, _argolla_trasera, k[1], PX)
	# con el grillete elegido, a quien puede encadenar
	var objetivos: Array[Vector2i] = vista.objetivos(Habilidades.ENCADENAR)
	if not objetivos.is_empty():
		var fotograma: int = floori(_t * 15.0)
		var caida: float = TableroVista.LADO * (0.13 + 0.025 * sin(fotograma * 0.31))
		for c: Vector2i in objetivos:
			_cadena(_desde(vista.seleccion), _pie(c), 0.63, caida, 1.0)


func _dibujar_frente() -> void:
	if vista == null or vista.combate == null:
		return
	for k: Array in _cadenas:
		if float(k[3]) >= 1.0:
			Pixeles.estampar(_frente, _argolla_delantera, k[1], PX)
	for c: Vector2i in vista.objetivos(Habilidades.ENCADENAR):
		Pixeles.esquinas(_frente, vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0, TableroVista.LADO * Vector2(0.34, 0.37), PX, BORDE, HIERRO)
	for g: Array in _golpes:
		var edad: float = GOLPE - float(g[1])
		if edad < 0.18:
			continue
		var avance: float = clampf((edad - 0.18) / 0.26, 0.0, 1.0)
		var pie: Vector2 = vista.origen(g[0]) + Vector2(TableroVista.LADO * 0.5, TableroVista.LADO * 0.75)
		for i: int in 6:
			var a: float = TAU * float(i) / 6.0
			var d := Vector2(cos(a), sin(a) * 0.66)
			Pixeles.pixel(_frente, pie + d * TableroVista.LADO * (0.20 + avance * 0.24), PX, Color(LUZ if i % 2 == 0 else HIERRO, 1.0 - avance))


# Eslabon y canto alternos, en la orientacion mas cercana a la de la cadena;
# 'caida' la hace colgar (floja).
func _cadena(a: Vector2, b: Vector2, alfa: float, caida: float, avance: float) -> void:
	var largo: float = a.distance_to(b)
	if largo < 1.0:
		return
	var n: int = maxi(2, roundi(largo / (TableroVista.LADO * 0.17)))
	for i: int in range(1, n):
		var f: float = float(i) / float(n)
		if f > avance:
			break
		var centro: Vector2 = a.lerp(b, f) + Vector2(0, sin(f * PI) * caida)
		var tangente: Vector2 = b - a + Vector2(0, cos(f * PI) * PI * caida)
		var orientacion: int = posmod(roundi(tangente.angle() / (PI * 0.25)), 4)
		Pixeles.estampar(self, _eslabones[orientacion] if i % 2 == 1 else _cantos[orientacion], centro, PX, Color(1, 1, 1, alfa))


static func _direcciones(recta: Array, diagonal: Array) -> Array[Texture2D]:
	var horizontal: Image = Pixeles.imagen(recta, COLORES)
	var oblicua: Image = Pixeles.imagen(diagonal, COLORES)
	var vertical := horizontal.duplicate() as Image
	vertical.rotate_90(CLOCKWISE)
	var otra := oblicua.duplicate() as Image
	otra.flip_x()
	return [ImageTexture.create_from_image(horizontal), ImageTexture.create_from_image(oblicua),
		ImageTexture.create_from_image(vertical), ImageTexture.create_from_image(otra)]
