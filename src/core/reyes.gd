class_name Reyes
extends RefCounted

# =========================================================
#  REYES: lo que hace cada clase de rey en la partida, sin nodos.
#  Los datos (nombre, oro, textos) estan en datos/reyes/*.tres (ReyDef). El
#  movimiento del rey esta en Movimientos._rey, porque cuenta para el jaque.

#
#  Movimiento con algo mas:
#  - bastion (Fortaleza): al moverse empuja a los de alrededor (como la torre
#    bastion).
#  - guerrero (Verdugo): en vez de moverse mata a un rival de al lado.
#  - arquero (Vidente): en vez de moverse dispara a 2 casillas (recto o
#    diagonal, por encima de lo que haya).
#    Los dos, un turno si y otro no (CADENCIA_ATAQUE): si pudieran cada turno
#    limpiarian justo a las piezas que vienen a dar mate.
#  - pegaso (Jinete): si el rey captura, gana un movimiento extra.
#
#  Pasivas:
#  - interes (Avaro): al empezar tu turno, +1 de oro por cada 10 (max. +8),
#    antes del ingreso.
#  - tres_despliegues (Horda): 3 despliegues por turno.
#  - evolucion_gratis (Alquimista): cada 5 turnos tuyos evoluciona tu pieza de
#    menos valor que pueda evolucionar.
#  - carga (Caballero): cada 3 turnos tuyos, un movimiento extra por caballo,
#    solo para caballos.
#  - proteger_aleatoria (Fortaleza): al empezar tu turno protege a una pieza
#    tuya al azar (no el rey, ni la misma dos turnos seguidos).
#  - torres_guardia (Baluarte): la torre que mueves queda protegida hasta tu
#    siguiente turno.
#  - helada_real (Emperador): el rey congela a los rivales de al lado al
#    moverse.
#  - amenaza_venenosa (Enjambre): lo que amenaza tu rey envenena como una
#    arana (Habilidades._veneno_de_arana).
#  - alfiles_fantasma (Hereje): tus alfiles atraviesan piezas (Movimientos).
#  - caballos_evolucionados (Jinete): el caballo que despliegas sale
#    evolucionado (uno de los cuatro al azar).
#  - revivir_peon (Nigromante): cada segunda pieza que pierdes vuelve como
#    peon junto a tu rey.
#  - sed_de_sangre (Verdugo): cada 3 capturas, un movimiento extra.
#  - anular_gambit (Vidente): el primer reroll de cada turno es gratis, y al
#    empezar anula un gambit del rival al azar (Gambits).
#  - tres_gambits (Soberano): lleva 3 gambits en vez de 2 (Gambits).
#
#  Protegida = no se puede capturar ni ejecutar ni tirar del tablero. Dura
#  hasta que a su bando le vuelve el turno. El veneno si la mata.
# =========================================================

const CADENCIA_ATAQUE := 2
const INTERES_CADA := 10
const INTERES_TOPE := 8
const CARGA_CADA := 3
const EVOLUCION_CADA := 5
const SED_CAPTURAS := 3
const NIGROMANTE_BAJAS := 2
const DESPLIEGUES_HORDA := 3

const SIN_CASILLA := Vector2i(-1, -1)

const GOLPE := "golpe"       # rey guerrero
const DISPARO := "disparo"   # rey arquero

const TORRES: Array[String] = ["torre", "torre_ornamentada", "torre_bastion"]
const CABALLOS_EVOLUCIONADOS: Array[String] = [
	"caballo_guerrero", "caballo_arquero", "caballo_torre", "caballo_alfil",
]
# En que evoluciona cada pieza. Una lista =
# una al azar. Las que no estan son tope.
const EVOLUCIONES := {
	"peon": ["caballo", "torre_ornamentada", "baby_alfil"],
	"asesino": ["caballo", "torre_ornamentada", "baby_alfil"],
	"peon_chino": ["caballo", "torre_ornamentada", "baby_alfil"],
	"caballo": ["caballo_guerrero", "caballo_arquero", "caballo_torre", "caballo_alfil"],
	"torre_ornamentada": "torre",
	"baby_alfil": "alfil",
	"alfil": "emperador",
	"torre": "torre_bastion",
	"bruja": "reina",
	"arana": "reina",
	"rosa_de_los_vientos": "reina",
	"reina": "arconte",
}


