class_name IARival
extends RefCounted

# =========================================================
#  LA IA DEL RIVAL (las negras). Sin nodos ni esperas: decide sobre un
#  Combate y la escena pone las pausas para que se vea.
#
#  Un turno suyo, en orden: comprar() -> desplegar() -> elegir_jugada()
#  hasta que se le acaben los movimientos.
#
#  Todavia sin cartas ni rasgos. Como piensa:
#  - Dificultad: FACIL juega al azar; NORMAL mira el cambio en la casilla
#    de destino; DIFICIL mira la mejor captura que te deja (2 jugadas).
#  - Puntuacion de jugada: lo que come x5, menos el riesgo, mas lo que
#    amenaza x2.5, +25 por dar jaque, avanzar, acercarse a tu rey, no
#    emparedar a su rey, huir de la tormenta y el terreno
#    (Terreno.valor_ia: el oro atrae, el pantano y el volcan asustan, y
#    mira donde acaba al resbalar o cruzar un portal). Mas un poco de azar.
#  - Con niebla solo ve lo que ve su bando (Terreno.vista).
#  - Dos reglas antes de puntuar: dejarle sitio al rey cuando va justo y
#    sacar al rey de la tormenta.
#  - Compra la mejor pieza que pueda pagar de SU tienda (3 huecos, como la
#    tuya) o ahorra si ve algo bueno a pocos turnos.
#  - Despliega mirando al frente y nunca en la ultima salida de su rey.
#  - Si una jugada da mate, la juega.
# =========================================================

enum Dificultad { FACIL, NORMAL, DIFICIL }

# Oro inicial / por turno segun la dificultad.
const ECONOMIA := {
	Dificultad.FACIL: [10, 10],
	Dificultad.NORMAL: [14, 14],
	Dificultad.DIFICIL: [15, 18],
}

const MATE := 1000.0
const REY_COMIBLE := 40.0   # valor del rey rival cuando lleva Rex Moritur
const TABLERO_LLENO := 8    # piezas a partir de las que sube el liston de compra
const LLENO_EXIGE := 4

var dificultad: Dificultad = Dificultad.NORMAL
var bando: String = Bando.NEGRAS
var tienda: Tienda
var rng := RandomNumberGenerator.new()


func _init(p_dificultad: Dificultad = Dificultad.NORMAL, semilla: int = -1) -> void:
	dificultad = p_dificultad
	if semilla >= 0:
		rng.seed = semilla
	else:
		rng.randomize()
	tienda = Tienda.new(rng.randi())


# Pone su oro segun la dificultad. Llamar antes de Combate.empezar().
func preparar(c: Combate) -> void:
	var eco: Array = ECONOMIA[dificultad]
	c.economia.oro[bando] = int(eco[0])
	c.economia.ingreso[bando] = int(eco[1])
	c.tienda_rival = tienda   # sus rebajas de cartas caen en su tienda


# El turno entero de una vez (pruebas y partidas simuladas). La escena hace
# lo mismo paso a paso, con pausas.
func jugar_turno(c: Combate) -> void:
	comprar(c)
	comprar_sobre(c)
	desplegar(c)
	usar_cartas(c)
	var tope: int = 20
	while not c.acabado and c.turno.bando == bando and tope > 0:
		tope -= 1
		var j: Array = elegir_jugada(c)
		if j.is_empty() or not hacer(c, j):
			if c.cadena != Vector2i(-1, -1):
				c.terminar_cadena()
			else:
				c.terminar_turno()
			return


# Hace lo que devuelve elegir_jugada: [desde, hasta] (mover),
# [desde, objetivo, accion] (ejecutar / encadenar) o
# [marionetista, objetivo, "hilos", destino].
static func hacer(c: Combate, j: Array) -> bool:
	if j.size() == 2:
		return c.jugar(j[0], j[1])
	if j[2] == Habilidades.HILOS:
		return c.usar_hilos(j[0], j[1], j[3])
	return c.hacer_accion(j[0], j[1])


# ------------------------------------------------------------ cartas

