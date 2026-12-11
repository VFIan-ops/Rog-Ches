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
#  - Movimientos EXTRA de cartas y reyes, que valen para cualquier pieza.
#
#  Una ronda = blancas y luego negras. El numero sube al volver a blancas.
# =========================================================

signal turno_cambiado(numero: int, bando: String)

# Piezas comunes. En la fase 3 saldra de los datos (PiezaDef.rareza). Las
# previstas: peon, peon_chino, asesino, abanderado, lobo.
static var comunes: Array[String] = ["peon"]

var numero: int = 1
var bando: String = Bando.BLANCAS
var normales_por_turno: int = 1

var normales: int = 0
var extras: int = 0
var infanteria_libre: bool = false


func _init(p_numero: int = 1, p_bando: String = Bando.BLANCAS) -> void:
	numero = p_numero
	bando = p_bando
	_reponer()


static func es_comun(tipo: String) -> bool:
	return tipo in comunes


# ¿Le queda algo con lo que mover una pieza de ese tipo?
func puede_mover_tipo(tipo: String) -> bool:
	if es_comun(tipo):
		return infanteria_libre or extras > 0
	return normales > 0 or extras > 0


# Apunta una jugada de ese tipo. Las comunes gastan antes la infanteria y luego
# un extra; las demas gastan antes el normal y guardan los extras.
func gastar(tipo: String) -> void:
	assert(puede_mover_tipo(tipo), "no queda movimiento para %s" % tipo)
	if es_comun(tipo):
		if infanteria_libre:
			infanteria_libre = false
		else:
			extras -= 1
	elif normales > 0:
		normales -= 1
	else:
		extras -= 1


func dar_extras(n: int = 1) -> void:
	extras += n


# ¿Queda algo que se pueda usar DE VERDAD en este tablero? Si no, el turno
# pasa solo. Recoge dos reglas: si solo queda el normal y ninguna
# pieza no comun puede moverse, el normal se tira; y el turno espera a la
# infanteria solo si queda una comun que pueda moverse.
func queda_algo_util(t: TableroEstado) -> bool:
	if extras > 0 and Movimientos.tiene_jugada(t, bando):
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
	infanteria_libre = true
