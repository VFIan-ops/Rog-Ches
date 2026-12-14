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
#
#  Donde va el terreno: cada campo tiene varias colocaciones (MAPAS), y la
#  tirada del rival dice cual (la "variante"). Cada colocacion es la MITAD
#  DE ARRIBA de un tablero de 8x8: cuatro filas de ocho, la 1 la del rey
#  negro y la 4 la que toca el centro; '#' = hay terreno. La mitad de abajo
#  sale girando la de arriba 180 grados, asi que ningun bando sale mejor.
#  En tableros de otras medidas el dibujo se adapta (_columna y _fila): con
#  6 columnas se pierden la primera y la ultima del mapa, con lado impar se
#  juntan las dos del centro y con 9 o 10 queda un margen. Con 6 columnas
#  alguna colocacion se queda sin nada (solo tenia los bordes): el sorteo
#  no la elige (variantes_para).
#
#  Las casillas van en TableroEstado.terreno (casilla -> tipo); las reglas
#  las llama Combate (al_empezar_turno y tras_jugada).
# =========================================================

const LLANURA := "llanura"
const NOMBRES := {
	"llanura": "Llanura", "plaza_oro": "Plaza de oro", "fortaleza": "Fortaleza abandonada",
	"rio": "Río", "pantano": "Pantano maldito", "templo": "Templo sagrado",
}
const TEXTOS := {
	"llanura": "Sin reglas de terreno.",
	"plaza_oro": "Cada pieza en una casilla de oro da 2 de oro a su dueño al empezar su turno.",
	"fortaleza": "Muros en pie cortan el paso.",
	"rio": "El centro es agua: solo se cruza por los puentes.",
	"pantano": "Acabar un movimiento en el pantano envenena.",
	"templo": "Acabar un movimiento en el templo quita los estados negativos.",
}
# Lo que pone cada campo en sus casillas.
const TIPO := {"plaza_oro": "oro", "fortaleza": "muro", "rio": "agua", "pantano": "pantano", "templo": "templo"}
# Lo que sale en el sorteo. La llanura tambien, pero poco: el campo es parte
# de la decision de que rival elegir.
const PESOS := {"llanura": 0.6, "plaza_oro": 1.0, "fortaleza": 1.0, "rio": 1.0, "pantano": 1.0, "templo": 0.8}
const ORO_POR_PIEZA := 2

const MAPAS := {
	"fortaleza": [
		["........", "........", "..#.....", ".....#.."],
		["........", "........", "#......#", "........"],
		["........", "........", "........", "###..###"],
		["........", "........", "........", "##.##.##"],
		["........", "........", ".#....#.", ".#....#."],
		["........", "........", "...#....", "...#...."],
		["........", "........", ".....#..", "....#..."],
		["........", "........", "#......#", "##....##"],
		["........", "........", ".#..#...", "...#..#."],
		["........", "........", "........", "..#..#.."],
	],
	"rio": [
		["........", "........", "........", "#.####.#"],
		["........", "........", "........", "###..###"],
		["........", "........", "........", "..####.."],
		["........", "........", "........", "#.#..#.#"],
		["........", "........", "##......", "#..##..#"],
		["........", "........", "........", "##.##.##"],
		["........", "........", "........", "##..#..."],
		["........", "........", "........", "#..##..#"],
		["........", "........", "........", ".#.##.#."],
		["........", "........", "......##", "##..#..#"],
	],
	"pantano": [
		["........", "........", ".#......", "......#."],
		["........", "........", "........", "...##..."],
		["........", "........", "#.......", "#......."],
		["........", "........", "..#..#..", "........"],
		["........", "........", "........", "##......"],
		["........", "........", "....#...", "...###.."],
		["........", "........", "#...#...", "..#....#"],
		["........", "........", "...##...", "..#..#.."],
		["........", "........", ".#......", "..#....."],
		["........", "........", "........", "#......#"],
	],
	"templo": [
		["........", "........", "........", "..#..#.."],
		["........", "........", "........", "...#...."],
		["........", "........", "#......#", "...#...."],
		["........", "........", "..#..#..", ".#....#."],
		["........", "........", "........", "...##..."],
		["........", "........", "........", "#......#"],
		["........", "........", ".#......", "......#."],
		["........", "........", "...##...", "..#..#.."],
		["........", "........", "#......#", "...##..."],
		["........", "........", "........", "....#..."],
	],
	"plaza_oro": [
		["........", "........", "........", "...##..."],
		["........", "........", "........", ".#....#."],
		["........", "........", "........", "..####.."],
		["........", "........", "........", "#......#"],
		["........", "........", "..#.....", "...#...."],
		["........", "........", "...#....", "..###..."],
		["........", "........", "#......#", "........"],
		["........", "........", "........", ".##..##."],
		["........", "........", "........", ".#.#.#.#"],
		["........", "........", "........", "...#...."],
	],
}