# Ganas de comprar un sobre cuando le sobra oro, segun dificultad.
const GANAS_SOBRE := {
	Dificultad.FACIL: 0.25,
	Dificultad.NORMAL: 0.5,
	Dificultad.DIFICIL: 0.7,
}
const RESERVA_SOBRE := 10   # oro que quiere seguir teniendo tras el sobre


# Compra como mucho un sobre si tiene hueco de carta y le sobra oro.
# Devuelve las cartas que le han salido.
func comprar_sobre(c: Combate) -> Array[String]:
	var eco: Economia = c.economia
	_vaciar_bandeja(eco)
	if c.acabado or not eco.hay_hueco_carta(bando) or rng.randf() > float(GANAS_SOBRE[dificultad]):
		return []
	for i: int in Tienda.HUECOS_SOBRE:
		if tienda.sobres[i] != "" and int(eco.oro[bando]) - tienda.precio_sobre(i) >= RESERVA_SOBRE:
			return c.comprar_sobre(i)
	return []


# Su bandeja: guarda las que caben y vende las demas.
func _vaciar_bandeja(eco: Economia) -> void:
	while not (eco.bandeja[bando] as Array).is_empty() and eco.sacar_de_bandeja(bando, 0):
		pass
	if not (eco.bandeja[bando] as Array).is_empty():
		eco.vender_bandeja(bando)


# Usa las cartas que puede (hasta el tope del turno), una tras otra
# (elegir_carta). Devuelve cuantas uso.
func usar_cartas(c: Combate) -> int:
	var usadas: int = 0
	var desde: int = 0
	while true:
		var e: Array = elegir_carta(c, desde)
		if e.is_empty():
			break
		if c.usar_carta(e[0], e[1], e[2]):
			usadas += 1   # la carta sale de la lista: el indice no avanza
			desde = e[0]
		else:
			desde = e[0] + 1
	return usadas


# La proxima carta que usaria, mirando desde el hueco 'desde': [hueco,
# objetivo, objetivo2], o [] si ninguna. No usa las de azar o de tienda, que
# no sabe aprovechar. Si pide objetivo, la pieza que mas vale: la rival para
# danar, la propia para mejorar. La escena la ensena antes de usarla.
func elegir_carta(c: Combate, desde: int = 0) -> Array:
	var i: int = desde
	while i < c.economia.cartas[bando].size():
		if c.acabado or c.turno.bando != bando:
			break
		var id: String = String(c.economia.cartas[bando][i])
		if id in Cartas.IA_EVITA or c.puede_usar_carta(i) != "":
			i += 1
			continue
		var objetivo := Vector2i(-1, -1)
		var objetivo2 := Vector2i(-1, -1)
		if Cartas.pide(c, bando, id) != "":
			objetivo = _elegir(c, bando, c.objetivos_carta(i), id in Cartas.IA_BARATA)
			if objetivo != Vector2i(-1, -1) and id in Cartas.SEGUNDO:
				var segundas: Array[Vector2i] = c.objetivos_carta2(i, objetivo)
				# la rival, la que mas vale; la suya, la que menos
				var suya: bool = not segundas.is_empty() and c.tablero.hay_pieza(segundas[0]) \
					and c.tablero.pieza_en(segundas[0]).bando == bando
				objetivo2 = _elegir(c, bando, segundas, suya)
				if objetivo2 == Vector2i(-1, -1):
					objetivo = objetivo2
			if objetivo == Vector2i(-1, -1):
				i += 1
				continue
		return [i, objetivo, objetivo2]
	return []


# Casilla para una carta: la pieza que mas vale (o la que menos, si
# 'barata'); en una casilla vacia (Totem, Fuente), la que tiene mas piezas
# suyas al lado.
func _elegir(c: Combate, b: String, casillas: Array[Vector2i], barata: bool) -> Vector2i:
	var mejor := Vector2i(-1, -1)
	var mejor_v: float = -INF
	for casilla: Vector2i in casillas:
		var p: Pieza = c.tablero.pieza_en(casilla)
		var v: float
		if p == null:
			v = 0.0
			for d: Vector2i in Movimientos.OCHO:
				var o: Pieza = c.tablero.pieza_en(casilla + d)
				if o != null and o.bando == b and not o.es_rey():
					v += 1.0
		else:
			v = valor(p.tipo) * (-1.0 if barata else 1.0)
		if v > mejor_v:
			mejor_v = v
			mejor = casilla
	return mejor


