class_name FxCartas
extends Node

signal sorteo_lanzado(duracion: float)

# =========================================================
#  LO QUE SE VE AL USAR UNA CARTA (la tuya o la del rival). Antes de que
#  haga su efecto (Combate.carta_por_usar) se apunta como esta cada pieza;
#  despues (carta_usada) se compara y cada cambio tiene su animacion, en el
#  color de la clase de la carta:
#     pieza nueva          columna de luz y onda (Refuerzos, Hermandad...)
#     cambia de sitio      onda en la salida y en la llegada
#     cambia de tipo       onda y chispas de oro (Caballo Torre...)
#     se congela           destello de hielo; veneno, sangre, maldicion,
#                          bomba, escudo, oro... cada uno con su color
#     se cura              chispas blancas
#     desaparece           se deshace en chispas
#  Las casillas que pide la carta se marcan al lanzarla. Si no cambia
#  ninguna pieza (una carta de efecto: Super Turno, Buen Regateador...), una
#  onda recorre el tablero desde el centro y laten las piezas de quien la
#  usa. Lo escondido por la niebla no se ensena.
# =========================================================

const COLOR_CLASE := {
	"movimiento": Color("7cc4ff"), "economia": Color("ffd166"), "potenciador": Color("ff8a4c"),
	"proteccion": Color("8fe08a"), "tablero": Color("c58bff"),
}
# Lo que se apunta de cada pieza y el color con que se ve al ganarlo.
const ESTADOS := {
	"congelada": Color(0.6, 0.85, 1.0), "veneno": Color(0.5, 0.83, 0.29),
	"sangra": Color(0.85, 0.15, 0.15), "maldita": Color(0.8, 0.3, 0.9),
	"bomba": Color(0.96, 0.64, 0.39), "protegida": Color("9cc6f2"),
	"inmune": Color(0.95, 0.95, 0.7), "de_oro": Color(0.98, 0.8, 0.25),
	"recompensa": Color(0.95, 0.55, 0.15), "mercenario": Color(0.98, 0.8, 0.25),
	"alfa": Color(0.9, 0.25, 0.25),
}
const MALOS: Array[String] = ["congelada", "veneno", "sangra", "maldita"]
const CASCADA := 0.07   # entre una pieza y la siguiente

var combate: Combate
var vista: TableroVista
var _antes: Dictionary = {}          # Pieza -> {casilla, tipo, estados...}
var _objetivos: Array[Vector2i] = []
var _sorteo: FxSorteoCarta


func montar(c: Combate, v: TableroVista) -> void:
	combate = c
	vista = v
	_sorteo = null
	c.carta_por_usar.connect(_al_ir_a_usar)
	c.carta_usada.connect(_al_usar)
	c.carta_sorteada.connect(_al_sortear)


func tiempo_sorteo() -> float:
	return _sorteo.tiempo_restante() if is_instance_valid(_sorteo) else 0.0


func _al_sortear(bando: String, id: String, resultado: int, texto: String, casilla: Vector2i) -> void:
	var fx := FxSorteoCarta.new()
	fx.configurar(bando, id, resultado, texto, tiempo_sorteo())
	var centro: Vector2 = vista.tamano() * 0.5
	fx.position = centro
	if combate.tablero.dentro(casilla) and not vista.oculta(casilla):
		fx.position = _centro(casilla) - Vector2(0, 25)
		fx.rotulo_en(Vector2(centro.x - fx.position.x, -39.0 if casilla.y > 0 else 37.0))
	_sorteo = fx
	vista.capa_fx.add_child(fx, true)
	sorteo_lanzado.emit(fx.tiempo_restante())


func _al_ir_a_usar(_bando: String, _id: String, objetivos: Array[Vector2i]) -> void:
	_antes = _foto()
	_objetivos = objetivos


# Cada pieza del tablero, con su casilla y sus estados.
func _foto() -> Dictionary:
	var t: TableroEstado = combate.tablero
	var out: Dictionary = {}
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for c: Vector2i in t.casillas_de(b):
			var p: Pieza = t.pieza_en(c)
			var d: Dictionary = {"casilla": c, "tipo": p.tipo, "bando": b}
			for e: String in ESTADOS:
				var v: Variant = p.get(e)
				d[e] = bool(v) if v is bool else int(v) > 0
			out[p] = d
	return out


func _al_usar(bando: String, id: String) -> void:
	var def: CartaDef = Catalogo.carta(id)
	if def == null or vista == null:
		return
	var color: Color = COLOR_CLASE[EfectosActivos.clase(def)]
	var con_sorteo: bool = is_instance_valid(_sorteo) and _sorteo.carta == id
	var revelar: float = _sorteo.tiempo_hasta_revelar() if con_sorteo else 0.0
	for o: Vector2i in _objetivos:
		if not vista.oculta(o):
			Fx.destello(vista.capa_fx, Rect2(vista.origen(o), Vector2.ONE * TableroVista.LADO), Color(color, 0.5), 0.5)
			Fx.anillo(vista.capa_fx, _centro(o), color, 44.0, 5.0, 0.55)
	var despues: Dictionary = _foto()
	var paso: int = 0
	for p: Pieza in despues:
		var d: Dictionary = despues[p]
		var c: Vector2i = d["casilla"]
		if vista.oculta(c):
			continue
		var hechos: Array[Callable] = _cambios(p, d, color)
		if not hechos.is_empty():
			var demora: float = revelar + paso * CASCADA
			if id == "refuerzos_inesperados" and not _antes.has(p):
				_recibir_refuerzo(c, demora)
			_luego(demora, hechos)
			paso += 1
	for p: Pieza in _antes:
		if not despues.has(p):
			var c2: Vector2i = _antes[p]["casilla"]
			if not vista.oculta(c2):
				_luego(revelar + paso * CASCADA, [_deshacer.bind(c2, color)])
				paso += 1
	if paso == 0 and not con_sorteo:
		_onda(bando, color)
	_antes = {}
	_objetivos = []


