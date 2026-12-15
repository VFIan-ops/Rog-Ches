class_name Terreno
extends RefCounted

# =========================================================
#  TERRENOS: cada combate de la run va en un campo con UNA regla.
#   - llanura:    sin reglas
#   - plaza_oro:  cada pieza en una casilla de oro da 2 de oro a su dueno
#                 al empezar su turno
#   - fortaleza:  muros que no se pisan ni se atraviesan
#   - rio:        agua que no se pisa ni se atraviesa: se cruza por los
#                 puentes (o saltando)
#   - pantano:    acabar un movimiento en el pantano envenena (el rey no)
#   - templo:     acabar un movimiento en el templo quita los estados malos
#   - volcan:     cada 4 rondas se calientan 2 parejas de casillas de su
#                 zona; al empezar la ronda siguiente arde lo que haya
#                 encima (los reyes no)
#   - hielo:      quien acaba en el hielo resbala en la direccion de la
#                 jugada (el caballo, en diagonal) hasta salir o chocar
#   - santuario:  acabar en un portal lleva a su gemelo si esta libre (una
#                 vez, sin encadenar); las lineas que cruzan un portal
#                 siguen desde su gemelo (Movimientos._deslizar); con una
#                 rival en el gemelo se la comen alli, con una propia
#                 acaban en el portal
#   - niebla:     en lo tapado, cada bando solo ve alrededor de sus piezas,
#                 lo que las amenaza y lo que puede comer (visibles). La IA
#                 juega con lo que ve (vista)
#  Resbalar o cruzar un portal no se hace si deja a tu rey en jaque.
#
#  Donde va el terreno: cada campo tiene diez colocaciones
#  (TerrenoMapas.MAPAS) y la tirada del rival dice cual (la "variante"). La
#  mitad de abajo sale girando la de arriba 180 grados, asi que ningun bando
#  sale mejor. En tableros de otras medidas el dibujo se adapta (_columna y
#  _fila): con 6 columnas se pierden la primera y la ultima del mapa, con
#  lado impar se juntan las dos del centro y con 9 o 10 queda un margen. Con
#  6 columnas o en el octogono alguna colocacion se queda sin nada: el
#  sorteo no la elige (variantes_para). La niebla que lo tapa todo, lo tapa
#  todo en cualquier medida.
#
#  Donde se guarda (TableroEstado): terreno (casilla -> tipo), portales,
#  zona_volcan y calientes, y niebla. Las reglas las llama Combate
#  (al_empezar_turno y tras_jugada).
# =========================================================

const LLANURA := "llanura"
const NOMBRES := {
	"llanura": "Llanura", "plaza_oro": "Plaza de oro", "fortaleza": "Fortaleza abandonada",
	"rio": "Río", "pantano": "Pantano maldito", "templo": "Templo sagrado",
	"volcan": "Volcán", "hielo": "Lago helado", "santuario": "Santuario arcano", "niebla": "Niebla",
}
const TEXTOS := {
	"llanura": "Sin reglas de terreno.",
	"plaza_oro": "Cada pieza en una casilla de oro da 2 de oro a su dueño al empezar su turno.",
	"fortaleza": "Muros en pie cortan el paso.",
	"rio": "El centro es agua: solo se cruza por los puentes.",
	"pantano": "Acabar un movimiento en el pantano envenena.",
	"templo": "Acabar un movimiento en el templo quita los estados negativos.",
	"volcan": "Cada 4 turnos se calientan 4 casillas; al turno siguiente arde lo que haya encima (los reyes no).",
	"hielo": "Quien acaba un movimiento en el hielo resbala en esa dirección hasta salir de él o chocar.",
	"santuario": "Acabar en un portal te lleva a su gemelo, si está libre. Los movimientos en línea que cruzan un portal siguen desde su gemelo.",
	"niebla": "Cada bando solo ve alrededor de sus piezas y lo que las amenaza.",
}
# Lo que pone cada campo en TableroEstado.terreno.
const TIPO := {
	"plaza_oro": "oro", "fortaleza": "muro", "rio": "agua", "pantano": "pantano",
	"templo": "templo", "hielo": "hielo", "santuario": "portal",
}
# Lo que sale en el sorteo. La llanura tambien, pero poco: el campo es parte
# de la decision de que rival elegir.
const PESOS := {
	"llanura": 0.6, "plaza_oro": 1.0, "fortaleza": 1.0, "rio": 1.0, "pantano": 1.0,
	"templo": 0.8, "volcan": 1.0, "hielo": 1.0, "santuario": 1.0, "niebla": 0.8,
}
const ORO_POR_PIEZA := 2
const VOLCAN_CADA := 4
const VOLCAN_PAREJAS := 2