# ------------------------------------------------------------ comprar

static func valor(tipo: String) -> float:
	if tipo == "rey":
		return 0.0
	var d: PiezaDef = Catalogo.pieza(tipo)
	return float(d.valor) if d != null else 2.0


# Renueva su escaparate y compra como mucho una pieza. Devuelve el id
# comprado o "".
func comprar(c: Combate) -> String:
	tienda.tirar(c.turno.numero)
	return _comprar_del_escaparate(c)


func _comprar_del_escaparate(c: Combate) -> String:
	var eco: Economia = c.economia
	if not eco.hay_hueco(bando):
		return ""
	var mejor: int = -1
	var mejor_v: float = -1.0
	for i: int in Tienda.HUECOS:
		if tienda.huecos[i] == "" or tienda.precio(i) > int(eco.oro[bando]):
			continue
		var v: float = valor(tienda.huecos[i])
		if v > mejor_v:
			mejor_v = v
			mejor = i
	if mejor < 0:
		return ""
	var id: String = tienda.huecos[mejor]
	if _ahorra(c, id):
		return ""
	return id if tienda.comprar(mejor, eco, bando) else ""


# ¿Mejor guardar el oro? Solo si ya tiene algo de ejercito, lo que puede
# pagar no pasa el liston y en el escaparate hay algo bueno a pocos turnos.
func _ahorra(c: Combate, id: String) -> bool:
	if dificultad == Dificultad.FACIL:
		return false
	var liston: float = 6.0
	var vista: int = 3
	var ganas: float = 0.6
	if dificultad == Dificultad.DIFICIL:
		liston = 8.0
		vista = 4
		ganas = 0.85
	var propias: int = c.tablero.casillas_de(bando).size() - 1 + c.economia.items(bando).size()
	if propias < 3:
		return false
	var lleno: bool = propias >= TABLERO_LLENO
	if lleno:
		liston += LLENO_EXIGE
	if valor(id) > liston:
		return false
	if lleno:
		return true
	var oro: int = c.economia.oro[bando]
	var alcance: int = oro + int(c.economia.ingreso[bando]) * vista
	for i: int in Tienda.HUECOS:
		var otro: String = tienda.huecos[i]
		if otro == "":
			continue
		var p: int = tienda.precio(i)
		if p > oro and p <= alcance and valor(otro) >= liston + 2.0:
			return rng.randf() < ganas
	return false


# ------------------------------------------------------------ desplegar

# Despliega lo que pueda, la pieza mas valiosa primero. Devuelve cuantas.
func desplegar(c: Combate) -> int:
	var puestas: int = 0
	while not c.acabado and c.economia.puede_desplegar_mas(bando):
		var mejor_i: int = -1
		var mejor_c := Vector2i(-1, -1)
		var mejor_v: float = -1.0
		var inv: Array = c.economia.items(bando)
		for i: int in inv.size():
			var casilla: Vector2i = casilla_despliegue(c, i)
			if casilla == Vector2i(-1, -1):
				continue
			var v: float = valor(String(inv[i]))
			if v > mejor_v:
				mejor_v = v
				mejor_i = i
				mejor_c = casilla
		if mejor_i < 0 or not c.desplegar(mejor_i, mejor_c):
			break
		puestas += 1
	return puestas


