class_name Tienda
extends RefCounted

# =========================================================
#  TIENDA de piezas del jugador: tres huecos y el reroll.
#
#  - El escaparate cambia UNA vez por ronda, al empezar el turno de las
#    blancas: cambiando dos veces por ronda no da tiempo a decidir.
#  - La rareza se sortea con pesos que van de la tabla de INICIO a la FINAL
#    entre la ronda 1 y la de la tormenta (datos/tienda.tres).
#  - Sin repetidas en el mismo escaparate.
#  - El reroll cuesta el doble cada vez (10, 20, 40...) y vuelve a la base
#    cada turno: si no, con oro de sobra se aprieta hasta que sale lo que
#    quieres. Tope de 12 doblados.
#  - SOBRES: dos huecos mas, que cambian con el escaparate. Que
#    sobre sale va de la tabla de INICIO a la FINAL como las piezas;
#    "theme_pack" es uno de los tematicos al azar. Al comprarlo las cartas van
#    a tu inventario de cartas; las que no caben, a la bandeja. Solo salen
#    cartas que ya funcionan (Cartas.IMPLEMENTADAS).
#  - EVENTOS: al empezar tu turno, una de las bajas de la ronda puede volver
#    a la tienda a mitad de precio: CAIDO (la mas cara de las tuyas, en el
#    primer hueco) y DESERTOR (la mas cara del rival, en el segundo). Aguanta
#    los cambios de escaparate de ese turno.
#  - El MERCADO NEGRO (Mercado): un trueque de piezas al lado de los sobres.
# =========================================================

signal escaparate_cambiado
signal vendida(id: String)      # una pieza del escaparate
signal cambiada                 # un reroll

const HUECOS := 3
const TOPE_DOBLADOS := 12
const HUECOS_SOBRE := 2

var ronda_final: int = 30
var huecos: Array[String] = ["", "", ""]   # id de pieza, "" = comprado
var rerolls_este_turno: int = 0
# Rey Vidente: el primer reroll de cada turno no cuesta nada.
var primer_reroll_gratis: bool = false
var rng := RandomNumberGenerator.new()
var sobres: Array[String] = ["", ""]     # id de sobre, "" = comprado
# Rebajas de cartas (las pone Combate): descuento en tanto por uno
# (Regateadores) y rebaja fija (Broche). gratis: hueco regalado (Mercader de
# Sombras), que se queda hasta que se compre.
var descuento: float = 0.0
var rebaja: int = 0
var gratis: Array[bool] = [false, false, false]
# Los eventos de este turno: hueco -> [evento, id de pieza].
const EVENTO_HUECO := {"caido": 0, "desertor": 1}
const EVENTO_PRECIO := 0.5
const EVENTO_PROB := 0.10
var ofertas: Dictionary = {}
# El mercado negro: si esta abierto y su trueque ({} = ya hecho). Ver Mercado.
var mercado: bool = false
var trueque: Dictionary = {}
var rng_eventos := RandomNumberGenerator.new()
# Los sobres tiran de otro dado: asi no cambian las piezas de una semilla.
var rng_sobres := RandomNumberGenerator.new()
# Rival de la run: sus piezas favoritas salen mas a menudo y no
# ofrece nada por encima de su rareza maxima (-1 = sin tope).
var favoritas: Array[String] = []
var rareza_max: int = -1
const PROB_FAVORITA := 0.35
# Tu equipo en la run: las piezas que puede ofrecer y las cartas
# que pueden salir en los sobres. Vacio = todo.
var permitidas: Array[String] = []
var mazo: Array[String] = []
var rey_del_mazo: String = ""   # con run, filtra también por sus piezas permitidas


func _init(semilla: int = -1) -> void:
	if semilla >= 0:
		rng.seed = semilla
		rng_sobres.seed = semilla + 7919
		rng_eventos.seed = semilla + 104729
	else:
		rng.randomize()
		rng_sobres.randomize()
		rng_eventos.randomize()


