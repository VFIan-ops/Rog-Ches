class_name FxGambit
extends Node2D

# =========================================================
#  UN GAMBIT QUE SALTA EN UNA CASILLA, con su dibujo y, si da oro, un +N:
#     rayo      Fulgur: la descarga rodea a la captora
#     casco     Mercenarius: cae un casco de oro y se deshace en monedas
#     espectro  Vidua: el velo de la viuda sube de donde cayo la pieza
#     corona    Rex Moritur: la corona del rey se parte
#     toxicum   brota veneno incluso si la casilla está vacía
#     tributo   Candidum y Nigrum: brilla la casilla que paga
#     vindicta  el emblema asciende sobre su rey al dar el movimiento
# =========================================================

const ORO := Color("ffe497")
const ORO_FILO := Color("392010")
const LETRA := 12
const VENENO := preload("res://assets/arte/tablero/gambit_toxicum.png")
const VINDICTA := preload("res://assets/arte/tablero/gambit_vindicta.png")
const TRAZOS := preload("res://src/combate/trazos_gambit.gd")
# Tira, lo que dura la tira, lo que dura todo y lo que ocupa en casillas.
const TIPOS := {
	"rayo": [preload("res://assets/arte/tablero/gambit_rayo.png"), 0.72, 0.72, 1.0],
	"casco": [preload("res://assets/arte/tablero/gambit_casco.png"), 0.96, 1.15, 0.78],
	"espectro": [preload("res://assets/arte/tablero/gambit_espectro.png"), 1.2, 1.4, 0.88],
	"corona": [preload("res://assets/arte/tablero/gambit_corona.png"), 0.96, 0.96, 0.84],
	"toxicum": [VENENO, 1.0, 1.0, 1.0],
	"tributo": [ArteCombate.MONEDA, 0.72, 0.8, 0.28],
	"vindicta": [VINDICTA, 1.0, 1.0, 0.87],
}

var _tipo: String
var _oro: int = 0
var _t: float = 0.0
var _techo: float = 0.0    # lo que puede subir sin salirse del tablero


# 'centro' es el de la casilla, en el tablero; empieza tras 'retraso', y si
# en esa casilla ya hay otro (Mercenarius y Vidua), cuando acabe.
static func crear(capa: Node2D, tipo: String, centro: Vector2, oro: int = 0, retraso: float = 0.0) -> FxGambit:
	for n: Node in capa.get_children():
		var otro := n as FxGambit
		if otro != null and otro.position == centro:
			retraso = maxf(retraso, otro._queda())
	var fx := FxGambit.new()
	fx.name = "Gambit" + tipo.capitalize()
	fx._tipo = tipo
	fx._oro = oro
	fx._t = -retraso
	fx._techo = maxf(0.0, centro.y - TableroVista.LADO * 0.5)
	fx.position = centro
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	capa.add_child(fx)
	return fx


func _queda() -> float:
	return (float(TIPOS[_tipo][2]) if TIPOS.has(_tipo) else TRAZOS.DURACION) - _t


func _process(delta: float) -> void:
	_t += delta
	if _queda() <= 0.0:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	if _t < 0.0:
		return
	match _tipo:
		"rayo":
			TRAZOS.descarga(self, _t, _techo)
			_tira(Vector2.ZERO, 1.0, 1.0)
		"casco":
			_casco()
		"espectro":
			_espectro()
		"corona":
			_tira(Vector2(0, (-0.18 + 0.06 * _t / 0.96) * TableroVista.LADO), 1.0, _cae(0.96, 0.18))
		"toxicum":
			_tira(Vector2.ZERO, 1.0, 1.0, 15, 5)
		"tributo":
			_tributo()
		"vindicta":
			_vindicta()
		_:
			TRAZOS.dibujar(self, _tipo, _t / TRAZOS.DURACION)
	if _oro > 0:
		_cobro()


# De 1 a 0 en los ultimos 'segundos' antes de 'fin'.
func _cae(fin: float, segundos: float) -> float:
	return clampf((fin - _t) / segundos, 0.0, 1.0)


func _tira(donde: Vector2, escala: float, alfa: float, fotogramas: int = 8, columnas: int = 4) -> void:
	var datos: Array = TIPOS[_tipo]
	var i: int = int(_t / float(datos[1]) * fotogramas)
	if i >= fotogramas:
		return
	var lado: float = TableroVista.LADO * float(datos[3]) * escala
	Pixeles.fotograma(self, datos[0], i, columnas, Rect2(donde - Vector2.ONE * lado * 0.5, Vector2.ONE * lado), Color(1, 1, 1, alfa))


