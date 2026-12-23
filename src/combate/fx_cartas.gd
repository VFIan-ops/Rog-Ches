class_name FxCartas
extends Node

signal sorteo_lanzado(duracion: float)

# =========================================================
#  LO QUE SE VE AL USAR UNA CARTA (la tuya o la del rival). Antes de que
#  haga su efecto (Combate.carta_por_usar) se apunta como esta cada pieza;
#  después (carta_usada) se compara y el motivo de la carta sigue los
#  cambios. Los sorteos esperan al resultado antes de mostrarlos. Si no cambia
#  ninguna pieza, el motivo se dibuja sobre el rey o las unidades que
#  reciben la habilidad. Lo escondido por la niebla no se enseña.
# =========================================================

const Ascenso := preload("res://src/combate/fx_ascenso.gd")
const Hechizo := preload("res://src/combate/fx_hechizo.gd")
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
var _oro_antes: int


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
		fx.rotulo_en(Vector2(centro.x - fx.position.x, -61.0 if casilla.y > 0 else 64.0))
	_sorteo = fx
	vista.capa_fx.add_child(fx, true)
	if id == "pocion_extrana":
		vista.retrasar_cambios(casilla, fx.tiempo_hasta_revelar())
	if id == "fallo_critico":
		vista.retrasar_explosiones(fx.tiempo_hasta_revelar())
	sorteo_lanzado.emit(fx.tiempo_restante())


func _al_ir_a_usar(bando: String, _id: String, objetivos: Array[Vector2i]) -> void:
	_oro_antes = combate.economia.oro[bando]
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
	var despues: Dictionary = _foto()
	var cambios: Dictionary[Vector2i, Vector2i] = {}
	var paso: int = 0
	for p: Pieza in despues:
		var d: Dictionary = despues[p]
		var c: Vector2i = d["casilla"]
		if vista.oculta(c):
			continue
		var hechos: Array[Callable] = _cambios(p, d, color)
		if not hechos.is_empty():
			cambios[c] = _antes[p]["casilla"] if _antes.has(p) else c
			var demora: float = revelar + paso * CASCADA
			if id == "refuerzos_inesperados" and not _antes.has(p):
				_recibir_refuerzo(c, demora)
			if con_sorteo or id in ["evolucion", "impulso_tactico"]:
				_luego(demora, hechos)
			paso += 1
	for p: Pieza in _antes:
		if not despues.has(p):
			var c2: Vector2i = _antes[p]["casilla"]
			if not vista.oculta(c2):
				cambios[c2] = c2
				if con_sorteo:
					_luego(revelar + paso * CASCADA, [_deshacer.bind(c2, color)])
				paso += 1
	if id == "impulso_tactico":
		var indicadas := false
		for q: Vector2i in combate.tablero.casillas_de(bando):
			if not vista.oculta(q) and not combate.jugadas(q).is_empty():
				indicadas = true
				var flechas := Ascenso.new()
				vista.capa_fx.add_child(flechas)
				flechas.iniciar(_centro(q), true, Bando.adelante(bando).y)
		if not indicadas:
			_representar(bando, id, cambios)
	elif id == "fallo_critico":
		_luego(revelar, [_representar.bind(bando, id, cambios)])
	elif not con_sorteo and id != "evolucion":
		_representar(bando, id, cambios)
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
	var corona := Ascenso.new()
	vista.capa_fx.add_child(corona)
	corona.iniciar(_centro(c), false)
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


# Los cambios reales tienen prioridad sobre la selección. Los efectos de
# duración se anuncian al recibirlos, sin anticipar bajas ni premios futuros.
func _representar(bando: String, id: String, cambios: Dictionary[Vector2i, Vector2i]) -> void:
	var tablero := combate.tablero
	var rival := Bando.contrario(bando)
	var ficha: Array = Hechizo.Motivos.CARTAS[id]
	var destino: String = ficha[2]
	var sitios: Array[Vector2i] = []
	match destino:
		"cambio":
			sitios.assign(cambios.keys())
			if id == "contagio" and sitios.is_empty():
				for q: Vector2i in tablero.casillas_de(rival):
					if tablero.pieza_en(q).veneno > 0:
						sitios.append(q)
			if sitios.is_empty():
				sitios.assign(_objetivos)
		"propio":
			sitios.append(tablero.rey_de(bando))
		"rival":
			sitios.append(tablero.rey_de(rival))
		"ambos":
			sitios.append(tablero.rey_de(bando))
			sitios.append(tablero.rey_de(rival))
		"ultima":
			var ultima: Pieza = combate.ultima_movida.get(rival)
			if ultima != null:
				sitios.append(tablero.casilla_de(ultima))
		"fila":
			if not _objetivos.is_empty():
				for x: int in tablero.ancho:
					sitios.append(Vector2i(x, _objetivos[0].y))
		_:
			for q: Vector2i in tablero.casillas_de(bando):
				var p := tablero.pieza_en(q)
				if p.es_objeto():
					continue
				if destino == "aliados" or destino == p.tipo \
						or (id == "rosas_con_espinas" and p.tipo == "arana" and combate.mejorada(bando, id)) \
						or (destino == "caballos" and Turno.es_caballo(p.tipo)) \
						or (destino == "comun" and Turno.es_comun(p.tipo)):
					sitios.append(q)
	if sitios.is_empty():
		sitios.append(tablero.rey_de(rival if id == "fallo_critico" else bando))
	var diferencia: int = combate.economia.oro[bando] - _oro_antes
	var paso := 0
	for q: Vector2i in sitios:
		if not tablero.dentro(q) or vista.oculta(q):
			continue
		# La cruz partida de Vulnus ya avisa de que la herida persiste.
		var pieza := tablero.pieza_en(q)
		if id.begins_with("cura") and pieza != null and pieza.sangra and tablero.tiene_gambit(rival, "vulnus"):
			continue
		var desde: Vector2i = cambios.get(q, q)
		if id == "tiron_de_cadena" and not _objetivos.is_empty():
			desde = _objetivos[0]
		if vista.oculta(desde):
			desde = q
		var efecto := Hechizo.new()
		vista.capa_fx.add_child(efecto)
		var motivo := id
		if id == "contagio" and tablero.pieza_en(q).sangra:
			motivo = "sangria"
		elif id == "fallo_critico" and cambios.is_empty():
			motivo = "prioridad_alterada"
		elif id == "inversion_dudosa" and bando == Bando.BLANCAS:
			var tipo: String = combate.economia.items(bando).back()
			efecto.premio = TableroVista.textura_de(Pieza.new(tipo, bando))
		elif id == "broche_del_constructor":
			efecto.rotulo = "-%d" % Cartas.rebaja_broche(combate, bando)
		elif Cartas.DESCUENTOS.has(id):
			efecto.rotulo = "-%d%%" % roundi(Cartas.DESCUENTOS[id] * 100)
		efecto.iniciar(motivo, _centro(q), _centro(desde), Bando.adelante(bando).y,
			diferencia if paso == 0 else 0, sitios.size() > 2, minf(paso * 0.045, 0.33))
		paso += 1
