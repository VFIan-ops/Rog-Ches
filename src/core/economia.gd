class_name Economia
extends RefCounted

# =========================================================
#  ECONOMIA de un combate: oro, inventario y despliegue de los dos bandos.
#
#  Reglas:
#  - Empiezas con el oro inicial de tu rey y cobras su ingreso al empezar
#    cada turno tuyo, MENOS el primero: si no, el oro inicial dejaria de ser
#    el que dice su tabla.
#  - Inventario de 6 huecos. Vender devuelve la mitad del precio (minimo 1).
#  - Despliegas en las 8 casillas alrededor de tu rey y de tus abanderados:
#    vacias, pisables y NO amenazadas por el rival. El peon solo en tu mitad
#    del tablero (si no, con el rey adelantado naceria a un paso de coronar).
#  - Como mucho 2 despliegues por turno. La pieza desplegada no se mueve ese
#    turno.
#  - Las cartas de un sobre que no caben en el inventario esperan en la
#    BANDEJA: de ahi se guardan cuando hay sitio o se venden todas de golpe.
#    Mientras quede alguna no se abre otro sobre (si no, seria un segundo
#    inventario sin limite).
# =========================================================

signal oro_cambiado(bando: String, oro: int)
signal inventario_cambiado(bando: String)
signal cartas_cambiadas(bando: String)

const HUECOS := 6
const PARTE_VENTA := 0.5

var oro: Dictionary = {Bando.BLANCAS: 15, Bando.NEGRAS: 8}
var ingreso: Dictionary = {Bando.BLANCAS: 15, Bando.NEGRAS: 8}
var inventario: Dictionary = {Bando.BLANCAS: [], Bando.NEGRAS: []}   # bando -> Array de ids
# Las cartas: su propio inventario de 6, aparte del de piezas.
const HUECOS_CARTAS := 6
# Lo que se cobra al vender una carta, por rareza.
const VENTA_CARTA := {"comun": 5, "rara": 10, "epica": 20, "legendaria": 50}
var cartas: Dictionary = {Bando.BLANCAS: [], Bando.NEGRAS: []}
var bandeja: Dictionary = {Bando.BLANCAS: [], Bando.NEGRAS: []}   # las que no cabian
const DESPLIEGUES := 2
var limite_despliegues: Dictionary = {Bando.BLANCAS: DESPLIEGUES, Bando.NEGRAS: DESPLIEGUES}   # la Horda despliega 3
var despliegues: Dictionary = {Bando.BLANCAS: 0, Bando.NEGRAS: 0}
var _turnos_empezados: Dictionary = {Bando.BLANCAS: 0, Bando.NEGRAS: 0}


# Oro del rey (ReyDef). El rival, si es jefe, usa el suyo.
func con_rey(bando: String, rey: ReyDef) -> Economia:
	if rey != null:
		oro[bando] = rey.oro_inicial
		ingreso[bando] = rey.oro_turno
	return self


func al_empezar_turno(bando: String) -> void:
	_turnos_empezados[bando] = int(_turnos_empezados[bando]) + 1
	despliegues[bando] = 0
	if int(_turnos_empezados[bando]) > 1:
		ganar(bando, int(ingreso[bando]))


func ganar(bando: String, n: int) -> void:
	oro[bando] = int(oro[bando]) + n
	oro_cambiado.emit(bando, int(oro[bando]))


func pagar(bando: String, n: int) -> bool:
	if int(oro[bando]) < n:
		return false
	oro[bando] = int(oro[bando]) - n
	oro_cambiado.emit(bando, int(oro[bando]))
	return true


func items(bando: String) -> Array:
	return inventario[bando]


func hay_hueco(bando: String) -> bool:
	return items(bando).size() < HUECOS


func guardar(bando: String, id: String) -> bool:
	if not hay_hueco(bando):
		return false
	items(bando).append(id)
	inventario_cambiado.emit(bando)
	return true


func comprar(bando: String, id: String, precio: int) -> bool:
	if not hay_hueco(bando) or int(oro[bando]) < precio:
		return false
	pagar(bando, precio)
	return guardar(bando, id)


func hay_hueco_carta(bando: String) -> bool:
	return (cartas[bando] as Array).size() < HUECOS_CARTAS


func guardar_carta(bando: String, id: String) -> bool:
	if not hay_hueco_carta(bando):
		return false
	(cartas[bando] as Array).append(id)
	cartas_cambiadas.emit(bando)
	return true


func quitar_carta(bando: String, indice: int) -> String:
	var lista: Array = cartas[bando]
	if indice < 0 or indice >= lista.size():
		return ""
	var id: String = lista[indice]
	lista.remove_at(indice)
	cartas_cambiadas.emit(bando)
	return id


# Guarda la carta o, si no cabe, la deja en la bandeja. true si se guardo.
func guardar_o_apartar(bando: String, id: String) -> bool:
	if guardar_carta(bando, id):
		return true
	(bandeja[bando] as Array).append(id)
	cartas_cambiadas.emit(bando)
	return false


# Pasa la carta i de la bandeja al inventario, si hay sitio.
func sacar_de_bandeja(bando: String, i: int) -> bool:
	var lista: Array = bandeja[bando]
	if i < 0 or i >= lista.size() or not hay_hueco_carta(bando):
		return false
	var id: String = lista[i]
	lista.remove_at(i)
	return guardar_carta(bando, id)