# Piezas que puede ofrecer: en tienda y con movimiento ya programado.
static func ofertables(rareza: String) -> Array[String]:
	var out: Array[String] = []
	for p: PiezaDef in Catalogo.de_rareza("piezas", rareza):
		if p.en_tienda and p.id in Movimientos.TIPOS:
			out.append(p.id)
	return out


func pesos(ronda: int) -> Dictionary:
	var reglas: ReglasTienda = Catalogo.tienda()
	var t: float = clampf(float(ronda - 1) / float(maxi(ronda_final - 1, 1)), 0.0, 1.0)
	var out: Dictionary = {}
	for r: String in Rareza.ORDEN:
		out[r] = lerpf(float(reglas.pesos_rareza_inicio.get(r, 0.0)), float(reglas.pesos_rareza_final.get(r, 0.0)), t)
	return out


func tirar(ronda: int) -> void:
	var vetadas: Array[String] = []
	for i: int in HUECOS:
		if gratis[i] and huecos[i] != "":
			continue   # lo del Mercader espera a que lo compres
		gratis[i] = false
		huecos[i] = ofertas[i][1] if ofertas.has(i) else _sortear(ronda, vetadas)
		vetadas.append(huecos[i])
	for i: int in HUECOS_SOBRE:
		sobres[i] = sobre_al_azar(ronda)
	escaparate_cambiado.emit()


# Las bajas de la ronda (evento -> tipos) que vuelven este turno.
func tomar_eventos(bajas: Dictionary, probabilidad: float = EVENTO_PROB) -> void:
	ofertas.clear()
	for evento: String in EVENTO_HUECO:
		var mejor: PiezaDef = null
		for tipo: String in bajas.get(evento, []):
			var p: PiezaDef = Catalogo.pieza(tipo)
			if p != null and p.en_tienda and (mejor == null or p.precio > mejor.precio):
				mejor = p
		if mejor != null and rng_eventos.randf() < probabilidad:
			ofertas[EVENTO_HUECO[evento]] = [evento, mejor.id]


# El evento de lo que hay en ese hueco, o "".
func evento_en(i: int) -> String:
	return ofertas[i][0] if ofertas.has(i) and huecos[i] == ofertas[i][1] and not gratis[i] else ""


func al_empezar_turno_jugador(ronda: int) -> void:
	rerolls_este_turno = 0
	tirar(ronda)


func precio(i: int) -> int:
	var p: PiezaDef = Catalogo.pieza(huecos[i]) if huecos[i] != "" else null
	if p == null or gratis[i]:
		return 0
	return rebajado(ceili(p.precio * EVENTO_PRECIO) if evento_en(i) != "" else p.precio)


func rebajado(precio_base: int) -> int:
	return maxi(1, roundi(precio_base * (1.0 - descuento)) - rebaja)


func precio_reroll() -> int:
	var base: int = Catalogo.tienda().precio_reroll
	var pagados: int = rerolls_este_turno
	if primer_reroll_gratis:
		if rerolls_este_turno == 0:
			return 0
		pagados -= 1
	return base * int(pow(2.0, float(mini(pagados, TOPE_DOBLADOS))))


func comprar(i: int, eco: Economia, bando: String) -> bool:
	if i < 0 or i >= HUECOS or huecos[i] == "":
		return false
	if not eco.comprar(bando, huecos[i], precio(i)):
		return false
	if evento_en(i) != "":
		ofertas.erase(i)
	var id: String = huecos[i]
	huecos[i] = ""
	gratis[i] = false
	escaparate_cambiado.emit()
	vendida.emit(id)
	return true


func reroll(eco: Economia, bando: String, ronda: int) -> bool:
	if not eco.pagar(bando, precio_reroll()):
		return false
	rerolls_este_turno += 1
	tirar(ronda)
	cambiada.emit()
	return true