func casilla_despliegue(c: Combate, indice: int) -> Vector2i:
	var sitios: Array[Vector2i] = c.casillas_despliegue(indice)
	if sitios.is_empty():
		return Vector2i(-1, -1)
	var t: TableroEstado = c.tablero
	var rey: Vector2i = t.rey_de(bando)
	# Esas casillas son tambien las salidas del rey: ocupar la ultima es
	# regalar el mate. Mejor guardarse la pieza.
	if sitios.size() < 2 and huecos_junto_al_rey(t, bando) > 0:
		return Vector2i(-1, -1)
	var urg: float = urgencia_tormenta(c)
	var mejor := Vector2i(-1, -1)
	var mejor_s: float = -INF
	for s: Vector2i in sitios:
		var p: float = rng.randf() * 0.8
		p += float(s.y - rey.y) * float(Bando.adelante(bando).y) * 1.5   # mirando al frente
		p += float(Tormenta.anillo_de(t, s)) * 3.0 * urg
		if p > mejor_s:
			mejor_s = p
			mejor = s
	return mejor


# ------------------------------------------------------------ mover

# Lo elegido (ver hacer()), o [] si no puede hacer nada.
func elegir_jugada(c: Combate) -> Array:
	var todas: Array = []
	var acciones: Array = []
	for desde: Vector2i in c.tablero.casillas_de(bando):
		for hasta: Vector2i in c.jugadas(desde):
			todas.append([desde, hasta])
		var acc: Dictionary = c.acciones(desde)
		for objetivo: Vector2i in acc:
			if acc[objetivo] == Habilidades.HILOS:
				for destino: Vector2i in c.destinos_hilos(desde, objetivo):
					acciones.append([desde, objetivo, Habilidades.HILOS, destino])
			else:
				acciones.append([desde, objetivo, acc[objetivo]])
	if todas.is_empty() and acciones.is_empty():
		return []
	if not todas.is_empty():
		todas = _dejar_sitio_al_rey(c.tablero, todas)
		var huida: Array = _salvar_rey(c, todas)
		if not huida.is_empty():
			return huida
	todas.append_array(acciones)
	if dificultad == Dificultad.FACIL:
		return todas[rng.randi_range(0, todas.size() - 1)]
	var mejor: Array = todas[0]
	var mejor_s: float = -INF
	# Con niebla puntua sobre lo que ve: el tablero de verdad se aparta un
	# momento (puntuar solo lee y simula sobre copias).
	var real: TableroEstado = c.tablero
	if not real.niebla.is_empty():
		c.tablero = Terreno.vista(real, bando)
	for j: Array in todas:
		var s: float = puntuar(c, j[0], j[1]) if j.size() == 2 else puntuar_accion(c, j)
		if s > mejor_s:
			mejor_s = s
			mejor = j
	c.tablero = real
	return mejor


# Ejecutar, el golpe y el disparo son comer sin moverse; encadenar vale como
# amenazar (y es lo unico que hace un grillete sin presa); los hilos, solo si
# se comen a una suya.
func puntuar_accion(c: Combate, j: Array) -> float:
	var t: TableroEstado = c.tablero
	var v: Pieza = t.pieza_en(j[1])
	if v == null:
		return -INF   # tapada por la niebla: no sabe que esta ahi
	var s: float = rng.randf() * 2.0
	match j[2]:
		Habilidades.EJECUTAR, Reyes.GOLPE, Reyes.DISPARO:
			return s + valor(v.tipo) * 5.0
		Habilidades.ENCADENAR:
			return s + valor(v.tipo) * 2.5 + 3.0
		Habilidades.HILOS:
			var comida: Pieza = t.pieza_en(j[3])
			if comida == null:
				return -INF
			return s + valor(comida.tipo) * 5.0
	return -INF


