class_name Registro
extends RefCounted

# =========================================================
#  EL REGISTRO DE LA PARTIDA: lo que va pasando, en frases cortas y por
#  turnos (las jugadas, los despliegues, las cartas, los gambits y de que cae
#  cada pieza). Escucha las senales de Combate y del tablero; lo ensena
#  PanelRegistro y se guarda con el combate (CombateGuardado).
#
#  Solo cuenta lo que ve el jugador (las blancas): lo que hace el rival en la
#  niebla es "algo se mueve", y a las piezas disfrazadas por Hypnosis no las
#  llama por su nombre.
# =========================================================

signal apuntado

const TOPE := 300               # las mas antiguas se van
const LETRAS := "ABCDEFGHIJ"
const NIEBLA := "Algo se mueve en la niebla"
const CAUSA := {
	TableroEstado.CausaBaja.CAPTURA: "capturada",
	TableroEstado.CausaBaja.VENENO: "veneno",
	TableroEstado.CausaBaja.SANGRADO: "sangrado",
	TableroEstado.CausaBaja.CAIDA: "cae del tablero",
	TableroEstado.CausaBaja.CHOQUE: "choque",
	TableroEstado.CausaBaja.ESPINAS: "espinas",
	TableroEstado.CausaBaja.SACRIFICIO: "sacrificio",
	TableroEstado.CausaBaja.INESTABILIDAD: "inestable",
	TableroEstado.CausaBaja.HECHIZO: "hechizo",
}
# Los gambits que saltan sin decir nada por el aviso.
const GAMBITS_CALLADOS: Array[String] = ["sacro", "sanguis"]

# Cada una: {"turno", "bando" (de quien es el turno), "de" (de quien habla,
# "" = de nadie) y "texto"}.
var lineas: Array[Dictionary] = []
var _presa: Dictionary = {}      # la recien capturada, hasta saber si alguien ocupa su casilla
var _explota := Vector2i(-1, -1)
var _carta: String = ""          # la que se esta usando: su nombre a secas no se repite
var _tablero: TableroEstado
var _turno: Turno


func _init(c: Combate) -> void:
	_tablero = c.tablero
	_turno = c.turno
	c.tablero.pieza_capturada.connect(_al_caer)
	c.tablero.pieza_movida.connect(_al_mover)
	c.tablero.explosion.connect(_al_explotar)   # con una lambda se retendrian el uno al otro
	c.desplegada.connect(func(casilla: Vector2i, p: Pieza) -> void: _en_casilla("Despliega %s en %s", casilla, p))
	c.coronada.connect(func(casilla: Vector2i, p: Pieza) -> void: _en_casilla("Corona: %s en %s", casilla, p))
	c.cambiada.connect(func(casilla: Vector2i, p: Pieza) -> void: _en_casilla("Pasa a ser %s en %s", casilla, p))
	c.carta_por_usar.connect(_al_usar_carta)
	c.carta_sorteada.connect(func(b: String, _id: String, _r: int, texto: String, _c: Vector2i) -> void: _decir(texto, b))
	c.aviso.connect(_decir)
	c.suceso.connect(_al_suceder)
	c.gambit_salta.connect(_al_saltar)
	c.meteorito.connect(func(casilla: Vector2i) -> void: _apuntar(_tr("Cae un meteorito en %s") % nombre_casilla(casilla), ""))
	c.tormenta.anillo_caido.connect(func(_a: int, _cs: Array[Vector2i]) -> void: _apuntar(_tr("La tormenta cierra el borde del tablero"), ""))
	c.terminado.connect(_al_terminar)


# "A1": como en el marco del tablero.
func nombre_casilla(c: Vector2i) -> String:
	return "%s%d" % [LETRAS[c.x], _tablero.alto - c.y]


func _nombre(p: Pieza) -> String:
	if p.es_rey():
		return _tr("Rey")
	if p.bando == Bando.NEGRAS and _tablero.tiene_gambit(p.bando, "hypnosis"):
		return _tr("Pieza")
	return _tr(Catalogo.pieza(p.tipo).nombre)


func _oculta(c: Vector2i) -> bool:
	return not _tablero.niebla.is_empty() and not Terreno.visibles(_tablero, Bando.BLANCAS).has(c)


# ------------------------------------------------------------ lo que se escucha

