class_name BombasVista
extends Node2D

# =========================================================
#  LA BOMBA DE RELOJERIA pegada a su pieza: atada con una cuerda, con los
#  turnos que faltan pintados en ella y la mecha encendida, mas corta cada
#  turno. Cae desde arriba al ponerla, brinca cuando baja la cuenta y en el
#  ultimo turno tiembla y se pone al rojo. Sigue a la pieza cuando se mueve.
#  Va encima de las piezas (TableroVista); lo que tapa la niebla no se ve.
# =========================================================

const PX := 2.0
const DIBUJO: Array[String] = [
	"....obBBo....",
	"....obbbo....",
	"...ooooooo...",
	"..odmmmmddo..",
	".odmwwmmdddo.",
	".odmwmmmdddo.",
	".odmmmmddddo.",
	".oddmmdddddo.",
	".odddddddddo.",
	".odddddddddo.",
	"..odddddddo..",
	"...ooooooo...",
]
const FRIA := {
	"o": Color("0d0a12"), "d": Color("2c2838"), "m": Color("4b4663"), "w": Color("d9d4f2"),
	"b": Color("a8752a"), "B": Color("ffd87a"),
}
const AL_ROJO := {
	"o": Color("1c0508"), "d": Color("8f1d1d"), "m": Color("d23b2a"), "w": Color("ffe0b8"),
	"b": Color("a8752a"), "B": Color("ffd87a"),
}
const SITIO := Vector2(-11, 10)      # del centro de la casilla al de la bomba
const CUERDA := Color("b98a4e")
const CUERDA_SOMBRA := Color("3a2212")
const MECHA := Color("d8cbb0")
# De la boca de la bomba a la punta: un trozo por turno que falta.
const CAMINO: Array[Vector2] = [Vector2(0, -13), Vector2(-3, -18), Vector2(-8, -21), Vector2(-14, -19)]
const CAE := 0.34
const ALTURA := 70.0
const BRINCA := 0.3
const LETRA := 15
const CIFRA := Color("fff4db")

var vista: TableroVista
var _t: float = 0.0
var _fria: ImageTexture
var _roja: ImageTexture
var _bombas: Dictionary[Pieza, Dictionary] = {}   # {turnos, cae, brinca}
var _chispas: Array[Dictionary] = []              # {pos, vel, vida}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fria = Pixeles.sello(DIBUJO, FRIA)
	_roja = Pixeles.sello(DIBUJO, AL_ROJO)


# Otra partida: las que ya hubiera puestas no vuelven a caer.
func reiniciar() -> void:
	_t = 0.0
	_bombas.clear()
	_chispas.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	_t += delta
	var t: TableroEstado = vista.combate.tablero
	var ahora: Dictionary[Pieza, Dictionary] = {}
	for bando: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for c: Vector2i in t.casillas_de(bando):
			var p: Pieza = t.pieza_en(c)
			if p.bomba <= 0 or vista.oculta(c):
				continue
			var b: Dictionary = _bombas.get(p, {"turnos": p.bomba, "cae": 0.0 if _t < 0.2 else CAE, "brinca": 0.0})
			if int(b["turnos"]) != p.bomba:
				b["turnos"] = p.bomba
				b["brinca"] = BRINCA
			var caia: bool = float(b["cae"]) > 0.0
			b["cae"] = maxf(0.0, float(b["cae"]) - delta)
			b["brinca"] = maxf(0.0, float(b["brinca"]) - delta)
			b["centro"] = _centro(c)
			if caia and float(b["cae"]) == 0.0:
				_pegar(c)
			ahora[p] = b
			if not caia and randf() < delta * 26.0:
				_chispas.append({"pos": _punta(b), "vel": Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(16, 44), "vida": randf_range(0.2, 0.4)})
	_bombas = ahora
	for ch: Dictionary in _chispas:
		ch["pos"] += ch["vel"] * delta
		ch["vel"] += Vector2(0, 90) * delta
		ch["vida"] -= delta
	_chispas = _chispas.filter(func(ch: Dictionary) -> bool: return float(ch["vida"]) > 0.0)
	queue_redraw()


