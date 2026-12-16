class_name Misiones
extends RefCounted

# =========================================================
#  LAS MISIONES DEL COMBATE: tres encargos a la vez, que pagan oro al
#  cumplirse. La cumplida deja su hueco a otra (renovar: lo pide la vista
#  cuando ya se ha visto, y si no el turno siguiente) y por PRECIO_CAMBIO se
#  cambia la que no guste. Solo las tiene el jugador (las blancas).
#
#  Se enteran de todo por las senales del combate; lo que no tiene una
#  propia (congelar, envenenar, tirar del tablero) llega por
#  Combate.suceso(bando, que, cuantas).
#
#  No se encarga lo imposible: las de una pieza solo salen si tu tienda la
#  ofrece, y la de la carta legendaria, si tu mazo lleva alguna.
# =========================================================

signal cambiadas
signal cumplida(hueco: int, oro: int)

const HUECOS := 3
const PRECIO_CAMBIO := 5
# id -> [texto, oro, que cuenta, cuantas]
const LISTA := {
	"primera_captura": ["Captura tu primera pieza", 5, "captura", 1],
	"cazador": ["Captura 5 piezas enemigas", 15, "captura", 5],
	"presa_mayor": ["Captura una pieza épica o legendaria", 15, "captura_valiosa", 1],
	"jaque": ["Pon en jaque al rey rival", 8, "jaque", 1],
	"doblete": ["Captura 2 piezas en un mismo turno", 12, "captura_del_turno", 2],
	"sin_bajas": ["Aguanta 5 turnos sin perder piezas", 12, "turno_sin_bajas", 5],
	"helada": ["Congela 3 piezas con el emperador", 12, "congela", 3],
	"tejedora": ["Envenena 2 piezas con tus arañas", 10, "envenena", 2],
	"rebote": ["Mata una pieza con el empujón del bastión", 15, "empuja_fuera", 1],
	"corona": ["Promociona un peón", 15, "corona", 1],
	"evolucion": ["Evoluciona una pieza", 10, "evoluciona", 1],
	"comprador": ["Compra 3 piezas en la tienda", 10, "compra", 3],
	"cartas": ["Juega 3 cartas", 10, "carta", 3],
	"legendaria": ["Usa una carta legendaria", 15, "carta_legendaria", 1],
	"austero": ["Pasa 3 turnos sin hacer reroll", 8, "turno_sin_reroll", 3],
	"centro": ["Controla las 4 casillas centrales", 10, "centro", 4],
	"desarrollo": ["Mueve 4 piezas distintas de su casilla", 8, "desarrolla", 4],
	"aguante": ["Sobrevive 10 turnos", 10, "turno", 10],
}
# La pieza que hace falta para cada una.
const CON_PIEZA := {"helada": "emperador", "tejedora": "arana", "rebote": "torre_bastion"}

var activas: Array[String] = []
var progreso: Array[int] = []
var cumplidas: int = 0                  # en todo el combate
var rng := RandomNumberGenerator.new()

var _tablero: TableroEstado
var _economia: Economia
var _tienda: Tienda
var _turno: int = 0
var _capturas: int = 0
var _con_baja: bool = false             # perdiste una pieza desde tu ultimo turno
var _con_reroll: bool = false
var _movidas: Array[Pieza] = []


func _init(c: Combate, semilla: int = -1) -> void:
	if semilla >= 0:
		rng.seed = semilla
	else:
		rng.randomize()
	_tablero = c.tablero
	_economia = c.economia
	_tienda = c.tienda
	_turno = c.turno.numero
	c.jugada_hecha.connect(_al_jugar)
	c.accion_por_hacer.connect(_al_actuar)
	c.coronada.connect(_al_coronar)
	c.cambiada.connect(_al_cambiar_pieza)
	c.carta_usada.connect(_al_usar_carta)
	c.turno_cambiado.connect(_al_cambiar_turno)
	c.suceso.connect(sumar)
	c.tienda.vendida.connect(_al_comprar)
	c.tienda.cambiada.connect(_al_cambiar_tienda)
	c.tablero.pieza_capturada.connect(_al_perder.unbind(2))
	for i: int in HUECOS:
		activas.append("")
		progreso.append(0)
		_poner(i, _otra())


func meta(i: int) -> int:
	return int(LISTA[activas[i]][3]) if activas[i] != "" else 0


func hecha(i: int) -> bool:
	return activas[i] != "" and progreso[i] >= meta(i)


# Quita las ya cumplidas y pone otras.
func renovar() -> void:
	var hubo: bool = false
	for i: int in HUECOS:
		if hecha(i):
			_poner(i, _otra())
			hubo = true
	if hubo:
		cambiadas.emit()


# Cambia una por otra, pagando.
func cambiar(i: int) -> bool:
	if i < 0 or i >= HUECOS or hecha(i) or not _economia.pagar(Bando.BLANCAS, PRECIO_CAMBIO):
		return false
	_poner(i, _otra())
	cambiadas.emit()
	return true


func sumar(bando: String, que: String, cuantas: int = 1) -> void:
	if bando == Bando.BLANCAS:
		_mover_cuenta(que, func(n: int) -> int: return n + cuantas)


