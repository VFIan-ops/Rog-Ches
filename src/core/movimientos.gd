class_name Movimientos
extends RefCounted

# =========================================================
#  MOVIMIENTOS de todas las piezas, sin nodos.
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

# Tipos que ya se pueden jugar. La tienda solo ofrece estos.
const TIPOS: Array[String] = [
	"grillete",
	"peon", "caballo", "alfil", "torre", "reina", "rey",
	"peon_chino", "asesino", "abanderado", "lobo", "baby_alfil", "bruja",
	"torre_ornamentada", "arana", "rosa_de_los_vientos", "emperador",
	"torre_bastion", "marionetista", "pegaso", "arconte",
	"caballo_guerrero", "caballo_arquero", "caballo_alfil", "caballo_torre",
]

# Las que se giran junto a una rosa de los vientos (de cualquier bando): lo
# recto pasa a diagonal y al reves.
const ROSA_GIRA: Array[String] = [
	"alfil", "emperador", "torre", "torre_bastion", "baby_alfil",
	"caballo_torre", "caballo_alfil", "peon", "asesino", "arana", "pegaso",
	"torre_ornamentada",
]

const RECTAS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const DIAGONALES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const OCHO: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]
const SALTOS_CABALLO: Array[Vector2i] = [
	Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, -1), Vector2i(1, -2),
	Vector2i(-1, -2), Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, 2),
]

# Salto largo de 3 y 1 (Mejora de Pegaso) y lo que gana la arana con
# Sentido Aracnido (2 en vertical y el largo de lado).
const SALTOS_CAMELLO: Array[Vector2i] = [
	Vector2i(1, 3), Vector2i(3, 1), Vector2i(3, -1), Vector2i(1, -3),
	Vector2i(-1, -3), Vector2i(-3, -1), Vector2i(-3, 1), Vector2i(-1, 3),
]
const SALTOS_ARACNIDO: Array[Vector2i] = [
	Vector2i(0, 2), Vector2i(0, -2),
	Vector2i(3, 1), Vector2i(3, -1), Vector2i(-3, 1), Vector2i(-3, -1),
]


# Casillas a las que puede ir la pieza de 'desde' cumpliendo todas las reglas.
static func legales(t: TableroEstado, desde: Vector2i) -> Array[Vector2i]:
	var p: Pieza = t.pieza_en(desde)
	if p == null:
		return []
	var out: Array[Vector2i] = []
	for m: Vector2i in pseudo(t, desde):
		var victima: Pieza = t.pieza_en(casilla_comida(t, desde, m))
		if victima != null and victima.es_rey() and not t.tiene_gambit(victima.bando, "rex_moritur"):
			continue  # el rey rival no se captura (salvo con Rex Moritur)
		if victima != null and intocable(t, casilla_comida(t, desde, m)):
			continue  # la protegida, tampoco
		if not t.vetadas.is_empty() and m in (t.vetadas.get(p.bando, []) as Array):
			continue  # Sacro, Tabula Possesum
		if victima != null and (t.activo(Bando.BLANCAS, "tregua") or t.activo(Bando.NEGRAS, "tregua")):
			continue  # Tregua: nadie captura
		if deja_rey_a_salvo(t, desde, m):
			out.append(m)
	return out