# El de la casilla, con lo que se haya movido el dibujo de la pieza.
func _centro(c: Vector2i) -> Vector2:
	var centro: Vector2 = vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0
	var s: Sprite2D = vista.sprite_en(c)
	return centro if s == null else centro + s.position - vista.pos_pieza(c)


func _pegar(c: Vector2i) -> void:
	var golpe: Vector2 = _centro(c) + SITIO
	Fx.anillo(vista.capa_fx, golpe, Color("ffa25a"), 26.0, 3.0, 0.35)
	Fx.estallido(vista.capa_fx, golpe, Color("ffda56"), 12, 90.0)
	Sonido.efecto("cerrojo", "", 0.7)
	var s: Sprite2D = vista.sprite_en(c)
	if s != null:
		Fx.rebote(s)


func _punta(b: Dictionary) -> Vector2:
	return Vector2(b["centro"]) + SITIO + CAMINO[clampi(int(b["turnos"]), 1, CAMINO.size() - 1)]


func _draw() -> void:
	for b: Dictionary in _bombas.values():
		_bomba(b)
	for ch: Dictionary in _chispas:
		Pixeles.pixel(self, ch["pos"], PX, Color("ffda56").lerp(Color("ff5a2a"), 1.0 - float(ch["vida"]) / 0.4))


func _bomba(b: Dictionary) -> void:
	var turnos: int = b["turnos"]
	var falta: float = float(b["cae"]) / CAE
	var centro: Vector2 = Vector2(b["centro"]) + SITIO
	var ultimo: bool = turnos <= 1
	centro.y -= ALTURA * falta * falta + 7.0 * sin(PI * float(b["brinca"]) / BRINCA)
	if ultimo:
		centro.x += roundf(sin(_t * 46.0))
	if falta == 0.0:
		_cuerda(Vector2(b["centro"]) + Vector2(0, SITIO.y))
	_mecha(centro, turnos)
	var latido: float = 0.5 + 0.5 * sin(_t * (11.0 if ultimo else 4.0))
	Pixeles.estampar(self, _fria, centro, PX)
	if ultimo:
		Pixeles.estampar(self, _roja, centro, PX, Color(1, 1, 1, latido))
	var texto: String = str(turnos)
	var fuente: Font = TableroVista.FUENTE
	var ancho: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x
	var donde: Vector2 = (centro + Vector2(-ancho / 2.0, 9.0)).round()
	draw_string_outline(fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, 4, Color("0d0a12"))
	draw_string(fuente, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, CIFRA)


# La vuelta de cuerda que la sujeta: la mitad de delante.
func _cuerda(centro: Vector2) -> void:
	for x: int in range(-5, 6):
		var y: float = 2.0 * sqrt(maxf(0.0, 1.0 - (x * x) / 25.0))
		var punto: Vector2 = centro + Vector2(x, y) * PX
		Pixeles.pixel(self, punto + Vector2(0, PX), PX, CUERDA_SOMBRA)
		Pixeles.pixel(self, punto, PX, CUERDA if x % 3 != 0 else CUERDA.darkened(0.3))


# La mecha que queda y, en la punta, la llama.
func _mecha(centro: Vector2, turnos: int) -> void:
	var trozos: int = clampi(turnos, 1, CAMINO.size() - 1)
	for i: int in trozos:
		for celda: Vector2i in Pixeles.recta(centro + CAMINO[i], centro + CAMINO[i + 1], PX):
			Pixeles.pixel(self, Vector2(celda) * PX + Vector2(PX, 0), PX, CUERDA_SOMBRA)
			Pixeles.pixel(self, Vector2(celda) * PX, PX, MECHA)
	var punta: Vector2 = centro + CAMINO[trozos]
	var viva: float = 0.5 + 0.5 * sin(_t * 31.0)
	draw_circle(punta, 7.0 + 2.0 * viva, Color(1.0, 0.6, 0.15, 0.3))
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		Pixeles.pixel(self, punta + d * PX * (2.0 if viva > 0.5 else 1.0), PX, Color("ffb02e"))
	Pixeles.pixel(self, punta, PX, Color("fffbe0"))