static func interes(oro: int) -> int:
	return clampi(floori(float(oro) / INTERES_CADA), 0, INTERES_TOPE)


# ------------------------------------------------------------ el turno

# Antes del ingreso del turno (el Avaro cobra por lo que ya tenia).
static func antes_del_ingreso(c: Combate, bando: String) -> void:
	if c.tablero.pasiva(bando) != "interes" or int(c.turnos_propios[bando]) <= 1:
		return
	var n: int = interes(int(c.economia.oro[bando]))
	if n > 0:
		c.economia.ganar(bando, n)
		c.aviso.emit(tr_fmt("INTERÉS: +%d DE ORO", n), bando)
		c.rey_actua.emit(bando, SIN_CASILLA)


# Al empezar el turno de 'bando', con c.turnos_propios ya contado.
static func al_empezar_turno(c: Combate, bando: String) -> void:
	var t: TableroEstado = c.tablero
	var cambio: bool = false
	for casilla: Vector2i in t.casillas_de(bando):
		var p: Pieza = t.pieza_en(casilla)
		if p.protegida:
			# la proteccion dura hasta que te vuelve el turno
			p.protegida = p.guardia > 0
			p.guardia = maxi(p.guardia - 1, 0)
			cambio = true
	var n: int = int(c.turnos_propios[bando])
	match t.pasiva(bando):
		"proteger_aleatoria":
			cambio = _proteger_al_azar(c, bando) or cambio
		"carga":
			if n % CARGA_CADA == 0:
				var k: int = 0
				for casilla: Vector2i in t.casillas_de(bando):
					if Turno.es_caballo(t.pieza_en(casilla).tipo):
						k += 1
				if k > 0:
					c.turno.extras_caballo += k
					c.aviso.emit(tr_fmt("CARGA: +%d MOVIMIENTOS DE CABALLO", k), bando)
					c.rey_actua.emit(bando, SIN_CASILLA)
		"evolucion_gratis":
			# si ese turno no hay a quien evolucionar, la guarda para el siguiente
			if n % EVOLUCION_CADA == 0:
				c.evolucion_guardada[bando] = true
			if c.evolucion_guardada[bando]:
				var donde: Vector2i = evolucionar_menor(c, bando)
				if donde != SIN_CASILLA:
					c.evolucion_guardada[bando] = false
					c.rey_actua.emit(bando, donde)
	if cambio:
		c.estado_cambiado.emit()


# Cuanto le falta a la pasiva con cuenta (para el HUD): [hecho, total], o []
# si esa pasiva no cuenta nada.
static func medidor(c: Combate, bando: String) -> Array:
	var n: int = int(c.turnos_propios[bando])
	match c.tablero.pasiva(bando):
		"carga":
			return [n % CARGA_CADA, CARGA_CADA]
		"evolucion_gratis":
			return [EVOLUCION_CADA if c.evolucion_guardada[bando] else n % EVOLUCION_CADA, EVOLUCION_CADA]
		"sed_de_sangre":
			return [int(c.capturas_rey[bando]) % SED_CAPTURAS, SED_CAPTURAS]
		"revivir_peon":
			return [int(c.bajas_rey[bando]) % NIGROMANTE_BAJAS, NIGROMANTE_BAJAS]
	return []


static func _proteger_al_azar(c: Combate, bando: String) -> bool:
	var t: TableroEstado = c.tablero
	var anterior: Pieza = c.fortaleza_anterior.get(bando, null)
	var cands: Array[Vector2i] = []
	for casilla: Vector2i in t.casillas_de(bando):
		var p: Pieza = t.pieza_en(casilla)
		if not p.es_rey() and p != anterior:
			cands.append(casilla)
	# Si solo queda la del turno pasado, este turno no protege a nadie.
	if cands.is_empty():
		c.fortaleza_anterior[bando] = null
		return false
	cands.sort()   # el orden del diccionario no debe cambiar el sorteo
	var donde: Vector2i = cands[c.azar.randi_range(0, cands.size() - 1)]
	var elegida: Pieza = t.pieza_en(donde)
	elegida.protegida = true
	c.fortaleza_anterior[bando] = elegida
	c.rey_actua.emit(bando, donde)
	return true