# Que columna del mapa de 8 va en cada columna de un tablero de 6 a 10
# columnas (-1: se pierde).
const _COLUMNAS := {
	6: [-1, 0, 1, 2, 3, 4, 5, -1], 7: [0, 1, 2, 3, 3, 4, 5, 6], 8: [0, 1, 2, 3, 4, 5, 6, 7],
	9: [1, 2, 3, 4, 4, 5, 6, 7], 10: [1, 2, 3, 4, 5, 6, 7, 8],
}


# El nombre ya traducido, en mayusculas (o como se escribe, en la ficha).
static func nombre(id: String, en_mayusculas: bool = true) -> String:
	var n: String = TranslationServer.translate(String(NOMBRES.get(id, NOMBRES[LLANURA])))
	return n.to_upper() if en_mayusculas else n


static func texto(id: String) -> String:
	return String(TEXTOS.get(id, TEXTOS[LLANURA]))


static func variantes(id: String) -> int:
	return (TerrenoMapas.MAPAS.get(id, []) as Array).size()


# El campo al que pertenece lo que hay en la casilla c ("" = nada). Los
# puentes (casillas junto al agua en su fila) son del rio.
static func de_casilla(t: TableroEstado, c: Vector2i) -> String:
	var tipo: String = t.terreno.get(c, "")
	if tipo != "":
		for id: String in TIPO:
			if TIPO[id] == tipo:
				return id
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		if t.terreno.get(c + d, "") == "agua":
			return "rio"
	if en_volcan(t, c):
		return "volcan"
	if t.niebla.has(c):
		return "niebla"
	return ""


static func en_volcan(t: TableroEstado, c: Vector2i) -> bool:
	for par: Array in t.zona_volcan:
		if c in par:
			return true
	return false


# Las colocaciones de 'id' que dejan algo en el tablero de esa forma y lado
# (con 6 columnas o en el octogono alguna se queda sin nada: solo tenia los
# bordes o las esquinas).
static func variantes_para(id: String, forma: String, lado: int) -> Array[int]:
	var m: Vector2i = Forma.medidas(forma, lado)
	var huecos: Array[Vector2i] = Forma.huecos(forma, lado)
	var out: Array[int] = []
	for v: int in variantes(id):
		for par: Array in _parejas(id, v, m.x, m.y):
			if not par[0] in huecos and not par[1] in huecos and (id != "santuario" or par[0] != par[1]):
				out.append(v)
				break
	return out


# Un campo y una de sus colocaciones que sirva en ese tablero.
static func sortear(rng: RandomNumberGenerator, forma: String = Forma.CUADRADO, lado: int = 8) -> Dictionary:
	var total: float = 0.0
	for k: String in PESOS:
		total += float(PESOS[k])
	var r: float = rng.randf() * total
	var id: String = LLANURA
	for k: String in PESOS:
		r -= float(PESOS[k])
		if r <= 0.0:
			id = k
			break
	return {"terreno": id, "variante": variante_al_azar(id, forma, lado, rng)}


static func variante_al_azar(id: String, forma: String, lado: int, rng: RandomNumberGenerator) -> int:
	var vs: Array[int] = variantes_para(id, forma, lado)
	return vs[rng.randi() % vs.size()] if not vs.is_empty() else 0