func _al_caer(c: Vector2i, p: Pieza, causa: TableroEstado.CausaBaja, _direccion: Vector2i) -> void:
	_soltar_presa()
	_presa = {"casilla": c, "nombre": _nombre(p), "de": p.bando, "oculta": p.bando == Bando.NEGRAS and _oculta(c),
		"causa": "explosión" if c == _explota else String(CAUSA[causa])}
	_explota = Vector2i(-1, -1)
	# si nadie llega a su casilla, no la ha capturado una jugada
	_soltar_presa.call_deferred()


func _al_explotar(casilla: Vector2i) -> void:
	_explota = casilla


func _al_mover(desde: Vector2i, hasta: Vector2i) -> void:
	var p: Pieza = _tablero.pieza_en(hasta)
	var presa: Dictionary = {}
	if _presa.get("casilla", Vector2i(-1, -1)) == hasta:
		presa = _presa
		_presa = {}
	if p.bando == Bando.NEGRAS and _oculta(desde) and _oculta(hasta) and presa.is_empty():
		_apuntar(_tr(NIEBLA), "")
		return
	var texto: String = "%s %s > %s" % [_nombre(p), nombre_casilla(desde), nombre_casilla(hasta)]
	if not presa.is_empty():
		texto += ": " + _tr("captura %s") % presa["nombre"]
	_apuntar(texto, p.bando)


# La que ha caido sin que nadie ocupara su casilla: por que.
func _soltar_presa() -> void:
	if _presa.is_empty():
		return
	var presa: Dictionary = _presa
	_presa = {}
	if not presa["oculta"]:
		_apuntar("%s %s: %s" % [presa["nombre"], nombre_casilla(presa["casilla"]), _tr(presa["causa"])], presa["de"])


func _en_casilla(clave: String, c: Vector2i, p: Pieza) -> void:
	if p.bando == Bando.NEGRAS and _oculta(c):
		_apuntar(_tr(NIEBLA), "")
	else:
		_apuntar(_tr(clave) % [_nombre(p), nombre_casilla(c)], p.bando)


func _al_usar_carta(bando: String, id: String, _objetivos: Array[Vector2i]) -> void:
	_carta = _tr(Catalogo.carta(id).nombre)
	_apuntar(_tr("Usa la carta %s") % _carta, bando)


# Los avisos vienen en mayusculas y a veces varios juntos.
func _decir(texto: String, bando: String) -> void:
	for parte: String in _tr(texto).split("\n", false):
		if parte.to_upper() != _carta.to_upper():
			_apuntar(Registro.como_frase(parte), bando)


func _al_suceder(bando: String, que: String, cuantas: int) -> void:
	if que == "congela":
		_apuntar(_tr("Congela a %d") % cuantas, bando)


func _al_saltar(efecto: String, bando: String, _casillas: Array[Vector2i]) -> void:
	if efecto in GAMBITS_CALLADOS:
		_apuntar(_tr("Salta %s") % _tr(Catalogo.gambit(efecto).nombre), bando)


func _al_terminar(ganador: String, _motivo: String) -> void:
	_apuntar(_tr("Tablas") if ganador == "" else _tr("Ganas la partida" if ganador == Bando.BLANCAS else "Gana el rival"), ganador)


# ------------------------------------------------------------ las lineas

func _apuntar(texto: String, de: String) -> void:
	_soltar_presa()
	if not lineas.is_empty():
		var ultima: Dictionary = lineas.back()
		if ultima["texto"] == texto and ultima["texto"] == _tr(NIEBLA) and ultima["turno"] == _turno.numero:
			return
	lineas.append({"turno": _turno.numero, "bando": _turno.bando, "de": de, "texto": texto})
	if lineas.size() > TOPE:
		lineas = lineas.slice(lineas.size() - TOPE)
	apuntado.emit()


# "ALEA: CARA, +1 MOVIMIENTO" -> "Alea: cara, +1 movimiento". En aleman no:
# sus nombres comunes van en mayuscula.
static func como_frase(texto: String) -> String:
	if texto != texto.to_upper() or TranslationServer.get_locale().begins_with("de"):
		return texto
	var frase: String = texto.to_lower()
	for i: int in frase.length():
		if frase[i].is_valid_int():
			return frase      # "+30 de oro"
		if frase[i] != frase[i].to_upper():
			return frase.substr(0, i) + frase[i].to_upper() + frase.substr(i + 1)
	return frase


static func _tr(clave: String) -> String:
	return TranslationServer.translate(clave)
