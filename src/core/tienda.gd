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
# =========================================================

signal escaparate_cambiado

const HUECOS := 3
const TOPE_DOBLADOS := 12

var ronda_final: int = 30
var huecos: Array[String] = ["", "", ""]   # id de pieza, "" = comprado
var rerolls_este_turno: int = 0
var rng := RandomNumberGenerator.new()


func _init(semilla: int = -1) -> void:
	if semilla >= 0:
		rng.seed = semilla
	else:
		rng.randomize()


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
		huecos[i] = _sortear(ronda, vetadas)
		vetadas.append(huecos[i])
	escaparate_cambiado.emit()


func al_empezar_turno_jugador(ronda: int) -> void:
	rerolls_este_turno = 0
	tirar(ronda)


func precio(i: int) -> int:
	var p: PiezaDef = Catalogo.pieza(huecos[i]) if huecos[i] != "" else null
	return p.precio if p != null else 0


func precio_reroll() -> int:
	var base: int = Catalogo.tienda().precio_reroll
	return base * int(pow(2.0, float(mini(rerolls_este_turno, TOPE_DOBLADOS))))


func comprar(i: int, eco: Economia, bando: String) -> bool:
	if i < 0 or i >= HUECOS or huecos[i] == "":
		return false
	if not eco.comprar(bando, huecos[i], precio(i)):
		return false
	huecos[i] = ""
	escaparate_cambiado.emit()
	return true


func reroll(eco: Economia, bando: String, ronda: int) -> bool:
	if not eco.pagar(bando, precio_reroll()):
		return false
	rerolls_este_turno += 1
	tirar(ronda)
	return true


func _sortear(ronda: int, vetadas: Array[String]) -> String:
	var p: Dictionary = pesos(ronda)
	# Rarezas sin nada que ofrecer (o todo vetado) no entran en el sorteo.
	var candidatas: Dictionary = {}
	var total: float = 0.0
	for r: String in Rareza.ORDEN:
		var libres: Array[String] = []
		for id: String in ofertables(r):
			if not id in vetadas:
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
