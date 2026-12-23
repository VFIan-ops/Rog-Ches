class_name TableroEstado
extends RefCounted

# =========================================================
#  Estado del tablero SIN nodos.
#  Las reglas trabajan sobre esto y la vista solo lo dibuja. Asi se puede
#  probar en headless, sin montar escenas, y un futuro servidor 1 contra 1
#  podra arbitrar con el mismo codigo.
#
#  Una casilla "bloqueada" existe pero no se puede pisar ni atravesar: la que
#  se ha tragado la tormenta o la que ha roto un meteorito. Los muros y el
#  agua del terreno tampoco (terreno). Un hueco (las esquinas del octogono)
#  no existe: es como fuera del tablero. Lo demas del terreno (portales,
#  volcan, niebla) solo lo usan las reglas: ver Terreno.
# =========================================================

enum CausaBaja { CAPTURA, VENENO, SANGRADO, CAIDA, CHOQUE, ESPINAS, SACRIFICIO, INESTABILIDAD, HECHIZO }

signal pieza_movida(desde: Vector2i, hasta: Vector2i)
signal pieza_capturada(casilla: Vector2i, pieza: Pieza, causa: CausaBaja, direccion: Vector2i)
signal pieza_puesta(casilla: Vector2i, pieza: Pieza)
# Quitada sin captura: la tormenta, la retirada... (para que la vista la borre)
signal pieza_retirada(casilla: Vector2i, pieza: Pieza)
# Algo explota en esa casilla, justo antes de que caiga la pieza que tenga.
signal explosion(casilla: Vector2i)
signal sangrado_persistente(casilla: Vector2i, bando_vulnus: String)

# El terreno que corta el paso.
const NO_SE_PISA: Array[String] = ["muro", "agua"]

var ancho: int
var alto: int
var _piezas: Dictionary = {}      # Vector2i -> Pieza
var _bloqueadas: Dictionary = {}  # Vector2i -> true
var crateres: Dictionary = {}    # casillas bloqueadas por Meteor
# El rey de cada bando: su movimiento y su pasiva. Viven aqui y no
# en Combate porque Movimientos los necesita para calcular el jaque.
var mov_rey: Dictionary = {}      # bando -> clave de ReyDef.movimiento
var pasiva_rey: Dictionary = {}   # bando -> clave de ReyDef.pasiva
var mejoras_rey: Dictionary = {}  # bando -> ids de las cartas que mejora su rey
var corona_antes: Array[String] = []   # bandos cuyos peones coronan una fila antes
# Efectos de cartas que duran: bando -> {id: {"turnos", "espera", "n"}}.
# turnos: los que le quedan (baja al empezar cada turno de su bando; a 0 se
# va); 0 = hasta que acabe este turno; -1 = para siempre. espera: turnos
# propios que tarda en empezar ("tu proximo turno"). n: cuantas veces se ha
# jugado (Broche, que se acumula). Viven aqui porque algunos cambian como
# se mueven las piezas (Movimientos los mira).
var efectos: Dictionary = {}
# Gambits: bando -> Array de ids activos (Gambits). Aqui porque
# Rex Moritur cambia el jaque. vetadas: bando -> casillas que ese bando no
# puede pisar este turno (Sacro, Tabula Possesum).
var gambits: Dictionary = {}
var vetadas: Dictionary = {}
# El terreno del campo (Terreno): casilla -> "muro", "agua", "pantano",
# "templo", "oro", "hielo" o "portal". Y las casillas que no existen
# (Forma.huecos).
var terreno: Dictionary = {}
var huecos: Dictionary = {}
# Santuario: cada portal -> su gemelo. Volcan: las parejas [casilla, gemela]
# que pueden arder y las que arden al empezar la ronda que viene. Niebla:
# las casillas tapadas.
var portales: Dictionary = {}
# El portal que cruza la jugada que se esta haciendo (Combate.jugar), para
# que la vista la dibuje entrando por el y saliendo por su gemelo.
var cruce: Vector2i = Vector2i(-1, -1)
var zona_volcan: Array = []
var calientes: Array[Vector2i] = []
var niebla: Dictionary = {}


func _init(p_ancho: int = 8, p_alto: int = 8) -> void:
	ancho = p_ancho
	alto = p_alto


func poner_rey(bando: String, def: ReyDef) -> void:
	mov_rey[bando] = def.movimiento if def != null else "normal"
	pasiva_rey[bando] = def.pasiva if def != null else ""
	mejoras_rey[bando] = def.sinergia_cartas.keys() if def != null and def.sinergia_activa else []


# La sinergia: ¿esa carta, jugada por ese bando, va mejorada por su rey?
func mejorada(bando: String, id: String) -> bool:
	return id in (mejoras_rey.get(bando, []) as Array)


func activo(bando: String, id: String) -> bool:
	var e: Dictionary = (efectos.get(bando, {}) as Dictionary).get(id, {})
	return not e.is_empty() and int(e.get("espera", 0)) <= 0