func _sortear(ronda: int, vetadas: Array[String]) -> String:
	var p: Dictionary = pesos(ronda)
	# Rarezas sin nada que ofrecer (o todo vetado) no entran en el sorteo.
	if not favoritas.is_empty() and rng.randf() < PROB_FAVORITA:
		var libres_fav: Array[String] = []
		for id: String in favoritas:
			if not id in vetadas and Catalogo.pieza(id) != null and Catalogo.pieza(id).en_tienda:
				libres_fav.append(id)
		if not libres_fav.is_empty():
			return libres_fav[rng.randi() % libres_fav.size()]
	var candidatas: Dictionary = {}
	var total: float = 0.0
	for r: String in Rareza.ORDEN:
		if rareza_max >= 0 and Rareza.indice(r) > rareza_max:
			continue
		var libres: Array[String] = []
		for id: String in ofertables(r):
			if not id in vetadas and (permitidas.is_empty() or id in permitidas):
				libres.append(id)
		if libres.is_empty() or float(p[r]) <= 0.0:
			continue
		candidatas[r] = libres
		total += float(p[r])
	if candidatas.is_empty():
		return ""
	var tiro: float = rng.randf() * total
	for r: String in candidatas:
		tiro -= float(p[r])
		if tiro <= 0.0:
			return (candidatas[r] as Array[String])[rng.randi() % (candidatas[r] as Array[String]).size()]
	var ultima: Array[String] = candidatas.values().back()
	return ultima[rng.randi() % ultima.size()]


# ------------------------------------------------------------ sobres

func sobre_al_azar(ronda: int) -> String:
	var reglas: ReglasTienda = Catalogo.tienda()
	var t: float = clampf(float(ronda - 1) / float(maxi(ronda_final - 1, 1)), 0.0, 1.0)
	var total: float = 0.0
	var pesos_sobre: Dictionary = {}
	for k: String in reglas.pesos_sobre_inicio:
		pesos_sobre[k] = lerpf(float(reglas.pesos_sobre_inicio[k]), float(reglas.pesos_sobre_final.get(k, 0.0)), t)
		total += float(pesos_sobre[k])
	var tiro: float = rng_sobres.randf() * total
	var elegido: String = "starter_pack"
	for k: String in pesos_sobre:
		tiro -= float(pesos_sobre[k])
		if tiro <= 0.0:
			elegido = k
			break
	if elegido == "theme_pack":
		var temas: Array[String] = []
		for id: String in Catalogo.todos("sobres"):
			if Catalogo.sobre(id).tematico:
				temas.append(id)
		temas.sort()
		elegido = temas[rng_sobres.randi_range(0, temas.size() - 1)]
	return elegido


func precio_sobre(i: int) -> int:
	var s: SobreDef = Catalogo.sobre(sobres[i]) if sobres[i] != "" else null
	return rebajado(s.precio) if s != null else 0


# Compra el sobre del hueco i. Devuelve las cartas que traia ([] si no se ha
# podido: sin oro o con cartas esperando en la bandeja).
func comprar_sobre(i: int, eco: Economia, bando: String) -> Array[String]:
	if i < 0 or i >= HUECOS_SOBRE or sobres[i] == "" or not (eco.bandeja[bando] as Array).is_empty():
		return []
	if not eco.pagar(bando, precio_sobre(i)):
		return []
	var cartas: Array[String] = _abrir_para_el_equipo(sobres[i])
	sobres[i] = ""
	_entregar(eco, bando, cartas)
	escaparate_cambiado.emit()
	return cartas


# Fortuna: el sobre 'id' (uno al azar, sobre_al_azar), gratis.
func abrir_sobre_gratis(eco: Economia, bando: String, id: String) -> Array[String]:
	var cartas: Array[String] = _abrir_para_el_equipo(id)
	_entregar(eco, bando, cartas)
	return cartas


