class_name Turno
extends RefCounted

# =========================================================
#  TURNO: de quien es y que movimientos le quedan. Sin nodos ni interfaz.
#
#  Cada turno un bando tiene:
#  - UN movimiento normal, solo para piezas que NO son comunes.
#  - El movimiento de INFANTERIA, gratis, solo para piezas comunes. Con un
#    solo movimiento nadie gastaria el suyo en una comun; y las comunes no
#    pueden usar el normal para que no haya turnos con dos jugadas de comunes.
#    El Toque de Corneta da otro mas ese turno y deja moverse a las comunes
#    que se acaban de desplegar.
#  - Movimientos EXTRA de cartas y reyes, que valen para cualquier pieza.
#  - Extras DE CABALLO (Rey Caballero, la carga): solo para caballos.
#
#  Una ronda = blancas y luego negras. El numero sube al volver a blancas.
# =========================================================

signal turno_cambiado(numero: int, bando: String)

var numero: int = 1
var bando: String = Bando.BLANCAS
var normales_por_turno: int = 1

var normales: int = 0
var extras: int = 0
var infanteria_libre: bool = false
var extras_infanteria: int = 0   # solo mientras infanteria_libre: se gastan antes
var corneta: bool = false        # las comunes recien desplegadas pueden moverse
var extras_caballo: int = 0


func _init(p_numero: int = 1, p_bando: String = Bando.BLANCAS) -> void:
	numero = p_numero
	bando = p_bando
	_reponer()


# Comun = rareza comun en los datos (datos/piezas). No hay otra lista que
# mantener a mano.
static func es_comun(tipo: String) -> bool:
	return Catalogo.es_comun(tipo)


# ¿Le queda algo con lo que mover una pieza de ese tipo?
func puede_mover_tipo(tipo: String) -> bool:
	if es_comun(tipo):
		return infanteria_libre or extras > 0
	return normales > 0 or extras > 0 or (extras_caballo > 0 and es_caballo(tipo))


static func es_caballo(tipo: String) -> bool:
	return tipo == "caballo" or tipo.begins_with("caballo_")


# Apunta una jugada de ese tipo. Las comunes gastan antes la infanteria y luego
# un extra; las demas gastan antes el normal y guardan los extras.
func gastar(tipo: String) -> void:
	assert(puede_mover_tipo(tipo), "no queda movimiento para %s" % tipo)
	if es_comun(tipo):
		if extras_infanteria > 0:
			extras_infanteria -= 1
		elif infanteria_libre:
			infanteria_libre = false
		else:
			extras -= 1
	elif normales > 0:
		normales -= 1
	elif extras_caballo > 0 and es_caballo(tipo):
		extras_caballo -= 1
	else:
		extras -= 1


func dar_extras(n: int = 1) -> void:
	extras += n


# Un movimiento de infanteria de mas, tanto si ya se ha gastado el del turno
# como si no.
func dar_infanteria() -> void:
	if infanteria_libre:
		extras_infanteria += 1
	infanteria_libre = true


# ¿Queda algo que se pueda usar DE VERDAD en este tablero? Si no, el turno
# pasa solo. Recoge dos reglas: si solo queda el normal y ninguna
# pieza no comun puede moverse, el normal se tira; y el turno espera a la
# infanteria solo si queda una comun que pueda moverse.
func queda_algo_util(t: TableroEstado) -> bool:
	if extras > 0 and Movimientos.tiene_jugada(t, bando):
		return true
	if extras_caballo > 0 and Movimientos.tiene_jugada(t, bando, es_caballo):
		return true
	if normales > 0 and Movimientos.tiene_jugada(t, bando, func(tipo: String) -> bool: return not es_comun(tipo)):
		return true
	if infanteria_libre and Movimientos.tiene_jugada(t, bando, es_comun):
		return true
	return false


func pasar() -> void:
	if bando == Bando.BLANCAS:
		bando = Bando.NEGRAS
	else:
		bando = Bando.BLANCAS
		numero += 1
	_reponer()
	turno_cambiado.emit(numero, bando)


func _reponer() -> void:
	normales = normales_por_turno
	extras = 0
	extras_caballo = 0
	extras_infanteria = 0
	corneta = false
	infanteria_libre = true