func puntuar(c: Combate, desde: Vector2i, hasta: Vector2i) -> float:
	var t: TableroEstado = c.tablero
	var p: Pieza = t.pieza_en(desde)
	var es_rey: bool = p.es_rey()
	var mi_val: float = valor(p.tipo)
	var victima: Pieza = t.pieza_en(Movimientos.casilla_comida(t, desde, hasta))
	var comida: float = valor(victima.tipo) if victima != null else 0.0
	if victima != null and victima.es_rey():
		comida = REY_COMIBLE   # Rex Moritur: su rey se puede comer
	var rival: String = Bando.contrario(bando)

	var sim: TableroEstado = t.copiar()
	Movimientos.aplicar(sim, desde, hasta)
	var corona: bool = p.tipo == "peon" and Movimientos.corona_en(sim, bando, hasta)
	if corona:
		sim.pieza_en(hasta).tipo = String(c.corona_a[bando])
		mi_val = valor(String(c.corona_a[bando]))

	var jaque: bool = Movimientos.en_jaque(sim, rival)
	if jaque and not Movimientos.tiene_jugada(sim, rival):
		return MATE

	var score: float = comida * 5.0
	if corona:
		score += (mi_val - valor("peon")) * 5.0

	# Riesgo
	var riesgo: float = 0.0
	if dificultad == Dificultad.DIFICIL:
		riesgo = mejor_captura_de(sim, rival) * 5.0
	else:
		var atacada: bool = Movimientos.casilla_amenazada(sim, hasta, rival)
		if atacada:
			if not protegida(sim, hasta, bando):
				riesgo = mi_val * 4.5
			else:
				riesgo = maxf(0.0, mi_val - comida) * 2.5
	score -= riesgo
	score += Terreno.valor_ia(t, desde, hasta, mi_val)

	# Amenazar: lo mejor que apunta desde ahi (si esta defendido, vale el cambio)
	var amenaza: float = 0.0
	if not es_rey:
		for destino: Vector2i in Movimientos.pseudo(sim, hasta):
			var objetivo: Vector2i = Movimientos.casilla_comida(sim, hasta, destino)
			var o: Pieza = sim.pieza_en(objetivo)
			if o == null or o.bando != rival or o.es_rey():
				continue
			var v: float = valor(o.tipo)
			if protegida(sim, objetivo, rival):
				v -= mi_val
			amenaza = maxf(amenaza, v)
	score += amenaza * 2.5
	if jaque:
		score += 25.0

	if not es_rey:
		# avanzar
		score += float(hasta.y - desde.y) * float(Bando.adelante(bando).y) * 0.5
		# acercarse a tu rey
		var rey_rival: Vector2i = t.rey_de(rival)
		if rey_rival != Vector2i(-1, -1):
			var dist: int = absi(hasta.x - rey_rival.x) + absi(hasta.y - rey_rival.y)
			score += float(14 - dist) * 0.35
		# no emparedar a su rey: con pocas salidas, apartarse puntua y meterse resta
		var rey: Vector2i = t.rey_de(bando)
		if rey != Vector2i(-1, -1):
			var sale: bool = vecinas(desde, rey) and not vecinas(hasta, rey)
			var entra: bool = vecinas(hasta, rey) and not vecinas(desde, rey)
			if sale or entra:
				var apuro: float = clampf(float(5 - huecos_junto_al_rey(t, bando)) / 5.0, 0.0, 1.0)
				score += (22.0 if sale else -22.0) * apuro

	# La tormenta, con tiempo: hacia dentro vale mas cuanto mas vale la pieza
	var urg: float = urgencia_tormenta(c)
	if urg > 0.0:
		var r_desde: int = Tormenta.anillo_de(t, desde)
		var r_hasta: int = Tormenta.anillo_de(t, hasta)
		var cuanto: float = 20.0 if es_rey else mi_val * 1.2
		score += float(r_hasta - r_desde) * cuanto * urg
	if c.tormenta.activa:
		var sig: int = c.tormenta.siguiente_anillo
		var de_condenada: bool = Tormenta.anillo_de(t, desde) == sig
		var a_condenada: bool = Tormenta.anillo_de(t, hasta) == sig
		if de_condenada != a_condenada:
			var peso: float = 60.0 if es_rey else mi_val * 2.0
			score += peso if de_condenada else -peso

	return score + rng.randf() * 2.0