# La carta 'id' al inventario si esperaba en la bandeja. false si no cabe.
func asegurar_en_inventario(bando: String, id: String) -> bool:
	var i: int = (bandeja[bando] as Array).rfind(id)
	return i < 0 or sacar_de_bandeja(bando, i)


# Para usar una de la bandeja: pasa a la mano aunque no quepa. Si al final
# no se usa, apartar_sobrantes la devuelve.
func traer_a_la_mano(bando: String, id: String) -> void:
	var i: int = (bandeja[bando] as Array).rfind(id)
	if i < 0 or id in (cartas[bando] as Array):
		return
	(bandeja[bando] as Array).remove_at(i)
	(cartas[bando] as Array).append(id)
	cartas_cambiadas.emit(bando)


func apartar_sobrantes(bando: String) -> void:
	var mano: Array = cartas[bando]
	if mano.size() <= HUECOS_CARTAS:
		return
	while mano.size() > HUECOS_CARTAS:
		(bandeja[bando] as Array).append(mano.pop_back())
	cartas_cambiadas.emit(bando)


# Vende una carta 'id': la de la bandeja o, si no, la del inventario.
func vender_una(bando: String, id: String) -> bool:
	var i: int = (bandeja[bando] as Array).rfind(id)
	if i < 0:
		return vender_carta(bando, (cartas[bando] as Array).rfind(id)) > 0
	(bandeja[bando] as Array).remove_at(i)
	ganar(bando, venta_carta(id))
	cartas_cambiadas.emit(bando)
	return true


# Lo que dan todas las de la bandeja.
func valor_bandeja(bando: String) -> int:
	var total: int = 0
	for id: String in bandeja[bando]:
		total += venta_carta(id)
	return total


func vender_bandeja(bando: String) -> int:
	var cobro: int = valor_bandeja(bando)
	(bandeja[bando] as Array).clear()
	if cobro > 0:
		ganar(bando, cobro)
	cartas_cambiadas.emit(bando)
	return cobro


static func venta_carta(id: String) -> int:
	var c: CartaDef = Catalogo.carta(id)
	return int(VENTA_CARTA.get(c.rareza if c != null else "comun", 5))


func vender_carta(bando: String, indice: int) -> int:
	var id: String = quitar_carta(bando, indice)
	if id == "":
		return 0
	var cobro: int = venta_carta(id)
	ganar(bando, cobro)
	return cobro


static func precio_venta(id: String) -> int:
	var p: PiezaDef = Catalogo.pieza(id)
	return maxi(1, roundi((p.precio if p != null else 0) * PARTE_VENTA))


func vender(bando: String, indice: int) -> int:
	if indice < 0 or indice >= items(bando).size():
		return 0
	var id: String = items(bando)[indice]
	items(bando).remove_at(indice)
	var cobro: int = precio_venta(id)
	ganar(bando, cobro)
	inventario_cambiado.emit(bando)
	return cobro


func puede_desplegar_mas(bando: String) -> bool:
	return int(despliegues[bando]) < int(limite_despliegues[bando])


# Donde podria ir una pieza de ese tipo ahora mismo: alrededor del rey y de
# cada abanderado propio.
static func casillas_despliegue(t: TableroEstado, bando: String, tipo: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var rey: Vector2i = t.rey_de(bando)
	var centros: Array[Vector2i] = []
	if rey != Vector2i(-1, -1):
		centros.append(rey)   # sin rey (Rex Moritur) solo quedan los abanderados
	for c: Vector2i in t.casillas_de(bando):
		if t.pieza_en(c).tipo == "abanderado":
			centros.append(c)
	var rival: String = Bando.contrario(bando)
	for centro: Vector2i in centros:
		for dy: int in [-1, 0, 1]:
			for dx: int in [-1, 0, 1]:
				var c: Vector2i = centro + Vector2i(dx, dy)
				if (dx == 0 and dy == 0) or c in out or not t.transitable(c) or t.hay_pieza(c):
					continue
				if tipo == "peon" and not _en_su_mitad(t, bando, c):
					continue
				if Movimientos.casilla_amenazada(t, c, rival):
					continue
				out.append(c)
	return out


static func _en_su_mitad(t: TableroEstado, bando: String, c: Vector2i) -> bool:
	var mitad: int = floori(t.alto / 2.0)
	return c.y >= mitad if bando == Bando.BLANCAS else c.y < mitad


# Saca la pieza 'indice' del inventario y la pone en 'casilla'. No mira de
# quien es el turno: eso lo hace Combate.desplegar.
func desplegar(t: TableroEstado, bando: String, indice: int, casilla: Vector2i) -> bool:
	if indice < 0 or indice >= items(bando).size() or not puede_desplegar_mas(bando):
		return false
	var id: String = items(bando)[indice]
	if not casilla in casillas_despliegue(t, bando, id):
		return false
	items(bando).remove_at(indice)
	despliegues[bando] = int(despliegues[bando]) + 1
	var p: Pieza = t.colocar(casilla, id, bando)
	p.recien_desplegada = true
	inventario_cambiado.emit(bando)
	return true
