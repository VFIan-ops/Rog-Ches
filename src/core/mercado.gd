class_name Mercado
extends RefCounted

# =========================================================
#  EL MERCADO NEGRO de la tienda: abre al empezar algunos turnos tuyos (toca)
#  y dura DURA rondas. Mientras esta, ofrece UN trueque (Tienda.trueque): una
#  pieza a cambio de otras tuyas, no de oro.
#
#  - Entregas piezas iguales de una rareza menos: una sola si ya vale lo que
#    recibes; si no, PIEZAS_MAX, que entre todas tienen que llegar a
#    VALOR_MIN de lo que recibes.
#  - Puede dar las piezas que la tienda no vende nunca (los caballos
#    evolucionados y el arconte), ademas de las de tu equipo.
#  - Sale el trueque que menos oro cueste completar con lo que ya tienes. Pero
#    si puedes pagar el arconte (una reina, o dos epicas iguales de las que ya
#    tengas una), ARCONTE_PROB de las veces sale el.
#  - Se paga con piezas del inventario y, si faltan, con las del tablero, las
#    mas atrasadas primero. No cuentan como bajas.
#  - Cambiar el escaparate no lo toca.
# =========================================================

const PRIMERO := 4
const CADA := 6
const DURA := 4
const ARCONTE := "arconte"
const ARCONTE_PROB := 0.5
const PIEZAS_MAX := 2
const VALOR_MIN := 0.55
# Una salida para las comunes aunque tu equipo solo tenga piezas caras.
const SALIDA := "baby_alfil"


static func toca(turno: int) -> bool:
	return turno >= PRIMERO and (turno - PRIMERO) % CADA < DURA


# Los turnos tuyos que le quedan abierto, contando este (0 = cerrado).
static func quedan(turno: int) -> int:
	return DURA - (turno - PRIMERO) % CADA if toca(turno) else 0


# Al empezar el turno del jugador. true si acaba de abrir.
static func al_empezar_turno(c: Combate) -> bool:
	if not toca(c.turno.numero):
		c.tienda.trueque = {}
		c.tienda.mercado = false
		return false
	if c.tienda.mercado:
		return false
	var por_arconte: Dictionary = buscar_arconte(c)
	var toca_arconte: bool = not por_arconte.is_empty() and c.tienda.rng_eventos.randf() < ARCONTE_PROB
	c.tienda.trueque = por_arconte if toca_arconte else buscar(c)
	c.tienda.mercado = not c.tienda.trueque.is_empty()
	return c.tienda.mercado


# El trueque que se ofrece: {recibes, entregas, cuantas}; {} si no hay.
static func buscar(c: Combate) -> Dictionary:
	var tengo: Dictionary = piezas_propias(c)
	var equipo: Array[String] = _equipo(c.tienda)
	var pagos: Array[String] = equipo.duplicate()
	for id: String in tengo:
		if not id in pagos and Catalogo.pieza(id).en_tienda:
			pagos.append(id)
	var premios: Array[String] = equipo.duplicate()
	for id: String in Catalogo.todos("piezas"):
		if not id in premios and (id == SALIDA or not Catalogo.pieza(id).en_tienda):
			premios.append(id)
	var mejores: Array[Dictionary] = []
	var coste_mejor: int = 0
	for recibes: String in premios:
		for entregas: String in pagos:
			var n: int = cuantas(recibes, entregas)
			if n == 0:
				continue
			var existencias: int = int(tengo.get(entregas, 0))
			var faltan: int = maxi(n - existencias, 0)
			# no pide lo que no puedes conseguir
			if faltan > 0 and (not entregas in equipo or (existencias == 0 and Rareza.indice(Catalogo.pieza(entregas).rareza) > 0)):
				continue
			var coste: int = faltan * Catalogo.pieza(entregas).precio
			if mejores.is_empty() or coste < coste_mejor:
				mejores.clear()
				coste_mejor = coste
			if coste == coste_mejor:
				mejores.append({"recibes": recibes, "entregas": entregas, "cuantas": n})
	return {} if mejores.is_empty() else mejores[c.tienda.rng_eventos.randi_range(0, mejores.size() - 1)]


