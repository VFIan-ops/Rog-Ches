class_name Movimientos
extends RefCounted

# =========================================================
#  MOVIMIENTOS de las piezas base, sin nodos.
#  Reglas propias:
#  - El peon avanza UNA casilla, tambien en su primera jugada (el salto de dos
#    solo lo da la carta Peon Rapido). Sin captura al paso.
#  - Sin enroque.
#  - El rey rival NO se captura nunca (salvo Rex Moritur, que llega con los
#    gambits): las jugadas que caen sobre el se quitan.
#  - No se puede dejar al propio rey en jaque.
#  - Un peon corona al llegar al final de SU columna (ver corona_en).
#  IMPORTANTE: el patron de ataque de cada pieza tiene que ser el mismo que el
#  de movimiento, o el jaque se calcula mal (ojo con los reyes especiales).
# =========================================================

# Tipos que ya tienen movimiento aqui. La tienda solo ofrece estos hasta que
# lleguen las piezas especiales (fase 6).
const TIPOS: Array[String] = ["peon", "caballo", "alfil", "torre", "reina", "rey"]

const RECTAS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const DIAGONALES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const SALTOS_CABALLO: Array[Vector2i] = [
	Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, -1), Vector2i(1, -2),
	Vector2i(-1, -2), Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, 2),
]


# Casillas a las que puede ir la pieza de 'desde' cumpliendo todas las reglas.
static func legales(t: TableroEstado, desde: Vector2i) -> Array[Vector2i]:
	var p: Pieza = t.pieza_en(desde)
	if p == null:
		return []
	var out: Array[Vector2i] = []
	for m: Vector2i in pseudo(t, desde):
		var victima: Pieza = t.pieza_en(m)
		if victima != null and victima.es_rey():
			continue  # el rey rival no se captura
		if deja_rey_a_salvo(t, desde, m):
			out.append(m)
	return out


# Movimientos geometricos, sin mirar si dejan al rey en jaque.
static func pseudo(t: TableroEstado, desde: Vector2i) -> Array[Vector2i]:
	var p: Pieza = t.pieza_en(desde)
	if p == null:
		return []
	match p.tipo:
		"peon":
			return _peon(t, desde, p.bando)
		"caballo":
			return _saltos(t, desde, p.bando, SALTOS_CABALLO)
		"alfil":
			return _deslizar(t, desde, p.bando, DIAGONALES)
		"torre":
			return _deslizar(t, desde, p.bando, RECTAS)
		"reina":
			return _deslizar(t, desde, p.bando, RECTAS + DIAGONALES)
		"rey":
			return _saltos(t, desde, p.bando, RECTAS + DIAGONALES)
	push_warning("Movimientos: tipo sin movimiento todavia: %s" % p.tipo)
	return []


# ¿La pieza de 'desde' amenaza 'objetivo'? Para el jaque. El peon amenaza en
# diagonal aunque no haya nada que comer; por eso no vale reutilizar pseudo().
static func ataca(t: TableroEstado, desde: Vector2i, objetivo: Vector2i) -> bool:
	var p: Pieza = t.pieza_en(desde)
	if p == null:
		return false
	if p.tipo == "peon":
		var d: Vector2i = objetivo - desde
		return d.y == Bando.adelante(p.bando).y and absi(d.x) == 1
	# Para las demas, el ataque es su movimiento con una pieza rival en destino.
	# pseudo() ya incluye las capturas, y el objetivo siempre es una pieza
	# rival (el rey), asi que basta con mirar si esta en la lista.
	return objetivo in pseudo(t, desde)


static func casilla_amenazada(t: TableroEstado, c: Vector2i, por_bando: String) -> bool:
	for desde: Vector2i in t.casillas_de(por_bando):
		if ataca(t, desde, c):
			return true
	return false


static func en_jaque(t: TableroEstado, bando: String) -> bool:
	var rey: Vector2i = t.rey_de(bando)
	if rey == Vector2i(-1, -1):
		return false
	return casilla_amenazada(t, rey, Bando.contrario(bando))


static func deja_rey_a_salvo(t: TableroEstado, desde: Vector2i, hasta: Vector2i) -> bool:
	var bando: String = t.pieza_en(desde).bando
	var sim: TableroEstado = t.copiar()
	sim.mover(desde, hasta)
	return not en_jaque(sim, bando)


# ¿Le queda alguna jugada legal a ese bando? Con 'filtro' (Callable que recibe
# el tipo y devuelve bool) se miran solo algunas piezas: la infanteria.
static func tiene_jugada(t: TableroEstado, bando: String, filtro: Callable = Callable()) -> bool:
	for desde: Vector2i in t.casillas_de(bando):
		if filtro.is_valid() and not bool(filtro.call(t.pieza_en(desde).tipo)):
			continue
		if not legales(t, desde).is_empty():
			return true
	return false


# Un peon corona al llegar al final de SU columna: cuando la casilla de
# delante ya no existe. En un tablero cuadrado es la ultima fila de siempre;
# con otras formas (un octogono, por ejemplo) las columnas de las esquinas
# son mas cortas y coronan antes.
static func corona_en(t: TableroEstado, bando: String, c: Vector2i) -> bool:
	return t.dentro(c) and not t.dentro(c + Bando.adelante(bando))


# ---------------------------------------------------------------- piezas

static func _puede_pisar(t: TableroEstado, c: Vector2i, bando: String) -> bool:
	if not t.transitable(c):
		return false
	var p: Pieza = t.pieza_en(c)
	return p == null or p.bando != bando


static func _saltos(t: TableroEstado, desde: Vector2i, bando: String, saltos: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for s: Vector2i in saltos:
		if _puede_pisar(t, desde + s, bando):
			out.append(desde + s)
	return out


static func _deslizar(t: TableroEstado, desde: Vector2i, bando: String, dirs: Array[Vector2i], max_pasos: int = 99) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in dirs:
		var c: Vector2i = desde + d
		var pasos: int = 0
		while pasos < max_pasos and t.transitable(c):
			var p: Pieza = t.pieza_en(c)
			if p == null:
				out.append(c)
			else:
				if p.bando != bando:
					out.append(c)
				break
			c += d
			pasos += 1
	return out


static func _peon(t: TableroEstado, desde: Vector2i, bando: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var fwd: Vector2i = Bando.adelante(bando)
	if t.transitable(desde + fwd) and not t.hay_pieza(desde + fwd):
		out.append(desde + fwd)
	for lado: int in [-1, 1]:
		var c: Vector2i = desde + fwd + Vector2i(lado, 0)
		if not t.transitable(c):
			continue
		var p: Pieza = t.pieza_en(c)
		if p != null and p.bando != bando:
			out.append(c)
	return out