# Pone el campo en el tablero. Lo que se pisa va donde no hay piezas (los
# reyes salen en su fila, que esos mapas dejan libre); la niebla tapa
# tambien a los reyes.
static func poner(t: TableroEstado, id: String, variante: int) -> void:
	t.terreno.clear()
	t.portales.clear()
	t.zona_volcan.clear()
	t.calientes.clear()
	t.niebla.clear()
	match id:
		"niebla":
			var todo: bool = _lleno(id, variante)
			var tapadas: Array[Vector2i] = casillas(id, variante, t.ancho, t.alto)
			for y: int in t.alto:
				for x: int in t.ancho:
					var c := Vector2i(x, y)
					if t.dentro(c) and (todo or c in tapadas):
						t.niebla[c] = true
		"volcan":
			for par: Array in _parejas(id, variante, t.ancho, t.alto):
				if t.dentro(par[0]) and t.dentro(par[1]):
					t.zona_volcan.append(par)
		"santuario":
			for par: Array in _parejas(id, variante, t.ancho, t.alto):
				var a: Vector2i = par[0]
				var b: Vector2i = par[1]
				if a != b and t.dentro(a) and t.dentro(b) and not t.hay_pieza(a) and not t.hay_pieza(b):
					t.terreno[a] = "portal"
					t.terreno[b] = "portal"
					t.portales[a] = b
					t.portales[b] = a
		_:
			if TIPO.has(id):
				for c: Vector2i in casillas(id, variante, t.ancho, t.alto):
					if t.dentro(c) and not t.hay_pieza(c):
						t.terreno[c] = TIPO[id]