# Lo mejor que puede comer 'quien' en ese tablero, neto: si la casilla la
# defiende el otro, se resta la pieza con la que come.
static func mejor_captura_de(t: TableroEstado, quien: String) -> float:
	var otro: String = Bando.contrario(quien)
	var mejor: float = 0.0
	for desde: Vector2i in t.casillas_de(quien):
		var atacante: float = valor(t.pieza_en(desde).tipo)
		for hasta: Vector2i in Movimientos.pseudo(t, desde):
			var c: Vector2i = Movimientos.casilla_comida(t, desde, hasta)
			var v: Pieza = t.pieza_en(c)
			if v == null or v.bando != otro or v.es_rey():
				continue
			var neto: float = valor(v.tipo)
			if neto <= mejor:
				continue
			if protegida(t, c, otro):
				neto -= atacante
			mejor = maxf(mejor, neto)
	return mejor


# ¿Alguna pieza de 'bando_def' cubre la casilla c (ocupada por una suya)?
static func protegida(t: TableroEstado, c: Vector2i, bando_def: String) -> bool:
	return Movimientos.casilla_amenazada(t, c, bando_def)


static func vecinas(a: Vector2i, b: Vector2i) -> bool:
	return a != b and absi(a.x - b.x) <= 1 and absi(a.y - b.y) <= 1


# Salidas del rey: casillas vecinas vacias, pisables y no amenazadas.
static func huecos_junto_al_rey(t: TableroEstado, b: String) -> int:
	var rey: Vector2i = t.rey_de(b)
	if rey == Vector2i(-1, -1):
		return 0
	var n: int = 0
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			var c: Vector2i = rey + Vector2i(dx, dy)
			if (dx == 0 and dy == 0) or not t.transitable(c) or t.hay_pieza(c):
				continue
			if Movimientos.casilla_amenazada(t, c, Bando.contrario(b)):
				continue
			n += 1
	return n


# 0 lejos de la tormenta, sube hasta 1 en las 6 rondas antes de que empiece.
static func urgencia_tormenta(c: Combate) -> float:
	if c.tormenta.activa:
		return 1.0
	var falta: int = c.tormenta.ronda_inicio - c.turno.numero
	return clampf(float(6 - falta) / 6.0, 0.0, 1.0)


# Con dos salidas o menos, nadie que no sea el rey ocupa una. Si eso deja
# sin jugadas, se devuelven todas: mejor una mala que quedarse quieto.
func _dejar_sitio_al_rey(t: TableroEstado, todas: Array) -> Array:
	var rey: Vector2i = t.rey_de(bando)
	if rey == Vector2i(-1, -1) or huecos_junto_al_rey(t, bando) > 2:
		return todas
	var out: Array = []
	for j: Array in todas:
		if j[0] != rey and vecinas(j[1], rey) and not vecinas(j[0], rey):
			continue
		out.append(j)
	return out if not out.is_empty() else todas


# La tormenta va a por el anillo del rey (o esta a un anillo): primero el
# rey hacia dentro; si no puede, se aparta la pieza que le tapa la salida.
func _salvar_rey(c: Combate, todas: Array) -> Array:
	var t: TableroEstado = c.tablero
	var rey: Vector2i = t.rey_de(bando)
	if rey == Vector2i(-1, -1) or urgencia_tormenta(c) <= 0.0:
		return []
	var r_rey: int = Tormenta.anillo_de(t, rey)
	var peligro: bool
	if c.tormenta.activa:
		peligro = r_rey <= c.tormenta.siguiente_anillo + 1
	else:
		peligro = r_rey <= 1
	if not peligro:
		return []
	var mejor: Array = []
	var mejor_r: int = r_rey
	for j: Array in todas:
		if j[0] != rey:
			continue
		var r: int = Tormenta.anillo_de(t, j[1])
		if r > mejor_r:
			mejor_r = r
			mejor = j
	if not mejor.is_empty():
		return mejor
	var mejor_hueco: int = r_rey
	for j: Array in todas:
		if j[0] == rey or not vecinas(j[0], rey):
			continue
		var r_f: int = Tormenta.anillo_de(t, j[0])
		if r_f <= mejor_hueco or Tormenta.anillo_de(t, j[1]) < r_f:
			continue
		mejor_hueco = r_f
		mejor = j
	return mejor