# Movimientos geometricos, sin mirar si dejan al rey en jaque. Con los
# efectos de cartas que cambian como se mueve: Peon Rapido,
# Regla Flexible, Campo Encantado.
static func pseudo(t: TableroEstado, desde: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = _pseudo_base(t, desde)
	if t.efectos.is_empty():
		return out
	var p: Pieza = t.pieza_en(desde)
	var b: String = p.bando
	if p.tipo == "peon" and t.activo(b, "peon_rapido"):
		var f: Vector2i = Bando.adelante(b)
		if desde + f in out and not t.hay_pieza(desde + f) and t.transitable(desde + f * 2) and not t.hay_pieza(desde + f * 2):
			out.append(desde + f * 2)
	if not p.es_rey() and t.activo(b, "regla_flexible"):
		out = _unir(out, _saltos(t, desde, b, OCHO))
	if t.activo(b, "pocion_de_velocidad") and not p.es_rey():
		# una casilla recta mas de lo que ya avanza hacia delante
		var fw: Vector2i = Bando.adelante(b)
		var pasos: int = 0
		while desde + fw * (pasos + 1) in out and not t.hay_pieza(desde + fw * (pasos + 1)):
			pasos += 1
		var extra: Vector2i = desde + fw * (pasos + 1)
		if not extra in out and _puede_pisar(t, extra, b):
			out.append(extra)
	if t.activo(Bando.contrario(b), "campo_encantado"):
		var rectas: Array[Vector2i] = []
		for m: Vector2i in out:
			if m.x == desde.x or m.y == desde.y:
				rectas.append(m)
		out = rectas
	return out


static func _pseudo_base(t: TableroEstado, desde: Vector2i) -> Array[Vector2i]:
	var p: Pieza = t.pieza_en(desde)
	if p == null:
		return []
	var b: String = p.bando
	if esta_girada(t, desde):
		return pseudo_girada(t, desde, p)
	match p.tipo:
		"peon":
			return _peon(t, desde, b)
		"caballo", "caballo_guerrero", "caballo_arquero":
			return _saltos(t, desde, b, SALTOS_CABALLO)
		"alfil", "emperador":
			if (p.tipo == "alfil" and (t.pasiva(b) == "alfiles_fantasma" or t.activo(b, "infiltracion_del_alfil"))) or _infiltra(t, b):
				return _fantasma(t, desde, b, DIAGONALES)
			return _deslizar(t, desde, b, DIAGONALES)
		"rey":
			return _rey(t, desde, b)
		"torre", "torre_bastion":
			return _deslizar(t, desde, b, RECTAS)
		"reina":
			return _deslizar(t, desde, b, OCHO)
		"bruja", "marionetista":
			return _saltos(t, desde, b, OCHO)
		"baby_alfil":
			return _fantasma(t, desde, b, DIAGONALES, 2) if _infiltra(t, b) else _deslizar(t, desde, b, DIAGONALES, 2)
		"rosa_de_los_vientos":
			return _deslizar(t, desde, b, OCHO, 2)
		"caballo_alfil":
			return _unir(_saltos(t, desde, b, SALTOS_CABALLO), _deslizar(t, desde, b, DIAGONALES))
		"caballo_torre":
			return _unir(_saltos(t, desde, b, SALTOS_CABALLO), _deslizar(t, desde, b, RECTAS))
		"torre_ornamentada":
			var f: Vector2i = Bando.adelante(b)
			return _unir(_deslizar(t, desde, b, [f]), _deslizar(t, desde, b, [Vector2i(1, 0), Vector2i(-1, 0), -f], 2))
		"pegaso":
			# la L y un vuelo de exactamente 2 en recto, por encima de lo que haya
			var vuelo: Array[Vector2i] = _unir(_saltos(t, desde, b, SALTOS_CABALLO), _saltos(t, desde, b, _por(RECTAS, 2)))
			if t.activo(b, "mejora_de_pegaso"):
				vuelo = _unir(vuelo, _saltos(t, desde, b, SALTOS_CAMELLO))   # Mejora de Pegaso
			return vuelo
		"arana":
			var tela: Array[Vector2i] = _unir(_saltos(t, desde, b, OCHO), _saltos(t, desde, b, _por(DIAGONALES, 2)))
			if t.activo(b, "sentido_aracnido"):
				tela = _unir(tela, _saltos(t, desde, b, SALTOS_ARACNIDO))   # Sentido Aracnido
			return tela
		"totem", "fuente":
			return []   # objetos de carta: no se mueven
		"arconte":
			return _arconte(t, desde, b)
		"lobo":
			var n: int = manada(t, b)
			# Lobo Alfa: anda 2 donde andaba 1 (deslizandose)
			var out: Array[Vector2i] = _deslizar(t, desde, b, OCHO if n >= 2 else RECTAS, 2) if p.alfa \
				else _saltos(t, desde, b, OCHO if n >= 2 else RECTAS)
			if n >= 4:
				out = _unir(out, _saltos(t, desde, b, _por(DIAGONALES, 2)))
			return out
		"asesino":
			# anda 1 en diagonal a vacia; come justo delante o justo detras
			var f2: Vector2i = Bando.adelante(b)
			return _unir(_a_vacias(t, desde, DIAGONALES), _solo_comer(t, desde, b, [f2, -f2]))
		"peon_chino":
			# anda 1 en diagonal a vacia; come saltando en diagonal por encima
			var out2: Array[Vector2i] = _a_vacias(t, desde, DIAGONALES)
			for d: Vector2i in DIAGONALES:
				if _salto_chino(t, desde, desde + d * 2, b):
					out2.append(desde + d * 2)
			return out2
		"abanderado":
			return _a_vacias(t, desde, OCHO)   # no come
		"grillete":
			# solo por su cadena, hasta 3 casillas hacia la presa; si llega, se
			# la come (encadenar es una accion: Habilidades)
			var out3: Array[Vector2i] = []
			var presa: Vector2i = presa_de(t, desde)
			if presa == Vector2i(-1, -1):
				return out3
			var paso := Vector2i(signi(presa.x - desde.x), signi(presa.y - desde.y))
			for i: int in range(1, PASOS_GRILLETE + 1):
				var c: Vector2i = desde + paso * i
				out3.append(c)
				if c == presa:
					break
			return out3
	push_warning("Movimientos: tipo sin movimiento: %s" % p.tipo)
	return []


# ¿La pieza de 'desde' amenaza 'objetivo'? Para el jaque y para saber que
# casillas pisa el rival. Ojo: no es lo mismo que pseudo() en las piezas que
# andan a un sitio y comen en otro (peon, asesino, peon chino, abanderado).
static func ataca(t: TableroEstado, desde: Vector2i, objetivo: Vector2i) -> bool:
	var p: Pieza = t.pieza_en(desde)
	if p == null:
		return false
	var d: Vector2i = objetivo - desde
	var f: Vector2i = Bando.adelante(p.bando)
	if not t.efectos.is_empty():
		if t.activo(Bando.contrario(p.bando), "campo_encantado") and d.x != 0 and d.y != 0:
			return false
		if not p.es_rey() and t.activo(p.bando, "regla_flexible") and maxi(absi(d.x), absi(d.y)) == 1:
			return true
	var girada: bool = esta_girada(t, desde)
	match p.tipo:
		"peon":
			if girada:
				return d == f
			return d.y == f.y and absi(d.x) == 1
		"asesino":
			if girada:
				return absi(d.x) == 1 and absi(d.y) == 1
			return d == f or d == -f
		"peon_chino":
			if absi(d.x) != 1 or absi(d.y) != 1:
				return false
			var aterriza: Vector2i = objetivo + d
			return t.transitable(objetivo) and t.transitable(aterriza) and not t.hay_pieza(aterriza)
		"abanderado":
			return false
		"grillete":
			var presa2: Vector2i = presa_de(t, desde)
			return presa2 == objetivo and maxi(absi(d.x), absi(d.y)) <= PASOS_GRILLETE
	# Las demas comen donde andan. Si en 'objetivo' hay una pieza suya, pseudo
	# no lo incluiria: se pregunta con una pieza rival de mentira.
	var o: Pieza = t.pieza_en(objetivo)
	if o != null and o.bando == p.bando:
		var sim: TableroEstado = t.copiar()
		sim.quitar(objetivo)
		sim.colocar(objetivo, "peon", Bando.contrario(p.bando))
		return objetivo in pseudo(sim, desde)
	return objetivo in pseudo(t, desde)


const PASOS_GRILLETE := 3


# La casilla de la presa del grillete de 'g' si la cadena sigue valida (en
# linea recta o diagonal, sin nada en medio, rival y no rey), o (-1, -1).
static func presa_de(t: TableroEstado, g: Vector2i) -> Vector2i:
	var gp: Pieza = t.pieza_en(g)
	if gp == null or gp.presa == null:
		return Vector2i(-1, -1)
	var c: Vector2i = t.casilla_de(gp.presa)
	if c == Vector2i(-1, -1) or gp.presa.bando == gp.bando or gp.presa.es_rey():
		return Vector2i(-1, -1)
	var d: Vector2i = c - g
	if d == Vector2i.ZERO or (d.x != 0 and d.y != 0 and absi(d.x) != absi(d.y)):
		return Vector2i(-1, -1)
	var paso := Vector2i(signi(d.x), signi(d.y))
	var m: Vector2i = g + paso
	while m != c:
		if t.hay_pieza(m) or not t.transitable(m):
			return Vector2i(-1, -1)
		m += paso
	return c


# La pieza de 'c' tiene al lado una rosa que le cambia el movimiento.
static func esta_girada(t: TableroEstado, c: Vector2i) -> bool:
	var p: Pieza = t.pieza_en(c)
	return p != null and p.tipo in ROSA_GIRA and junto_a_rosa(t, c)


static func junto_a_rosa(t: TableroEstado, c: Vector2i) -> bool:
	for d: Vector2i in OCHO:
		var p: Pieza = t.pieza_en(c + d)
		if p != null and p.tipo == "rosa_de_los_vientos":
			return true
	return false


# Lobos de ese bando en el tablero: con 2 se mueven tambien en diagonal, con
# 4 saltan 2 en diagonal.
static func manada(t: TableroEstado, bando: String) -> int:
	var n: int = 0
	for c: Vector2i in t.casillas_de(bando):
		if t.pieza_en(c).tipo == "lobo":
			n += 1
	return n


# Donde esta la pieza que se come con desde->hasta (el peon chino come la de
# en medio; las demas, la del destino).
static func casilla_comida(t: TableroEstado, desde: Vector2i, hasta: Vector2i) -> Vector2i:
	var p: Pieza = t.pieza_en(desde)
	var d: Vector2i = hasta - desde
	if p != null and p.tipo == "peon_chino" and absi(d.x) == 2 and absi(d.y) == 2:
		return desde + d / 2
	return hasta


# Hace la jugada en el tablero (tambien la captura del peon chino). Devuelve
# la pieza comida o null.
static func aplicar(t: TableroEstado, desde: Vector2i, hasta: Vector2i) -> Pieza:
	var comida: Vector2i = casilla_comida(t, desde, hasta)
	if comida != hasta:
		var victima: Pieza = t.capturar(comida)
		t.mover(desde, hasta)
		return victima
	return t.mover(desde, hasta)


static func casilla_amenazada(t: TableroEstado, c: Vector2i, por_bando: String) -> bool:
	for desde: Vector2i in t.casillas_de(por_bando):
		if ataca(t, desde, c):
			return true
	return false


static func en_jaque(t: TableroEstado, bando: String) -> bool:
	var rey: Vector2i = t.rey_de(bando)
	if rey == Vector2i(-1, -1) or t.tiene_gambit(bando, "rex_moritur"):
		return false   # con Rex Moritur no hay jaque: el rey se puede comer
	return casilla_amenazada(t, rey, Bando.contrario(bando))


static func deja_rey_a_salvo(t: TableroEstado, desde: Vector2i, hasta: Vector2i) -> bool:
	var bando: String = t.pieza_en(desde).bando
	var sim: TableroEstado = t.copiar()
	aplicar(sim, desde, hasta)
	if en_jaque(sim, bando):
		return false
	# Fortificacion Real: al rey de ese bando no se le puede dar jaque
	var otro: String = Bando.contrario(bando)
	return not (t.activo(otro, "fortificacion_real") and en_jaque(sim, otro))


# ¿Esa pieza no se puede comer? La protegida (reyes, Torre Inamovible), la
# fuente, y las que tienen al lado un totem de su bando (el totem no se
# protege a si mismo: el rival lo puede romper).
static func intocable(t: TableroEstado, c: Vector2i) -> bool:
	var p: Pieza = t.pieza_en(c)
	if p == null:
		return false
	if p.protegida or p.tipo == "fuente":
		return true
	if p.tipo == "totem":
		return false
	for d: Vector2i in OCHO:
		var o: Pieza = t.pieza_en(c + d)
		if o != null and o.tipo == "totem" and o.bando == p.bando:
			return true
	return false


# ¿Le queda alguna jugada legal a ese bando? Con 'filtro' (Callable que recibe
# el tipo y devuelve bool) se miran solo algunas piezas: la infanteria.
static func tiene_jugada(t: TableroEstado, bando: String, filtro: Callable = Callable()) -> bool:
	for desde: Vector2i in t.casillas_de(bando):
		var p: Pieza = t.pieza_en(desde)
		if filtro.is_valid() and not bool(filtro.call(p.tipo)):
			continue
		if p.congelada > 0 or Habilidades.encadenada(t, p):
			continue   # helada o encadenada: no cuenta
		if not legales(t, desde).is_empty():
			return true
	return false


# Un peon corona al llegar al final de SU columna: cuando la casilla de
# delante ya no existe. En un tablero cuadrado es la ultima fila de siempre;
# con otras formas (un octogono, por ejemplo) las columnas de las esquinas
# son mas cortas y coronan antes.
static func corona_en(t: TableroEstado, bando: String, c: Vector2i) -> bool:
	if not t.dentro(c):
		return false
	var f: Vector2i = Bando.adelante(bando)
	return not t.dentro(c + f) or (bando in t.corona_antes and not t.dentro(c + f * 2))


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


# En linea. Santuario: cruzar un portal vacio saca por su gemelo y la
# linea sigue desde alli en la misma direccion (un portal por linea; entrar
# en el ya es ese paso). Con una rival en el gemelo, se la puede comer alli;
# con una propia, o si no se puede pisar, la linea acaba en el portal.
static func _deslizar(t: TableroEstado, desde: Vector2i, bando: String, dirs: Array[Vector2i], max_pasos: int = 99) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in dirs:
		var c: Vector2i = desde + d
		var pasos: int = 0
		var cruzado: bool = false
		while pasos < max_pasos and t.transitable(c):
			var p: Pieza = t.pieza_en(c)
			if p == null:
				if not c in out:
					out.append(c)
			else:
				if p.bando != bando and not c in out:
					out.append(c)
				break
			if not cruzado and t.portales.has(c):
				cruzado = true
				var g: Vector2i = t.portales[c]
				if not t.transitable(g):
					break
				var o: Pieza = t.pieza_en(g)
				if o != null:
					if o.bando != bando and not g in out:
						out.append(g)
					break
				c = g
			c += d
			pasos += 1
	return out


# El portal por el que entra la jugada de 'desde' a 'hasta' si solo se
# llega cruzandolo (para dibujarla: entra, sale por el gemelo y sigue), o
# (-1, -1). Antes de hacerla.
static func portal_cruzado(t: TableroEstado, desde: Vector2i, hasta: Vector2i) -> Vector2i:
	var ninguno := Vector2i(-1, -1)
	if t.portales.is_empty() or t.pieza_en(desde) == null:
		return ninguno
	var sin_portales: TableroEstado = t.copiar()
	sin_portales.portales = {}
	if hasta in pseudo(sin_portales, desde):
		return ninguno
	for d: Vector2i in OCHO:
		var c: Vector2i = desde + d
		while t.transitable(c) and not t.hay_pieza(c) and not t.portales.has(c):
			c += d
		if not t.portales.has(c) or t.hay_pieza(c):
			continue
		var g: Vector2i = t.portales[c]
		while t.transitable(g):
			if g == hasta:
				return c
			if t.hay_pieza(g):
				break
			g += d
	return ninguno


static func _unir(a: Array[Vector2i], b: Array[Vector2i]) -> Array[Vector2i]:
	for c: Vector2i in b:
		if not c in a:
			a.append(c)
	return a


static func _por(dirs: Array[Vector2i], n: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in dirs:
		out.append(d * n)
	return out


static func _a_vacias(t: TableroEstado, desde: Vector2i, dirs: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in dirs:
		if t.transitable(desde + d) and not t.hay_pieza(desde + d):
			out.append(desde + d)
	return out


static func _solo_comer(t: TableroEstado, desde: Vector2i, bando: String, dirs: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in dirs:
		var p: Pieza = t.pieza_en(desde + d)
		if p != null and p.bando != bando and t.transitable(desde + d):
			out.append(desde + d)
	return out


static func _salto_chino(t: TableroEstado, desde: Vector2i, hasta: Vector2i, bando: String) -> bool:
	var medio: Vector2i = desde + (hasta - desde) / 2
	if not t.transitable(hasta) or t.hay_pieza(hasta) or not t.transitable(medio):
		return false
	var p: Pieza = t.pieza_en(medio)
	return p != null and p.bando != bando


# El rey se mueve segun su clase (ReyDef.movimiento).
# bastion, guerrero, arquero y pegaso andan como el rey de siempre: lo suyo
# es lo que hacen al moverse o en vez de moverse (Reyes).
static func _rey(t: TableroEstado, desde: Vector2i, b: String) -> Array[Vector2i]:
	match t.movimiento_rey(b):
		"arana":
			# 1 en las 8 y 2 en diagonal, sin saltar: lo de en medio lo corta
			var out: Array[Vector2i] = _saltos(t, desde, b, OCHO)
			for d: Vector2i in DIAGONALES:
				if t.transitable(desde + d) and not t.hay_pieza(desde + d) and _puede_pisar(t, desde + d * 2, b):
					out.append(desde + d * 2)
			if t.activo(b, "sentido_aracnido") and t.mejorada(b, "sentido_aracnido"):
				out = _unir(out, _saltos(t, desde, b, SALTOS_ARACNIDO))
			return out
		"rosa":
			return _deslizar(t, desde, b, OCHO, 2)
		"caballo":
			return _saltos(t, desde, b, SALTOS_CABALLO)
		"torre3":
			return _deslizar(t, desde, b, RECTAS, 3)
		"alfil3":
			return _deslizar(t, desde, b, DIAGONALES, 3)
		"emperador2":
			return _deslizar(t, desde, b, DIAGONALES, 2)
	return _saltos(t, desde, b, OCHO)


# Rey Hereje: el alfil atraviesa piezas (las suyas y las rivales) y puede
# acabar en cualquier casilla vacia o rival de la diagonal.
static func _fantasma(t: TableroEstado, desde: Vector2i, b: String, dirs: Array[Vector2i], pasos: int = 99) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in dirs:
		var c: Vector2i = desde + d
		for i: int in pasos:
			if not t.transitable(c):
				break
			var o: Pieza = t.pieza_en(c)
			if o == null or o.bando != b:
				out.append(c)
			c += d
	return out


# Infiltracion del Alfil mejorada (Rey Hereje): tambien los baby alfiles y
# los emperadores atraviesan.
static func _infiltra(t: TableroEstado, b: String) -> bool:
	return t.activo(b, "infiltracion_del_alfil") and t.mejorada(b, "infiltracion_del_alfil")


# Reina + caballo que NO salta: la L necesita uno de sus dos caminos libre.
static func _arconte(t: TableroEstado, desde: Vector2i, bando: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = _deslizar(t, desde, bando, OCHO)
	for s: Vector2i in SALTOS_CABALLO:
		var hasta: Vector2i = desde + s
		if not _puede_pisar(t, hasta, bando) or hasta in out:
			continue
		var sx: int = signi(s.x)
		var sy: int = signi(s.y)
		var caminos: Array
		if absi(s.x) == 2:
			caminos = [[Vector2i(sx, 0), Vector2i(2 * sx, 0)], [Vector2i(0, sy), Vector2i(sx, sy)]]
		else:
			caminos = [[Vector2i(0, sy), Vector2i(0, 2 * sy)], [Vector2i(sx, 0), Vector2i(sx, sy)]]
		for camino: Array in caminos:
			var libre: bool = true
			for paso: Vector2i in camino:
				var c: Vector2i = desde + paso
				if not t.transitable(c) or t.hay_pieza(c):
					libre = false
					break
			if libre:
				out.append(hasta)
				break
	return out


# Junto a una rosa: lo recto en diagonal y al reves.
static func pseudo_girada(t: TableroEstado, desde: Vector2i, p: Pieza) -> Array[Vector2i]:
	var b: String = p.bando
	var f: Vector2i = Bando.adelante(b)
	match p.tipo:
		"alfil", "emperador":
			return _deslizar(t, desde, b, RECTAS)
		"torre", "torre_bastion":
			return _deslizar(t, desde, b, DIAGONALES)
		"baby_alfil":
			return _deslizar(t, desde, b, RECTAS, 2)
		"caballo_torre":
			return _unir(_saltos(t, desde, b, SALTOS_CABALLO), _deslizar(t, desde, b, DIAGONALES))
		"caballo_alfil":
			return _unir(_saltos(t, desde, b, SALTOS_CABALLO), _deslizar(t, desde, b, RECTAS))
		"peon":
			# anda 1 en diagonal hacia delante a vacia y come 1 recto delante
			return _unir(_a_vacias(t, desde, [f + Vector2i(1, 0), f + Vector2i(-1, 0)]), _solo_comer(t, desde, b, [f]))
		"asesino":
			return _unir(_a_vacias(t, desde, RECTAS), _solo_comer(t, desde, b, DIAGONALES))
		"arana":
			return _unir(_saltos(t, desde, b, OCHO), _saltos(t, desde, b, _por(RECTAS, 2)))
		"pegaso":
			return _unir(_saltos(t, desde, b, SALTOS_CABALLO), _saltos(t, desde, b, _por(DIAGONALES, 2)))
		"torre_ornamentada":
			var lados_f: Array[Vector2i] = [f + Vector2i(1, 0), f + Vector2i(-1, 0)]
			var lados_a: Array[Vector2i] = [-f + Vector2i(1, 0), -f + Vector2i(-1, 0)]
			return _unir(_deslizar(t, desde, b, lados_f), _deslizar(t, desde, b, lados_a, 2))
	return []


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