# Lo que hay que ensenar de una pieza que sigue en el tablero.
func _cambios(p: Pieza, d: Dictionary, color: Color) -> Array[Callable]:
	var c: Vector2i = d["casilla"]
	var out: Array[Callable] = []
	if not _antes.has(p):
		out.append(_aparecer.bind(c, color))
		return out
	var a: Dictionary = _antes[p]
	if a["casilla"] != c:
		out.append(_saltar.bind(a["casilla"], c, color))
	if a["tipo"] != d["tipo"]:
		out.append(_transformar.bind(c))
	if a["bando"] != d["bando"]:
		out.append(_cambiar_bando.bind(c))
	var curada: bool = false
	for e: String in ESTADOS:
		if d[e] and not a[e]:
			out.append(_estado.bind(c, e))
		elif a[e] and not d[e] and e in MALOS:
			curada = true
	if curada:
		out.append(_curar.bind(c))
	return out


func _luego(segundos: float, hechos: Array[Callable]) -> void:
	if segundos <= 0.0:
		for h: Callable in hechos:
			h.call()
		return
	var este: Combate = combate
	var tw := create_tween()
	tw.tween_interval(segundos)
	tw.tween_callback(func() -> void:
		if este == combate:
			for h: Callable in hechos:
				h.call())


func _centro(c: Vector2i) -> Vector2:
	return vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0


# ------------------------------------------------------------ cada cambio

func _aparecer(c: Vector2i, color: Color) -> void:
	var lado: float = TableroVista.LADO
	Fx.destello(vista.capa_fx, Rect2(vista.origen(c) + Vector2(lado * 0.25, -lado * 0.7), Vector2(lado * 0.5, lado * 1.7)), Color(color, 0.55), 0.5)
	Fx.anillo(vista.capa_fx, _centro(c), color, 36.0, 4.0, 0.5)
	Fx.estallido(vista.capa_fx, _centro(c), color, 12, 120.0)
	var s: Sprite2D = vista.sprite_en(c)
	if s != null:
		Fx.rebote(s)


func _recibir_refuerzo(c: Vector2i, demora: float) -> void:
	var s: Sprite2D = vista.sprite_en(c)
	if s == null:
		return
	s.self_modulate.a = 0.0
	var tw := s.create_tween()
	tw.tween_interval(demora)
	tw.tween_property(s, "self_modulate:a", 1.0, TableroVista.DURACION_JUGADA)


func _cambiar_bando(c: Vector2i) -> void:
	var color := Color("d3a4ff")
	Fx.destello(vista.capa_fx, Rect2(vista.origen(c), Vector2.ONE * TableroVista.LADO), Color(color, 0.52), 0.48)
	Fx.anillo(vista.capa_fx, _centro(c), color, 35.0, 4.0, 0.48)


func _saltar(desde: Vector2i, hasta: Vector2i, color: Color) -> void:
	Fx.anillo(vista.capa_fx, _centro(desde), color, 30.0, 3.0, 0.4)
	Fx.anillo(vista.capa_fx, _centro(hasta), color, 36.0, 4.0, 0.5)
	Fx.estallido(vista.capa_fx, _centro(hasta), color, 8, 90.0)


func _transformar(c: Vector2i) -> void:
	var oro: Color = ESTADOS["de_oro"]
	Fx.anillo(vista.capa_fx, _centro(c), oro, 40.0, 5.0, 0.55)
	Fx.estallido(vista.capa_fx, _centro(c), oro, 16, 140.0)
	var s: Sprite2D = vista.sprite_en(c)
	if s != null:
		Fx.rebote(s)


func _estado(c: Vector2i, e: String) -> void:
	var color: Color = ESTADOS[e]
	match e:
		"congelada":
			Fx.destello(vista.capa_fx, Rect2(vista.origen(c), Vector2.ONE * TableroVista.LADO), Color(color, 0.7), 0.6)
			Fx.estallido(vista.capa_fx, _centro(c), Color.WHITE, 10, 70.0)
		"protegida", "inmune":
			Fx.anillo(vista.capa_fx, _centro(c), color, 30.0, 4.0, 0.45)
			Fx.anillo(vista.capa_fx, _centro(c), color, 44.0, 2.0, 0.6)
		_:
			Fx.estallido(vista.capa_fx, _centro(c), color, 12, 90.0)
			Fx.anillo(vista.capa_fx, _centro(c), color, 32.0, 3.0, 0.45)


func _curar(c: Vector2i) -> void:
	FxCura.crear(vista.capa_fx, Rect2(vista.origen(c), Vector2.ONE * TableroVista.LADO))


func _deshacer(c: Vector2i, color: Color) -> void:
	Fx.estallido(vista.capa_fx, _centro(c), color, 18, 150.0)
	Fx.destello(vista.capa_fx, Rect2(vista.origen(c), Vector2.ONE * TableroVista.LADO), Color(color, 0.5), 0.4)


# Una carta de efecto: onda desde el centro del tablero y laten las piezas
# de quien la usa.
func _onda(bando: String, color: Color) -> void:
	var lado: Vector2 = Vector2(combate.tablero.ancho, combate.tablero.alto) * TableroVista.LADO
	Fx.anillo(vista.capa_fx, lado / 2.0, color, lado.length() / 2.0, 8.0, 0.8)
	Fx.anillo(vista.capa_fx, lado / 2.0, Color(color, 0.6), lado.length() / 3.0, 4.0, 0.6)
	for c: Vector2i in combate.tablero.casillas_de(bando):
		if not vista.oculta(c):
			vista.latir(c)