# Que columna del mapa de 8 va en cada columna de un tablero de 6 a 10
# columnas (-1: se pierde).
const _COLUMNAS := {
	6: [-1, 0, 1, 2, 3, 4, 5, -1], 7: [0, 1, 2, 3, 3, 4, 5, 6], 8: [0, 1, 2, 3, 4, 5, 6, 7],
	9: [1, 2, 3, 4, 4, 5, 6, 7], 10: [1, 2, 3, 4, 5, 6, 7, 8],
}


# El nombre ya traducido, en mayusculas.
static func nombre(id: String) -> String:
	return TranslationServer.translate(String(NOMBRES.get(id, NOMBRES[LLANURA]))).to_upper()


static func texto(id: String) -> String:
	return String(TEXTOS.get(id, TEXTOS[LLANURA]))


static func variantes(id: String) -> int:
	return (MAPAS.get(id, []) as Array).size()


# El campo al que pertenece lo que hay en la casilla c ("" = nada). Los
# puentes (casillas junto al agua en su fila) son del rio.
static func de_casilla(t: TableroEstado, c: Vector2i) -> String:
	var tipo: String = t.terreno.get(c, "")
	if tipo == "":
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
			if t.terreno.get(c + d, "") == "agua":
				return "rio"
		return ""
	for id: String in TIPO:
		if TIPO[id] == tipo:
			return id
	return ""


# Las colocaciones de 'id' que dejan algo en un tablero de ancho x alto
# (con 6 columnas alguna se queda sin nada: solo tenia los bordes).
static func variantes_para(id: String, ancho: int, alto: int) -> Array[int]:
	var out: Array[int] = []
	for v: int in variantes(id):
		if not casillas(id, v, ancho, alto).is_empty():
			out.append(v)
	return out


# Un campo y una de sus colocaciones que sirva en ese tablero.
static func sortear(rng: RandomNumberGenerator, ancho: int = 8, alto: int = 8) -> Dictionary:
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
	return {"terreno": id, "variante": variante_al_azar(id, ancho, alto, rng)}


static func variante_al_azar(id: String, ancho: int, alto: int, rng: RandomNumberGenerator) -> int:
	var vs: Array[int] = variantes_para(id, ancho, alto)
	return vs[rng.randi() % vs.size()] if not vs.is_empty() else 0


# Pone el terreno en el tablero (sin piezas encima: los reyes salen en su
# fila, que los mapas dejan libre).
static func poner(t: TableroEstado, id: String, variante: int) -> void:
	t.terreno.clear()
	if not TIPO.has(id):
		return
	for c: Vector2i in casillas(id, variante, t.ancho, t.alto):
		if t.dentro(c) and not t.hay_pieza(c):
			t.terreno[c] = TIPO[id]


# Las casillas de la colocacion 'variante' de 'id' en un tablero de
# ancho x alto, cada una con su gemela girada.
static func casillas(id: String, variante: int, ancho: int, alto: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lista: Array = MAPAS.get(id, [])
	if lista.is_empty():
		return out
	var filas: Array = lista[clampi(variante, 0, lista.size() - 1)]
	for y: int in filas.size():
		var fila: String = filas[y]
		for x: int in fila.length():
			if fila[x] != "#":
				continue
			var c := Vector2i(_columna(x, ancho), _fila(y, alto))
			if c.x < 0 or c.y < 0:
				continue
			for d: Vector2i in [c, Vector2i(ancho - 1 - c.x, alto - 1 - c.y)]:
				if not d in out:
					out.append(d)
	return out


static func _columna(x: int, ancho: int) -> int:
	var t: Array = _COLUMNAS.get(ancho, [])
	if t.is_empty():
		var j: int = x - 4 + ancho / 2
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

# Plaza de oro: cobra lo que pisa el bando que empieza su turno.
static func al_empezar_turno(c: Combate, bando: String) -> void:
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


# Pantano y templo: miran donde ha acabado la pieza que acaba de jugar.
static func tras_jugada(c: Combate, hasta: Vector2i, p: Pieza) -> void:
	var t: TableroEstado = c.tablero
	if t.pieza_en(hasta) != p:
		return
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


# Lo que la IA suma o resta a una jugada por el terreno.
static func valor_ia(t: TableroEstado, desde: Vector2i, hasta: Vector2i, valor_pieza: float) -> float:
	var p: Pieza = t.pieza_en(desde)
	var antes: String = t.terreno.get(desde, "")
	var despues: String = t.terreno.get(hasta, "")
	match despues:
		"oro":
			return 4.0 if antes != "oro" else 0.0
		"pantano":
			return 0.0 if p.es_rey() or p.inmune or p.veneno > 0 else -maxf(4.0, valor_pieza)
		"templo":
			return maxf(4.0, valor_pieza) if Cartas.herida(t, p) else 0.0
	return -2.0 if antes == "oro" else 0.0