# Evoluciona la pieza de menos valor que pueda (empate: al azar). Devuelve
# donde esta, o SIN_CASILLA si no hay ninguna.
static func evolucionar_menor(c: Combate, bando: String) -> Vector2i:
	var t: TableroEstado = c.tablero
	var mejores: Array[Vector2i] = []
	var minimo: int = 1 << 30
	for casilla: Vector2i in t.casillas_de(bando):
		var p: Pieza = t.pieza_en(casilla)
		if p.es_rey() or not EVOLUCIONES.has(p.tipo):
			continue
		var def: PiezaDef = Catalogo.pieza(p.tipo)
		var v: int = def.valor if def != null else 0
		if v < minimo:
			minimo = v
			mejores = [casilla]
		elif v == minimo:
			mejores.append(casilla)
	if mejores.is_empty():
		return SIN_CASILLA
	mejores.sort()
	var donde: Vector2i = mejores[c.azar.randi_range(0, mejores.size() - 1)]
	var pieza: Pieza = t.pieza_en(donde)
	var destino: Variant = EVOLUCIONES[pieza.tipo]
	if destino is Array:
		destino = (destino as Array)[c.azar.randi_range(0, (destino as Array).size() - 1)]
	pieza.tipo = String(destino)
	pieza.capturas = 0
	c.cambiada.emit(donde, pieza)
	c.aviso.emit("ALQUIMIA: UNA PIEZA EVOLUCIONA", bando)
	return donde


# ------------------------------------------------------------ al jugar

# Despues de Habilidades.tras_jugada, con la jugada ya hecha.
static func tras_jugada(c: Combate, desde: Vector2i, hasta: Vector2i, p: Pieza, capturada: Pieza) -> void:
	var t: TableroEstado = c.tablero
	var b: String = p.bando
	if t.pieza_en(hasta) == p:
		if p.es_rey():
			if t.movimiento_rey(b) == "bastion":
				Habilidades.empujar_alrededor(c, hasta, b)
			if t.pasiva(b) == "helada_real" and Habilidades.congelar_alrededor(c, hasta, b) > 0:
				c.aviso.emit("HELADA REAL", b)
				c.rey_actua.emit(b, hasta)
		if t.pasiva(b) == "torres_guardia" and (p.tipo in TORRES or (p.tipo == "caballo_torre" and t.mejorada(b, "caballo_torre"))):
			p.protegida = true
			c.estado_cambiado.emit()
			c.aviso.emit("TORRE DE GUARDIA", b)
			c.rey_actua.emit(b, hasta)
		if t.pasiva(b) == "alfiles_fantasma" and p.tipo == "alfil" and _ha_atravesado(t, desde, hasta):
			c.rey_actua.emit(b, hasta)
	if capturada == null:
		return
	if p.es_rey() and t.movimiento_rey(b) == "pegaso":
		c.turno.dar_extras(1)
		c.aviso.emit("EL JINETE: +1 MOVIMIENTO EXTRA", b)
	contar_captura(c, b)


# ¿Hay alguna pieza entre esas dos casillas de una misma diagonal?
static func _ha_atravesado(t: TableroEstado, desde: Vector2i, hasta: Vector2i) -> bool:
	var paso: Vector2i = (hasta - desde).sign()
	if absi(hasta.x - desde.x) != absi(hasta.y - desde.y) or paso == Vector2i.ZERO:
		return false
	var c: Vector2i = desde + paso
	while c != hasta:
		if t.pieza_en(c) != null:
			return true
		c += paso
	return false


# Verdugo: cada 3 capturas, +1 movimiento.
static func contar_captura(c: Combate, bando: String) -> void:
	if c.tablero.pasiva(bando) != "sed_de_sangre":
		return
	c.capturas_rey[bando] = int(c.capturas_rey[bando]) + 1
	if int(c.capturas_rey[bando]) % SED_CAPTURAS == 0:
		c.turno.dar_extras(1)
		c.aviso.emit("SED DE SANGRE: +1 MOVIMIENTO", bando)
		c.rey_actua.emit(bando, SIN_CASILLA)