func _tributo() -> void:
	var lado: float = TableroVista.LADO
	var borde := Rect2(-Vector2.ONE * lado * 0.46, Vector2.ONE * lado * 0.92)
	var pulso: float = clampf(_t / 0.08, 0.0, 1.0) * _cae(0.56, 0.36)
	draw_rect(borde, Color(ORO_FILO, pulso), false, 4.0)
	var celda := Vector2i(position / lado)
	var tono := ORO if (celda.x + celda.y) % 2 == 0 else Color("cda5ff")
	draw_rect(borde, Color(tono, pulso), false, 2.0)
	var tam: Vector2 = Vector2.ONE * lado * float(TIPOS[_tipo][3])
	var sube: float = minf(lado * 0.5, _techo + lado * 0.18) * clampf(_t / 0.72, 0.0, 1.0)
	var centro := Vector2(-lado * 0.17, lado * 0.10 - sube)
	draw_texture_rect(ArteCombate.MONEDA, Rect2(centro - tam * 0.5, tam), false, Color(Color.WHITE, _cae(0.8, 0.24)))


func _vindicta() -> void:
	# Flechas de movimiento a ambos lados del rey.
	for signo: int in [-1, 1]:
		var p := Vector2(signo * 21, 12 - 28 * _t)
		for i: int in 2:
			var punta := p + Vector2.DOWN * 8 * i
			for lado: int in [-1, 1]:
				var extremo := punta + Vector2(5 * lado, 5)
				draw_line(punta, extremo, Color(ORO_FILO, 1 - _t * _t), 5)
				draw_line(punta, extremo, Color(ORO, 1 - _t * _t), 2)
	var tam: Vector2 = Vector2.ONE * TableroVista.LADO * float(TIPOS[_tipo][3])
	var altura: float = sin(_t * PI * 0.5) * 45.0
	var centro := Vector2(0, -minf(8.0 + altura, _techo + 8.0))
	draw_texture_rect(VINDICTA, Rect2(centro - tam * 0.5, tam), false, Color(Color.WHITE, 1.0 - _t * _t))


# Cae, golpea con un destello y sube mientras se deshace.
func _casco() -> void:
	var lado: float = TableroVista.LADO
	var caer: float = clampf(_t / 0.20, 0.0, 1.0)
	var rebote: float = sin(clampf((_t - 0.20) / 0.12, 0.0, 1.0) * PI) * lado * 0.035
	var sube: float = minf(lado * 0.18, _techo) * clampf((_t - 0.52) / 0.44, 0.0, 1.0)
	var asiento := Vector2(0, -minf(lado * 0.24, _techo + lado * 0.11))
	var alto: float = minf(lado * 0.24, _techo) * pow(1.0 - caer, 2.0) + rebote + sube
	_tira(asiento - Vector2(0, alto), lerpf(0.72, 1.0, clampf(_t / 0.14, 0.0, 1.0)), clampf(_t / 0.08, 0.0, 1.0) * _cae(1.15, 0.22))
	var golpe: float = clampf((_t - 0.20) / 0.18, 0.0, 1.0)
	if golpe > 0.0 and golpe < 1.0:
		for i: int in 6:
			var punto: Vector2 = asiento + Vector2.from_angle(i * TAU / 6.0) * lerpf(0.17, 0.36, golpe) * lado
			Pixeles.pixel(self, punto, 2.0, Color(1.0, 0.89, 0.5, sin(golpe * PI) * 0.9))


# El velo sube meciendose; las ultimas motas siguen un poco mas.
func _espectro() -> void:
	var lado: float = TableroVista.LADO
	var f: float = clampf(_t / 1.2, 0.0, 1.0)
	var sube: float = minf(lado * 0.42, _techo + lado * 0.12) * (1.0 - pow(1.0 - f, 2.0))
	var donde := Vector2(sin(f * PI) * lado * 0.04, lado * 0.12 - sube)
	_tira(donde, 1.0, clampf(_t / 0.15, 0.0, 1.0) * _cae(1.3, 0.22) * 0.92)
	var motas: float = clampf((_t - 0.78) / 0.62, 0.0, 1.0)
	if motas > 0.0:
		for i: int in 8:
			var signo: float = -1.0 if i % 2 == 0 else 1.0
			var punto: Vector2 = donde + Vector2(signo * (3.0 + (i % 4) * 3.0 + motas * 4.0), -(i % 3) * 6.0 - motas * 8.0)
			Pixeles.pixel(self, punto, 2.0 if i % 3 == 0 else 1.0, Color(1.0, 0.81, 0.35, sin(motas * PI) * 0.8))


func _cobro() -> void:
	var fin: float = float(TIPOS[_tipo][2])
	var entra: float = 0.18 if _tipo == "casco" else 0.30
	var alfa: float = clampf((_t - entra) / 0.14, 0.0, 1.0) * _cae(fin, 0.25)
	if alfa <= 0.0:
		return
	var sube: float = clampf((_t - entra - 0.06) / 0.75, 0.0, 1.0)
	var base := Vector2(0.18, 0.28 - 0.26 * sube) * TableroVista.LADO
	draw_string_outline(TableroVista.FUENTE, base.round(), "+%d" % _oro, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, 4, Color(ORO_FILO, alfa))
	draw_string(TableroVista.FUENTE, base.round(), "+%d" % _oro, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, Color(ORO, alfa))