# Las casillas de la colocacion 'variante' de 'id' en un tablero de
# ancho x alto, cada una con su gemela girada. En el santuario, sin las que
# son su propia gemela (un portal que lleva a si mismo).
static func casillas(id: String, variante: int, ancho: int, alto: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for par: Array in _parejas(id, variante, ancho, alto):
		if par[0] == par[1]:
			if id != "santuario":
				out.append(par[0])
			continue
		out.append(par[0])
		out.append(par[1])
	return out


# [casilla, gemela girada] de cada '#' del mapa, sin repetir.
static func _parejas(id: String, variante: int, ancho: int, alto: int) -> Array:
	var out: Array = []
	var lista: Array = TerrenoMapas.MAPAS.get(id, [])
	if lista.is_empty():
		return out
	var usadas: Dictionary = {}
	var filas: Array = lista[clampi(variante, 0, lista.size() - 1)]
	for y: int in filas.size():
		var fila: String = filas[y]
		for x: int in fila.length():
			if fila[x] != "#":
				continue
			var c := Vector2i(_columna(x, ancho), _fila(y, alto))
			if c.x < 0 or c.y < 0:
				continue
			var g := Vector2i(ancho - 1 - c.x, alto - 1 - c.y)
			if usadas.has(c) or usadas.has(g):
				continue
			usadas[c] = true
			usadas[g] = true
			out.append([c, g])
	return out


static func _lleno(id: String, variante: int) -> bool:
	var lista: Array = TerrenoMapas.MAPAS.get(id, [])
	if lista.is_empty():
		return false
	for fila: String in lista[clampi(variante, 0, lista.size() - 1)]:
		if fila.contains("."):
			return false
	return true


static func _columna(x: int, ancho: int) -> int:
	var t: Array = _COLUMNAS.get(ancho, [])
	if t.is_empty():
		var j: int = x - 4 + floori(ancho / 2.0)
		return j if j >= 0 and j < ancho else -1
	return int(t[x])


# Con 6 filas las dos ultimas del mapa caen en la misma (si no, la 3 caeria
# en la fila de delante del rey); con 9 o 10 se deja una de margen.
static func _fila(y: int, alto: int) -> int:
	var j: int = y
	if alto <= 6:
		j = [0, 1, 2, 2][y] - (6 - alto)
	elif alto >= 9:
		j = y + 1
	return j if j >= 0 and j < alto else -1


# ---------------------------------------------------------------- reglas

# Plaza de oro: cobra lo que pisa el bando que empieza su turno. Volcan: al
# empezar cada ronda arde lo avisado y, cada VOLCAN_CADA, avisa de otras.
static func al_empezar_turno(c: Combate, bando: String) -> void:
	_cobrar_plaza(c, bando)
	if bando == Bando.BLANCAS and not c.tablero.zona_volcan.is_empty():
		_volcan(c)


static func _cobrar_plaza(c: Combate, bando: String) -> void:
	var t: TableroEstado = c.tablero
	var n: int = 0
	for casilla: Vector2i in t.casillas_de(bando):
		if t.terreno.get(casilla, "") == "oro" and not t.pieza_en(casilla).es_objeto():
			n += 1
	if n == 0:
		return
	var oro: int = n * ORO_POR_PIEZA
	c.economia.oro[bando] = int(c.economia.oro[bando]) + oro
	c.aviso.emit(Reyes.tr_fmt("PLAZA DE ORO: +%d" if bando == Bando.BLANCAS else "PLAZA DE ORO: EL RIVAL COBRA %d", oro), bando)


static func _volcan(c: Combate) -> void:
	var t: TableroEstado = c.tablero
	if not t.calientes.is_empty():
		var arden: Array[Vector2i] = t.calientes.duplicate()
		t.calientes.clear()
		for casilla: Vector2i in arden:
			var p: Pieza = t.pieza_en(casilla)
			if p != null and not p.es_rey():
				t.explotar(casilla)
		c.erupcion.emit(arden)
		c.aviso.emit("EL VOLCAN ENTRA EN ERUPCION", "")
	if c.turno.numero <= 1 or c.turno.numero % VOLCAN_CADA != 0:
		return
	var libres: Array = t.zona_volcan.filter(func(par: Array) -> bool:
		return not t.esta_bloqueada(par[0]) and not t.esta_bloqueada(par[1]))
	for i: int in VOLCAN_PAREJAS:
		if libres.is_empty():
			break
		var par: Array = libres.pop_at(c.azar.randi_range(0, libres.size() - 1))
		for casilla: Vector2i in par:
			if not casilla in t.calientes:
				t.calientes.append(casilla)
	if not t.calientes.is_empty():
		c.aviso.emit("EL VOLCAN RUGE: ESAS CASILLAS ARDERAN", "")
		c.estado_cambiado.emit()


# Lo que pasa donde acaba la pieza que acaba de jugar: resbala o cruza el
# portal, y luego el pantano o el templo.
static func tras_jugada(c: Combate, desde: Vector2i, hasta: Vector2i, p: Pieza) -> void:
	var t: TableroEstado = c.tablero
	if t.pieza_en(hasta) != p:
		return
	var llega: Vector2i = donde_acaba(t, desde, hasta)
	if llega != hasta:
		var prueba: TableroEstado = t.copiar()
		prueba.mover(hasta, llega)
		# si dejaria a su rey en jaque, se queda
		if not Movimientos.en_jaque(prueba, p.bando):
			t.mover(hasta, llega)
			c.aviso.emit("EL HIELO HACE RESBALAR" if t.terreno.get(hasta, "") == "hielo" else "EL PORTAL TE LLEVA AL OTRO LADO", p.bando)
			hasta = llega
			if p.tipo == "peon" and Movimientos.corona_en(t, p.bando, hasta):
				p.tipo = String(c.corona_a[p.bando])
				c.coronada.emit(hasta, p)
	match t.terreno.get(hasta, ""):
		"pantano":
			if Habilidades.envenenar(p, Habilidades.VENENO_RONDAS):
				c.aviso.emit("EL PANTANO ENVENENA", p.bando)
				c.estado_cambiado.emit()
		"templo":
			if Cartas.herida(t, p):
				Cartas.curar(t, p)
				c.aviso.emit("EL TEMPLO PURIFICA", p.bando)
				c.estado_cambiado.emit()


# Donde acaba de verdad una pieza que va de 'desde' a 'hasta' (la casilla
# de salida cuenta como vacia). Sin efecto, 'hasta'.
static func donde_acaba(t: TableroEstado, desde: Vector2i, hasta: Vector2i) -> Vector2i:
	match t.terreno.get(hasta, ""):
		"hielo":
			var dir := Vector2i(signi(hasta.x - desde.x), signi(hasta.y - desde.y))
			if dir == Vector2i.ZERO:
				return hasta
			var c: Vector2i = hasta
			while t.terreno.get(c, "") == "hielo":
				var sig: Vector2i = c + dir
				if not t.transitable(sig) or (t.hay_pieza(sig) and sig != desde):
					break
				c = sig
			return c
		"portal":
			var g: Vector2i = t.portales.get(hasta, hasta)
			if g != hasta and t.transitable(g) and (not t.hay_pieza(g) or g == desde):
				return g
	return hasta


# ---------------------------------------------------------------- niebla

# Las casillas que ve 'bando' (con niebla): lo que no esta tapado, sus
# piezas y lo de alrededor, y las rivales que amenazan a alguna suya o a
# las que alguna suya puede comer.
static func visibles(t: TableroEstado, bando: String) -> Dictionary:
	var out: Dictionary = {}
	for y: int in t.alto:
		for x: int in t.ancho:
			var c := Vector2i(x, y)
			if t.dentro(c) and not t.niebla.has(c):
				out[c] = true
	var mias: Array[Vector2i] = t.casillas_de(bando)
	for m: Vector2i in mias:
		for dy: int in [-1, 0, 1]:
			for dx: int in [-1, 0, 1]:
				if t.dentro(m + Vector2i(dx, dy)):
					out[m + Vector2i(dx, dy)] = true
	for s: Vector2i in t.casillas_de(Bando.contrario(bando)):
		if out.has(s):
			continue
		for m: Vector2i in mias:
			if Movimientos.ataca(t, s, m) or Movimientos.ataca(t, m, s):
				out[s] = true
				break
	return out


# El tablero como lo ve 'bando': sin las piezas rivales que la niebla le
# tapa (los reyes se quedan: son a quien se apunta).
static func vista(t: TableroEstado, bando: String) -> TableroEstado:
	var v: TableroEstado = t.copiar()
	var ve: Dictionary = visibles(t, bando)
	for c: Vector2i in t.casillas_de(Bando.contrario(bando)):
		if not ve.has(c) and not t.pieza_en(c).es_rey():
			v.quitar(c)
	return v


# ---------------------------------------------------------------- IA

# Lo que la IA suma o resta a una jugada por el terreno, mirando donde
# acaba de verdad la pieza.
static func valor_ia(t: TableroEstado, desde: Vector2i, hasta: Vector2i, valor_pieza: float) -> float:
	var p: Pieza = t.pieza_en(desde)
	var s: float = 0.0
	var llega: Vector2i = donde_acaba(t, desde, hasta)
	if llega != hasta:
		if Movimientos.casilla_amenazada(t, llega, Bando.contrario(p.bando)):
			s -= valor_pieza * 1.5
		elif t.terreno.get(hasta, "") == "portal":
			s += 3.0   # cruzar medio tablero de golpe
	var antes: String = t.terreno.get(desde, "")
	match t.terreno.get(llega, ""):
		"oro":
			s += 4.0 if antes != "oro" else 0.0
		"pantano":
			if not (p.es_rey() or p.inmune or p.veneno > 0):
				s -= maxf(4.0, valor_pieza)
		"templo":
			if Cartas.herida(t, p):
				s += maxf(4.0, valor_pieza)
		_:
			if antes == "oro":
				s -= 2.0
	if not p.es_rey() and not t.calientes.is_empty():
		var entra: bool = llega in t.calientes
		var sale: bool = desde in t.calientes
		if entra and not sale:
			s -= valor_pieza * 2.0
		elif sale and not entra:
			s += valor_pieza * 2.0
	return s