# El trueque por el arconte que menos te falta por completar; {} si no tienes
# nada con que pagarlo o lo que falta no sale en tu tienda.
static func buscar_arconte(c: Combate) -> Dictionary:
	var tengo: Dictionary = piezas_propias(c)
	var equipo: Array[String] = _equipo(c.tienda)
	var mejor: Dictionary = {}
	var faltan_mejor: int = PIEZAS_MAX
	for entregas: String in tengo:
		var n: int = cuantas(ARCONTE, entregas)
		var faltan: int = maxi(n - int(tengo[entregas]), 0)
		if n > 0 and faltan < faltan_mejor and (faltan == 0 or entregas in equipo):
			faltan_mejor = faltan
			mejor = {"recibes": ARCONTE, "entregas": entregas, "cuantas": n}
	return mejor


# Cuantas 'entregas' hay que dar por una 'recibes' (0 = ese trueque no vale).
static func cuantas(recibes: String, entregas: String) -> int:
	var r: PiezaDef = Catalogo.pieza(recibes)
	var e: PiezaDef = Catalogo.pieza(entregas)
	if recibes == ARCONTE and entregas == "reina":
		return 1   # la reina evoluciona en arconte
	if Rareza.indice(e.rareza) + 1 != Rareza.indice(r.rareza):
		return 0
	var n: int = 1 if e.precio >= r.precio else PIEZAS_MAX
	return n if n * e.precio >= r.precio * VALOR_MIN else 0


# tipo -> cuantas tiene el jugador entre el inventario y el tablero.
static func piezas_propias(c: Combate) -> Dictionary:
	var out: Dictionary = {}
	for id: String in c.economia.items(Bando.BLANCAS):
		out[id] = int(out.get(id, 0)) + 1
	for casilla: Vector2i in _en_tablero(c):
		var tipo: String = c.tablero.pieza_en(casilla).tipo
		out[tipo] = int(out.get(tipo, 0)) + 1
	return out


# Hace el trueque. Devuelve "" o por que no se puede.
static func cambiar(c: Combate) -> String:
	var t: Dictionary = c.tienda.trueque
	if t.is_empty():
		return "NO QUEDA NADA QUE CAMBIAR"
	var id: String = t["entregas"]
	var n: int = t["cuantas"]
	var inventario: Array = c.economia.items(Bando.BLANCAS)
	var en_tablero: Array[Vector2i] = _en_tablero(c, id)
	if inventario.count(id) + en_tablero.size() < n:
		return Reyes.tr_fmt("NECESITAS %d: ", n) + TranslationServer.translate(Catalogo.pieza(id).nombre).to_upper()
	if not id in inventario and not c.economia.hay_hueco(Bando.BLANCAS):
		return "INVENTARIO LLENO"
	for i: int in n:
		if id in inventario:
			inventario.erase(id)
		else:
			c.tablero.quitar(en_tablero.pop_front())
	c.tienda.trueque = {}
	c.economia.guardar(Bando.BLANCAS, t["recibes"])
	c.tienda.escaparate_cambiado.emit()
	c.estado_cambiado.emit()
	return ""


static func _equipo(td: Tienda) -> Array[String]:
	if not td.permitidas.is_empty():
		return td.permitidas
	var out: Array[String] = []
	for r: String in Rareza.ORDEN:
		out.append_array(Tienda.ofertables(r))
	return out


# Las del jugador (sin el rey ni los objetos), de la mas atrasada a la mas
# adelantada. 'tipo' "" = todas.
static func _en_tablero(c: Combate, tipo: String = "") -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for casilla: Vector2i in c.tablero.casillas_de(Bando.BLANCAS):
		var p: Pieza = c.tablero.pieza_en(casilla)
		if not p.es_rey() and not p.es_objeto() and (tipo == "" or p.tipo == tipo):
			out.append(casilla)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y or (a.y == b.y and a.x < b.x))
	return out