# Nigromante: se apunta cada baja; la segunda vuelve como peon. El peon no
# sale aqui, en mitad de la captura (la casilla aun puede ser el destino de
# quien come): Combate llama a resolver_pendientes al acabar la jugada.
static func al_perder(c: Combate, p: Pieza) -> void:
	var b: String = p.bando
	if p.es_rey() or c.tablero.pasiva(b) != "revivir_peon":
		return
	c.bajas_rey[b] = int(c.bajas_rey[b]) + 1
	if int(c.bajas_rey[b]) % NIGROMANTE_BAJAS == 0:
		c.peones_pendientes.append(b)


static func resolver_pendientes(c: Combate) -> void:
	while not c.peones_pendientes.is_empty():
		var b: String = c.peones_pendientes.pop_front()
		if c.acabado:
			continue
		var libres: Array[Vector2i] = Economia.casillas_despliegue(c.tablero, b, "peon")
		if libres.is_empty():
			continue
		libres.sort()
		var donde: Vector2i = libres[c.azar.randi_range(0, libres.size() - 1)]
		c.tablero.colocar(donde, "peon", b)
		c.aviso.emit("VUELVE DE ENTRE LOS MUERTOS", b)
		c.rey_actua.emit(b, donde)


# Jinete: el caballo que se despliega sale evolucionado. Se cambia en el
# inventario justo antes de desplegarlo.
static func antes_de_desplegar(c: Combate, bando: String, indice: int) -> void:
	if c.tablero.pasiva(bando) != "caballos_evolucionados":
		return
	var inv: Array = c.economia.items(bando)
	if indice < 0 or indice >= inv.size() or String(inv[indice]) != "caballo":
		return
	inv[indice] = CABALLOS_EVOLUCIONADOS[c.azar.randi_range(0, CABALLOS_EVOLUCIONADOS.size() - 1)]
	c.aviso.emit("EL JINETE: CABALLO EVOLUCIONADO", bando)
	c.rey_actua.emit(bando, SIN_CASILLA)


# Horda: cada tropa que sale.
static func tras_desplegar(c: Combate, bando: String, casilla: Vector2i) -> void:
	if c.tablero.pasiva(bando) == "tres_despliegues":
		c.rey_actua.emit(bando, casilla)


# ------------------------------------------------------------ el ataque del rey

static func ataque_listo(c: Combate, bando: String) -> bool:
	var m: String = c.tablero.movimiento_rey(bando)
	if m != "guerrero" and m != "arquero":
		return false
	return int(c.turnos_propios[bando]) - int(c.ultimo_ataque_rey.get(bando, -99)) >= CADENCIA_ATAQUE


# Casilla -> GOLPE o DISPARO para el rey de 'desde'.
static func acciones(c: Combate, desde: Vector2i, rey: Pieza) -> Dictionary:
	var out: Dictionary = {}
	var b: String = rey.bando
	if not ataque_listo(c, b):
		return out
	var guerrero: bool = c.tablero.movimiento_rey(b) == "guerrero"
	for d: Vector2i in Movimientos.OCHO:
		var m: Vector2i = desde + (d if guerrero else d * 2)
		var v: Pieza = c.tablero.pieza_en(m)
		if v == null or v.bando == b or v.es_rey() or Movimientos.intocable(c.tablero, m) or not c.tablero.transitable(m):
			continue
		out[m] = GOLPE if guerrero else DISPARO
	return out


static func atacar(c: Combate, desde: Vector2i, objetivo: Vector2i) -> void:
	var rey: Pieza = c.tablero.pieza_en(desde)
	c.turno.gastar(rey.tipo)
	c.ultimo_ataque_rey[rey.bando] = int(c.turnos_propios[rey.bando])
	c.tablero.capturar(objetivo)
	c.aviso.emit("¡GOLPE DEL VERDUGO!" if c.tablero.movimiento_rey(rey.bando) == "guerrero" else "¡DISPARO DEL VIDENTE!", rey.bando)
	if c.tablero.movimiento_rey(rey.bando) == "arquero":
		c.rey_actua.emit(rey.bando, objetivo)
	contar_captura(c, rey.bando)


# Texto con numero, traducido entero antes de meter el numero (el HUD
# traduce lo que le llega, y "+3" no esta en el diccionario).
static func tr_fmt(clave: String, n: int) -> String:
	return TranslationServer.translate(clave) % n