# ------------------------------------------------------------ las cuentas

func _fijar(que: String, n: int) -> void:
	_mover_cuenta(que, func(_antes: int) -> int: return n)


func _mover_cuenta(que: String, como: Callable) -> void:
	var hubo: bool = false
	for i: int in HUECOS:
		if activas[i] == "" or hecha(i) or LISTA[activas[i]][2] != que:
			continue
		var n: int = clampi(int(como.call(progreso[i])), 0, meta(i))
		if n == progreso[i]:
			continue
		progreso[i] = n
		hubo = true
		if hecha(i):
			cumplidas += 1
			var oro: int = int(LISTA[activas[i]][1])
			cumplida.emit(i, oro)
			_economia.ganar(Bando.BLANCAS, oro)
	if hubo:
		cambiadas.emit()


func _poner(i: int, id: String) -> void:
	activas[i] = id
	progreso[i] = 0
	if id == "centro":
		progreso[i] = mini(_en_el_centro(), meta(i) - 1)


func _otra() -> String:
	var libres: Array[String] = []
	for id: String in LISTA:
		if not id in activas and _posible(id):
			libres.append(id)
	return libres[rng.randi() % libres.size()] if not libres.is_empty() else ""


func _posible(id: String) -> bool:
	if CON_PIEZA.has(id):
		return _tienda.permitidas.is_empty() or CON_PIEZA[id] in _tienda.permitidas
	match id:
		"primera_captura":
			return _capturas == 0
		"legendaria":
			return _tienda.mazo.is_empty() or _tienda.mazo.any(func(c: String) -> bool: return _es_legendaria(c))
	return true


static func _es_legendaria(carta: String) -> bool:
	var def: CartaDef = Catalogo.carta(carta)
	return def != null and def.rareza == Rareza.LEGENDARIA


# Cuantas de las cuatro casillas del centro son tuyas.
func _en_el_centro() -> int:
	var n: int = 0
	var esquina := Vector2i(floori((_tablero.ancho - 1) / 2.0), floori((_tablero.alto - 1) / 2.0))
	for d: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var p: Pieza = _tablero.pieza_en(esquina + d)
		if p != null and p.bando == Bando.BLANCAS:
			n += 1
	return n


# ------------------------------------------------------------ lo que pasa

func _al_jugar(_desde: Vector2i, hasta: Vector2i, comida: Pieza) -> void:
	var p: Pieza = _tablero.pieza_en(hasta)
	if p == null or p.bando != Bando.BLANCAS:
		return
	_capturar(comida)
	if not p in _movidas:
		_movidas.append(p)
		sumar(Bando.BLANCAS, "desarrolla")
	if Movimientos.en_jaque(_tablero, Bando.NEGRAS):
		sumar(Bando.BLANCAS, "jaque")
	_fijar("centro", _en_el_centro())


# La ejecucion del asesino tambien es una captura.
func _al_actuar(desde: Vector2i, objetivo: Vector2i, tipo: String) -> void:
	var p: Pieza = _tablero.pieza_en(desde)
	if tipo == Habilidades.EJECUTAR and p != null and p.bando == Bando.BLANCAS:
		_capturar(_tablero.pieza_en(objetivo))


func _capturar(p: Pieza) -> void:
	if p == null or p.bando != Bando.NEGRAS or p.es_objeto():
		return
	_capturas += 1
	sumar(Bando.BLANCAS, "captura")
	sumar(Bando.BLANCAS, "captura_del_turno")
	var def: PiezaDef = Catalogo.pieza(p.tipo)
	if def != null and def.rareza in [Rareza.EPICA, Rareza.LEGENDARIA]:
		sumar(Bando.BLANCAS, "captura_valiosa")


func _al_coronar(_casilla: Vector2i, p: Pieza) -> void:
	sumar(p.bando, "corona")


func _al_cambiar_pieza(_casilla: Vector2i, p: Pieza) -> void:
	sumar(p.bando, "evoluciona")


func _al_usar_carta(bando: String, id: String) -> void:
	sumar(bando, "carta")
	if _es_legendaria(id):
		sumar(bando, "carta_legendaria")


func _al_comprar(_id: String) -> void:
	sumar(Bando.BLANCAS, "compra")


func _al_cambiar_tienda() -> void:
	_con_reroll = true


func _al_perder(_casilla: Vector2i, p: Pieza) -> void:
	if p.bando == Bando.BLANCAS and not p.es_objeto():
		_con_baja = true


# Al volverte a tocar: las rachas siguen o se rompen.
func _al_cambiar_turno(numero: int, bando: String) -> void:
	if bando != Bando.BLANCAS or numero == _turno:
		return
	_turno = numero
	renovar()
	_fijar("captura_del_turno", 0)
	sumar(bando, "turno")
	_racha("turno_sin_bajas", _con_baja)
	_racha("turno_sin_reroll", _con_reroll)
	_con_baja = false
	_con_reroll = false
	_fijar("centro", _en_el_centro())


func _racha(que: String, rota: bool) -> void:
	if rota:
		_fijar(que, 0)
	else:
		sumar(Bando.BLANCAS, que)
