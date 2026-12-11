class_name Combate
extends RefCounted

# =========================================================
#  COMBATE: junta tablero, turno y tormenta y aplica las reglas de la partida.
#  Es lo que la escena de combate (fase 4) y la IA (fase 5) usaran. No sabe
#  nada de nodos: todo lo visible sale por senales.
#
#  Fin de partida:
#  - Rey capturado o tragado por la tormenta: pierde ese bando. Los dos: tablas.
#  - Sin jugada legal y en jaque: mate.
#  - Sin jugada legal y SIN jaque (ahogado): NO son tablas. Ese bando pierde
#    el turno y la partida sigue, para que ahogar al rey rival no salve la
#    partida a un turno de que la tormenta se lo lleve.
#    Solo hay tablas si NINGUNO de los dos puede mover.
#  - Dar jaque cierra el turno de quien lo da, para que un jaque no se encadene
#    con movimientos extra. Es una lista para poder aplicarlo a cualquier bando;
#    de momento solo a las blancas.
# =========================================================

signal jugada_hecha(desde: Vector2i, hasta: Vector2i, capturada: Pieza)
signal coronada(casilla: Vector2i, pieza: Pieza)
signal turno_cambiado(numero: int, bando: String)
signal ahogado(bando: String)
signal terminado(ganador: String, motivo: String)
signal desplegada(casilla: Vector2i, pieza: Pieza)

const MOTIVO_MATE := "mate"
const MOTIVO_REY_CAIDO := "rey_caido"
const MOTIVO_TORMENTA := "tormenta"
const MOTIVO_TABLAS := "tablas"

var tablero: TableroEstado
var turno: Turno
var tormenta: Tormenta = Tormenta.new()
var economia: Economia = Economia.new()
var tienda: Tienda = Tienda.new()
var jaque_cierra_turno_de: Array[String] = [Bando.BLANCAS]
# En que se convierte un peon al coronar (la carta Promocion Exclusiva lo
# cambia a arconte).
var corona_a: String = "reina"

var acabado: bool = false
var ganador: String = ""   # "" con tablas
var motivo: String = ""


func _init(p_tablero: TableroEstado, p_turno: Turno = null) -> void:
	tablero = p_tablero
	turno = p_turno if p_turno != null else Turno.new()


# Arranca el primer turno: oro, despliegues y escaparate. Llamarlo una vez,
# despues de configurar economia y tienda (el rey de cada bando, semillas...).
func empezar() -> void:
	_al_empezar_turno()
	turno_cambiado.emit(turno.numero, turno.bando)


# Casillas a las que puede ir ahora la pieza de 'desde' (vacio si no le toca).
func jugadas(desde: Vector2i) -> Array[Vector2i]:
	if acabado:
		return []
	var p: Pieza = tablero.pieza_en(desde)
	if p == null or p.bando != turno.bando or p.recien_desplegada or not turno.puede_mover_tipo(p.tipo):
		return []
	return Movimientos.legales(tablero, desde)


func jugar(desde: Vector2i, hasta: Vector2i) -> bool:
	if not hasta in jugadas(desde):
		return false
	var p: Pieza = tablero.pieza_en(desde)
	var quien: String = p.bando
	turno.gastar(p.tipo)
	var capturada: Pieza = Movimientos.aplicar(tablero, desde, hasta)
	jugada_hecha.emit(desde, hasta, capturada)
	if p.tipo == "peon" and Movimientos.corona_en(tablero, quien, hasta):
		p.tipo = corona_a
		coronada.emit(hasta, p)

	var rival: String = Bando.contrario(quien)
	if _revisar_fin(rival):
		return true
	if quien in jaque_cierra_turno_de and Movimientos.en_jaque(tablero, rival):
		terminar_turno()
	elif not turno.queda_algo_util(tablero):
		terminar_turno()
	return true


# Pieza del inventario al tablero. No gasta movimiento, pero cuenta para el
# tope de despliegues del turno, y la pieza no se mueve hasta el siguiente.
func desplegar(indice: int, casilla: Vector2i) -> bool:
	if acabado:
		return false
	var bando: String = turno.bando
	if not economia.desplegar(tablero, bando, indice, casilla):
		return false
	desplegada.emit(casilla, tablero.pieza_en(casilla))
	_revisar_fin(Bando.contrario(bando))
	return true


func casillas_despliegue(indice: int) -> Array[Vector2i]:
	var bando: String = turno.bando
	var inv: Array = economia.items(bando)
	if acabado or indice < 0 or indice >= inv.size() or not economia.puede_desplegar_mas(bando):
		return []
	return Economia.casillas_despliegue(tablero, bando, String(inv[indice]))


# El boton de fin de turno, y lo que usan el jaque, el ahogado y el paso solo.
func terminar_turno() -> void:
	if acabado:
		return
	turno.pasar()
	_al_empezar_turno()
	if turno.bando == Bando.BLANCAS and tormenta.al_empezar_ronda(tablero, turno.numero):
		if _revisar_reyes():
			return
	turno_cambiado.emit(turno.numero, turno.bando)
	_revisar_fin(turno.bando)


# Mira si 'bando' ha perdido o esta ahogado. Devuelve true si se acabo.
func _revisar_fin(bando: String) -> bool:
	if _revisar_reyes():
		return true
	if Movimientos.tiene_jugada(tablero, bando):
		return false
	if Movimientos.en_jaque(tablero, bando):
		_acabar(Bando.contrario(bando), MOTIVO_MATE)
		return true
	if not Movimientos.tiene_jugada(tablero, Bando.contrario(bando)):
		_acabar("", MOTIVO_TABLAS)
		return true
	# El aviso solo al bando al que le toca: tras una jugada se revisa tambien
	# al rival, y avisarle en mitad del turno ajeno lo repetiria. Quien escuche
	# decide: la IA pasa sola; el jugador aun puede desplegar o jugar cartas y
	# tiene el boton de fin de turno.
	if bando == turno.bando:
		ahogado.emit(bando)
	return false


func _revisar_reyes() -> bool:
	var blancas: bool = tablero.rey_de(Bando.BLANCAS) != Vector2i(-1, -1)
	var negras: bool = tablero.rey_de(Bando.NEGRAS) != Vector2i(-1, -1)
	if blancas and negras:
		return false
	var por_tormenta: bool = tormenta.activa
	if blancas:
		_acabar(Bando.BLANCAS, MOTIVO_TORMENTA if por_tormenta else MOTIVO_REY_CAIDO)
	elif negras:
		_acabar(Bando.NEGRAS, MOTIVO_TORMENTA if por_tormenta else MOTIVO_REY_CAIDO)
	else:
		_acabar("", MOTIVO_TABLAS)
	return true


func _al_empezar_turno() -> void:
	var bando: String = turno.bando
	for c: Vector2i in tablero.casillas_de(bando):
		tablero.pieza_en(c).recien_desplegada = false
	economia.al_empezar_turno(bando)
	if bando == Bando.BLANCAS:
		tienda.al_empezar_turno_jugador(turno.numero)


func _acabar(p_ganador: String, p_motivo: String) -> void:
	acabado = true
	ganador = p_ganador
	motivo = p_motivo
	terminado.emit(ganador, motivo)