# Al inventario; las que no caben, a la bandeja.
func _entregar(eco: Economia, bando: String, cartas: Array[String]) -> void:
	for id: String in cartas:
		eco.guardar_o_apartar(bando, id)


func _abrir_para_el_equipo(id: String) -> Array[String]:
	var equipo: Array[String] = []
	if rey_del_mazo != "":
		equipo = permitidas
	return abrir(id, rng_sobres, mazo, equipo, rey_del_mazo)


# Las cartas de un sobre: la primera con su garantia (rareza minima o una
# de su tema), sin repetir dentro del sobre si se puede. Con 'mazo' (la
# run) solo salen cartas de ahi; si de ahi no sale nada, cualquiera.
static func abrir(id: String, dado: RandomNumberGenerator, mazo_permitido: Array[String] = [],
		equipo: Array[String] = [], rey: String = "") -> Array[String]:
	var s: SobreDef = Catalogo.sobre(id)
	var out: Array[String] = []
	if s == null:
		return out
	var admisibles: Array[String] = Cartas.IMPLEMENTADAS.filter(
		func(carta: String) -> bool: return Catalogo.carta(carta).encaja_en_equipo(equipo, rey))
	var del_mazo: Array[String] = admisibles.filter(func(carta: String) -> bool: return carta in mazo_permitido)
	if del_mazo.is_empty():
		del_mazo = admisibles
	for i: int in s.num_cartas:
		var carta: String = _sacar_carta(s, dado, s.garantia if i == 0 else "", s.tematico and i == 0, out, del_mazo)
		if carta == "" and del_mazo != admisibles:
			carta = _sacar_carta(s, dado, s.garantia if i == 0 else "", s.tematico and i == 0, out, admisibles)
		if carta != "":
			out.append(carta)
	return out


static func _sacar_carta(s: SobreDef, dado: RandomNumberGenerator, minimo: String, de_su_tema: bool, ya: Array[String], admisibles: Array[String]) -> String:
	var por_rareza: Dictionary = {}
	var total: float = 0.0
	for r: String in Rareza.ORDEN:
		if minimo != "" and Rareza.indice(r) < Rareza.indice(minimo):
			continue
		var peso: float = float(s.probabilidades.get(r, 0.0))
		if peso <= 0.0 and minimo == "":
			continue
		var lista: Array = []
		for cd: CartaDef in Catalogo.de_rareza("cartas", r):
			if not cd.id in admisibles:
				continue
			if de_su_tema and not _es_de_su_tema(s, cd):
				continue
			lista.append(cd)
		if lista.is_empty():
			continue
		por_rareza[r] = lista
		total += maxf(peso, 1.0)
	if por_rareza.is_empty():
		return _sacar_carta(s, dado, "", false, ya, admisibles) if (minimo != "" or de_su_tema) else ""
	var tiro: float = dado.randf() * total
	var rareza: String = por_rareza.keys().back()
	for r: String in por_rareza:
		tiro -= maxf(float(s.probabilidades.get(r, 0.0)), 1.0)
		if tiro <= 0.0:
			rareza = r
			break
	# dentro de la rareza, las de las etiquetas del sobre pesan mas
	var cartas: Array = por_rareza[rareza]
	var pesos_etiqueta: Array[float] = []
	var suma: float = 0.0
	for cd: CartaDef in cartas:
		var w: float = 0.05 if cd.id in ya else 1.0
		for e: String in cd.etiquetas:
			w *= float(s.pesos_etiqueta.get(e, 1.0))
		pesos_etiqueta.append(w)
		suma += w
	var tiro2: float = dado.randf() * suma
	for k: int in cartas.size():
		tiro2 -= pesos_etiqueta[k]
		if tiro2 <= 0.0:
			return (cartas[k] as CartaDef).id
	return (cartas.back() as CartaDef).id


static func _es_de_su_tema(s: SobreDef, cd: CartaDef) -> bool:
	for e: String in cd.etiquetas:
		if s.pesos_etiqueta.has(e):
			return true
	return false