func tiene_gambit(bando: String, id: String) -> bool:
	return id in (gambits.get(bando, []) as Array)


func movimiento_rey(bando: String) -> String:
	return String(mov_rey.get(bando, "normal"))


func pasiva(bando: String) -> String:
	return String(pasiva_rey.get(bando, ""))


func dentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < ancho and c.y < alto and not huecos.has(c)


func transitable(c: Vector2i) -> bool:
	return dentro(c) and not _bloqueadas.has(c) and not String(terreno.get(c, "")) in NO_SE_PISA


func bloquear(c: Vector2i) -> void:
	_bloqueadas[c] = true


func esta_bloqueada(c: Vector2i) -> bool:
	return _bloqueadas.has(c)


func pieza_en(c: Vector2i) -> Pieza:
	return _piezas.get(c, null) as Pieza


func hay_pieza(c: Vector2i) -> bool:
	return _piezas.has(c)


func poner(c: Vector2i, pieza: Pieza) -> void:
	assert(dentro(c), "casilla fuera del tablero: %s" % c)
	_piezas[c] = pieza
	pieza_puesta.emit(c, pieza)


# Atajo para pruebas y montajes: poner(c, Pieza.new(tipo, bando))
func colocar(c: Vector2i, tipo: String, bando: String) -> Pieza:
	var p := Pieza.new(tipo, bando)
	poner(c, p)
	return p


func quitar(c: Vector2i) -> Pieza:
	var p: Pieza = pieza_en(c)
	_piezas.erase(c)
	if p != null:
		pieza_retirada.emit(c, p)
	return p


# Mueve y devuelve la pieza capturada (o null). No comprueba reglas: eso es
# cosa de Movimientos y Combate.
func mover(desde: Vector2i, hasta: Vector2i) -> Pieza:
	var p: Pieza = pieza_en(desde)
	assert(p != null, "no hay pieza en %s" % desde)
	var capturada: Pieza = pieza_en(hasta)
	_piezas.erase(hasta)
	_piezas.erase(desde)
	_piezas[hasta] = p
	p.se_ha_movido = true
	# La captura se avisa antes que el movimiento: quien escuche aun ve a la
	# victima en su casilla.
	if capturada != null:
		pieza_capturada.emit(hasta, capturada, CausaBaja.CAPTURA, Vector2i.ZERO)
	pieza_movida.emit(desde, hasta)
	return capturada


# Una captura que no es en el destino (el peon chino come saltando).
func capturar(c: Vector2i, causa: CausaBaja = CausaBaja.CAPTURA, direccion: Vector2i = Vector2i.ZERO) -> Pieza:
	var p: Pieza = pieza_en(c)
	if p != null:
		_piezas.erase(c)
		pieza_capturada.emit(c, p, causa, direccion)
	return p


# Como capturar, pero volandola en pedazos.
func explotar(c: Vector2i) -> Pieza:
	explosion.emit(c)
	return capturar(c)


func casillas_de(bando: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in _piezas:
		if (_piezas[c] as Pieza).bando == bando:
			out.append(c)
	return out


# La casilla del rey de ese bando, o (-1, -1) si ha caido.
func rey_de(bando: String) -> Vector2i:
	for c: Vector2i in _piezas:
		var p: Pieza = _piezas[c]
		if p.bando == bando and p.es_rey():
			return c
	return Vector2i(-1, -1)


# Copia independiente para simular jugadas (legalidad, IA) sin tocar la real.
# Las senales no se copian: una simulacion no debe avisar a la vista.
func copiar() -> TableroEstado:
	var t := TableroEstado.new(ancho, alto)
	var nuevas: Dictionary = {}   # Pieza vieja -> copia
	for c: Vector2i in _piezas:
		var p: Pieza = _piezas[c]
		nuevas[p] = p.copiar()
		t._piezas[c] = nuevas[p]
	for p: Pieza in nuevas:
		var n: Pieza = nuevas[p]
		n.presa = nuevas.get(p.presa, null) as Pieza if p.presa != null else null
	t._bloqueadas = _bloqueadas.duplicate()
	t.crateres = crateres.duplicate()
	t.terreno = terreno.duplicate()
	t.huecos = huecos.duplicate()
	t.portales = portales.duplicate()
	t.zona_volcan = zona_volcan.duplicate()
	t.calientes = calientes.duplicate()
	t.niebla = niebla.duplicate()
	t.mov_rey = mov_rey.duplicate()
	t.pasiva_rey = pasiva_rey.duplicate()
	t.mejoras_rey = mejoras_rey.duplicate()
	t.corona_antes = corona_antes.duplicate()
	t.efectos = efectos.duplicate(true)
	t.gambits = gambits.duplicate(true)
	t.vetadas = vetadas.duplicate(true)
	return t


# Donde esta esa pieza (por identidad), o (-1, -1).
func casilla_de(p: Pieza) -> Vector2i:
	if p == null:
		return Vector2i(-1, -1)
	for c: Vector2i in _piezas:
		if _piezas[c] == p:
			return c
	return Vector2i(-1, -1)
