class_name Combate
extends RefCounted

# =========================================================
#  COMBATE: junta tablero, turno y tormenta y aplica las reglas de la partida.
#  La escena y la IA comparten estas reglas. La vista escucha las senales.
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
# Habilidades. Las senales anotadas las emiten los modulos de reglas.
@warning_ignore("unused_signal")
signal cambiada(casilla: Vector2i, pieza: Pieza)       # aprendiz que asciende
signal estado_cambiado                                  # veneno, hielo, cadenas, hilos
signal onda_helada(centro: Vector2i, casillas: Array[Vector2i])
signal accion_hecha(desde: Vector2i, objetivo: Vector2i, tipo: String)
signal accion_por_hacer(desde: Vector2i, objetivo: Vector2i, tipo: String)   # aun sin hacer: para animarla
# Lo que ha hecho una habilidad y no tiene senal propia: congela, envenena,
# empuja_fuera. Lo cuentan las Misiones.
@warning_ignore("unused_signal")
signal suceso(bando: String, que: String, cuantas: int)
# La clase del rey hace lo suyo (salta su pasiva, o dispara) en esa casilla;
# Reyes.SIN_CASILLA si no es en ninguna.
@warning_ignore("unused_signal")
signal rey_actua(bando: String, casilla: Vector2i)
signal aviso(texto: String, bando: String)              # para el HUD ("" = los dos)
# Cartas
signal carta_usada(bando: String, id: String)
# Resultado definitivo de una tirada: indice de la cara o cantidad, y su rotulo.
@warning_ignore("unused_signal")
signal carta_sorteada(bando: String, id: String, resultado: int, texto: String, casilla: Vector2i)
# Justo antes de que haga su efecto (la vista mira como estaba el tablero).
signal carta_por_usar(bando: String, id: String, objetivos: Array[Vector2i])
signal sobre_abierto(bando: String, sobre: String, cartas: Array[String])
@warning_ignore("unused_signal")
signal barajando(casillas: Array[Vector2i])            # Turbatio, justo antes: se van y vuelven en otro sitio
# Un gambit hace algo en el tablero, para animarlo. 'efecto' es su id; Tabula
# Possesum dice ademas que hace: tabula_come, tabula_veta o tabula_revive
# (las de comer y revivir, antes de que pase).
@warning_ignore("unused_signal")
signal gambit_salta(efecto: String, bando: String, casillas: Array[Vector2i])
@warning_ignore("unused_signal")
signal alea_tirada(bando: String, cara: bool, oro_perdido: int)
@warning_ignore("unused_signal")
signal meteorito(casilla: Vector2i)                    # Meteor: antes de romper la casilla
# Terreno
@warning_ignore("unused_signal")
signal erupcion(casillas: Array[Vector2i])              # el volcan: arde lo que hay encima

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
# En que se convierte un peon al coronar, por bando (la carta Promocion
# Exclusiva lo cambia a arconte).
var corona_a: Dictionary = {Bando.BLANCAS: "reina", Bando.NEGRAS: "reina"}

# Peon chino que esta encadenando saltos: solo el puede mover, y solo
# comiendo, hasta que no pueda o se termine la cadena. (-1, -1) = ninguno.
var cadena: Vector2i = Vector2i(-1, -1)

# El rey de cada bando (id de datos/reyes) y las cuentas de sus
# pasivas. Lo que hace cada uno esta en Reyes.
var reyes: Dictionary = {Bando.BLANCAS: "estandar", Bando.NEGRAS: "estandar"}
var turnos_propios: Dictionary = {Bando.BLANCAS: 0, Bando.NEGRAS: 0}
# El Alquimista: le toca evolucionar una pieza y aun no tenia ninguna que pudiera.
var evolucion_guardada: Dictionary = {Bando.BLANCAS: false, Bando.NEGRAS: false}
var capturas_rey: Dictionary = {Bando.BLANCAS: 0, Bando.NEGRAS: 0}   # Verdugo
var bajas_rey: Dictionary = {Bando.BLANCAS: 0, Bando.NEGRAS: 0}      # Nigromante
var ultimo_ataque_rey: Dictionary = {}                                # Verdugo, Vidente
var fortaleza_anterior: Dictionary = {}                               # bando -> Pieza
var peones_pendientes: Array[String] = []                             # Nigromante
# El azar de las reglas (Fortaleza, Alquimista, Jinete, Nigromante). Las
# pruebas le ponen semilla.
var azar := RandomNumberGenerator.new()

# Cartas usadas este turno (tope Cartas.LIMITE_POR_TURNO), la carta
# que acaba el turno (cruz, el dado) y la fiebre del arconte (las reinas que
# despliegues salen arconte).
var cartas_usadas: int = 0
var acabar_turno_tras_carta: bool = false
var fiebre_arconte: Dictionary = {}
# Lo que ha muerto de cada bando (tipos, para Lazaro y la Marcha
# de los Caidos), turnos que un bando se salta (Pacto Oscuro, Fallo Critico)
# y la tienda del rival (la de IARival), para que las rebajas vayan a la
# tienda de quien juega la carta.
# Ultima pieza que movio cada bando (Prioridad Alterada) y casillas que
# explotan cuando acabe la jugada (Ultimo Aliento).
var ultima_movida: Dictionary = {}
var explosiones: Array[Vector2i] = []
# Piezas que ya han movido este turno (para Asalto coordinado).
var movidas_turno: Array[Pieza] = []
# Gambits: cuenta de los de cada N turnos (bando -> {id: n}), los
# que anulo el Vidente, Vindicta pendiente, extras de Fulgur este turno,
# Rex Moritur (rey caido por resolver) y movimientos de mas para el
# proximo turno.
var contador_gambits: Dictionary = {Bando.BLANCAS: {}, Bando.NEGRAS: {}}
var gambits_anulados: Dictionary = {Bando.BLANCAS: [], Bando.NEGRAS: []}
var vindicta: Dictionary = {Bando.BLANCAS: false, Bando.NEGRAS: false}
var fulgur: Dictionary = {Bando.BLANCAS: 0, Bando.NEGRAS: 0}
var rey_caido_pendiente: Dictionary = {Bando.BLANCAS: false, Bando.NEGRAS: false}
var extras_pendientes: Dictionary = {Bando.BLANCAS: 0, Bando.NEGRAS: 0}
var cementerio: Dictionary = {Bando.BLANCAS: [], Bando.NEGRAS: []}
# Lo que ha caido desde tu ultimo turno y si la tienda lo aprovecha (eventos y
# mercado negro; el tutorial los quita).
var bajas_ronda: Dictionary = {Bando.BLANCAS: [], Bando.NEGRAS: []}
var eventos_tienda: bool = true
var turnos_perdidos: Dictionary = {Bando.BLANCAS: 0, Bando.NEGRAS: 0}
var tienda_rival: Tienda = null
var misiones: Misiones = null   # las del jugador (null: sin misiones)
var registro: Registro = null   # lo que va pasando (null: no se apunta)

var acabado: bool = false
var ganador: String = ""   # "" con tablas
var motivo: String = ""


func _init(p_tablero: TableroEstado, p_turno: Turno = null) -> void:
	tablero = p_tablero
	turno = p_turno if p_turno != null else Turno.new()
	azar.randomize()
	tablero.pieza_capturada.connect(_al_perder_pieza.unbind(2))   # un metodo evita un ciclo con self
	for b: String in reyes:
		if not tablero.mov_rey.has(b):
			tablero.poner_rey(b, Catalogo.rey(reyes[b]))


func _al_perder_pieza(casilla: Vector2i, p: Pieza) -> void:
	if p.es_objeto():
		return   # un totem roto no es una baja
	Reyes.al_perder(self, p)
	Gambits.al_perder(self, casilla, p)
	if not p.es_rey():
		(cementerio[p.bando] as Array).append(p.tipo)
		(bajas_ronda[p.bando] as Array).append(p.tipo)
	Cartas.al_perder(self, casilla, p)


func tienda_de(bando: String) -> Tienda:
	return tienda_rival if bando != Bando.BLANCAS and tienda_rival != null else tienda


# ------------------------------------------------------------ efectos que duran

# turnos: los que dura (0 = este turno, -1 = siempre); espera: turnos propios
# antes de empezar. Ver TableroEstado.efectos.
func poner_efecto(bando: String, id: String, turnos: int, espera: int = 0) -> void:
	if not tablero.efectos.has(bando):
		tablero.efectos[bando] = {}
	var lista: Dictionary = tablero.efectos[bando]
	var previo: Dictionary = lista.get(id, {})
	lista[id] = {"turnos": turnos, "espera": espera, "n": int(previo.get("n", 0)) + 1}
	_actualizar_tienda(bando)
	estado_cambiado.emit()


func activo(bando: String, id: String) -> bool:
	return tablero.activo(bando, id)


# La sinergia: ¿el rey de ese bando mejora esa carta?
func mejorada(bando: String, id: String) -> bool:
	return tablero.mejorada(bando, id)


func veces(bando: String, id: String) -> int:
	return int(((tablero.efectos.get(bando, {}) as Dictionary).get(id, {}) as Dictionary).get("n", 0))


# Al empezar el turno de su bando: corre la cuenta de cada efecto.
func _contar_efectos(bando: String) -> void:
	var lista: Dictionary = tablero.efectos.get(bando, {})
	for id: String in lista.keys():
		var e: Dictionary = lista[id]
		if int(e["espera"]) > 0:
			e["espera"] = int(e["espera"]) - 1
			continue
		if int(e["turnos"]) < 0:
			continue
		e["turnos"] = int(e["turnos"]) - 1
		if int(e["turnos"]) <= 0:
			lista.erase(id)
			Cartas.al_expirar(self, bando, id)


# Al acabar el turno: se van los de "este turno".
func _acabar_efectos_del_turno(bando: String) -> void:
	var lista: Dictionary = tablero.efectos.get(bando, {})
	for id: String in lista.keys():
		var e: Dictionary = lista[id]
		if int(e["turnos"]) == 0 and int(e["espera"]) <= 0:
			lista.erase(id)
			Cartas.al_expirar(self, bando, id)


# Las rebajas de la tienda de ese bando segun sus efectos.
func _actualizar_tienda(bando: String) -> void:
	var td: Tienda = tienda_de(bando)
	var d: float = 0.0
	for id: String in Cartas.DESCUENTOS:
		if activo(bando, id):
			d = maxf(d, Cartas.DESCUENTOS[id])
	td.descuento = d
	td.rebaja = Cartas.rebaja_broche(self, bando)
	td.escaparate_cambiado.emit()


# Pone la clase de rey de un bando (antes de empezar). con_oro = false deja
# el oro como estaba (el rival estandar usa el de la dificultad).
func poner_rey(bando: String, id: String, con_oro: bool = true) -> void:
	var def: ReyDef = Catalogo.rey(id)
	if def == null:
		push_warning("Rey desconocido: %s" % id)
		return
	reyes[bando] = id
	tablero.poner_rey(bando, def)
	if con_oro:
		economia.con_rey(bando, def)
	economia.limite_despliegues[bando] = Reyes.DESPLIEGUES_HORDA if def.pasiva == "tres_despliegues" else Economia.DESPLIEGUES
	if bando == Bando.BLANCAS:
		tienda.primer_reroll_gratis = def.pasiva == "anular_gambit"


# Arranca el primer turno: oro, despliegues y escaparate. Llamarlo una vez,
# despues de configurar economia y tienda (el rey de cada bando, semillas...).
func empezar() -> void:
	Gambits.al_empezar_partida(self)
	_al_empezar_turno()


# Los gambits de ese bando (despues de poner_rey: el Soberano lleva 3).
func poner_gambits(bando: String, ids: Array) -> void:
	Gambits.poner(self, bando, ids)
	turno_cambiado.emit(turno.numero, turno.bando)


# Casillas a las que puede ir ahora la pieza de 'desde' (vacio si no le toca).
func jugadas(desde: Vector2i) -> Array[Vector2i]:
	if acabado:
		return []
	if cadena != Vector2i(-1, -1):
		return Habilidades.saltos_chino(self, desde) if desde == cadena else ([] as Array[Vector2i])
	var p: Pieza = tablero.pieza_en(desde)
	if not Habilidades.puede_actuar(self, p):
		return []
	var out: Array[Vector2i] = Movimientos.legales(tablero, desde)
	# Impulso Tactico: el movimiento de mas no captura
	if activo(p.bando, "impulso_tactico") and _gastaria_extra(p.tipo):
		out = out.filter(func(m: Vector2i) -> bool: return not tablero.hay_pieza(Movimientos.casilla_comida(tablero, desde, m)))
	return out


# ¿Una jugada de ese tipo gastaria un movimiento extra (no el normal, ni la
# infanteria, ni el de caballeria)? Mismo orden que Turno.gastar.
func _gastaria_extra(tipo: String) -> bool:
	if Turno.es_comun(tipo):
		return not turno.infanteria_libre
	return turno.normales <= 0 and not (turno.extras_caballo > 0 and Turno.es_caballo(tipo))


# Acciones de habilidad de esa pieza: casilla -> tipo (Habilidades).
func acciones(desde: Vector2i) -> Dictionary:
	if acabado:
		return {}
	return Habilidades.acciones(self, desde)


# Ejecutar (asesino) o encadenar (grillete).
func hacer_accion(desde: Vector2i, objetivo: Vector2i) -> bool:
	var tipo: String = acciones(desde).get(objetivo, "")
	if tipo == "" or tipo == Habilidades.HILOS:
		return false
	var quien: String = turno.bando
	accion_por_hacer.emit(desde, objetivo, tipo)
	if not Habilidades.hacer_accion(self, desde, objetivo):
		return false
	Reyes.resolver_pendientes(self)
	accion_hecha.emit(desde, objetivo, tipo)
	_despues_de_jugar(quien)
	return true


func destinos_hilos(marionetista: Vector2i, objetivo: Vector2i) -> Array[Vector2i]:
	if acciones(marionetista).get(objetivo, "") != Habilidades.HILOS:
		return []
	return Habilidades.destinos_hilos(self, marionetista, objetivo)


func usar_hilos(marionetista: Vector2i, objetivo: Vector2i, destino: Vector2i) -> bool:
	var quien: String = turno.bando
	if acabado or not Habilidades.usar_hilos(self, marionetista, objetivo, destino):
		return false
	Reyes.resolver_pendientes(self)
	accion_hecha.emit(marionetista, objetivo, Habilidades.HILOS)
	_despues_de_jugar(quien)
	return true


# El jugador deja la cadena del peon chino (o ya no puede saltar mas).
func terminar_cadena() -> void:
	if cadena == Vector2i(-1, -1):
		return
	cadena = Vector2i(-1, -1)
	_despues_de_jugar(turno.bando)


func jugar(desde: Vector2i, hasta: Vector2i) -> bool:
	if not hasta in jugadas(desde):
		return false
	var p: Pieza = tablero.pieza_en(desde)
	var quien: String = p.bando
	var en_cadena: bool = cadena != Vector2i(-1, -1)
	if not en_cadena:
		turno.gastar(p.tipo)   # los saltos de la cadena no gastan otra jugada
	var tipo_antes: String = p.tipo
	ultima_movida[quien] = p
	if not p in movidas_turno:
		movidas_turno.append(p)
	# Mal de Ojo: 1 de cada 3, el movimiento falla y la jugada se pierde
	if p.maldita > 0 and not en_cadena and azar.randi_range(1, Cartas.MAL_DE_OJO_FALLA) == 1:
		aviso.emit("MAL DE OJO: FALLA", quien)
		_despues_de_jugar(quien)
		return true
	tablero.cruce = Movimientos.portal_cruzado(tablero, desde, hasta)
	var capturada: Pieza = Movimientos.aplicar(tablero, desde, hasta)
	tablero.cruce = Vector2i(-1, -1)
	jugada_hecha.emit(desde, hasta, capturada)
	if p.tipo == "peon" and Movimientos.corona_en(tablero, quien, hasta):
		p.tipo = String(corona_a[quien])
		coronada.emit(hasta, p)
	Habilidades.tras_jugada(self, desde, hasta, p, capturada)
	Reyes.tras_jugada(self, desde, hasta, p, capturada)
	Reyes.resolver_pendientes(self)
	Terreno.tras_jugada(self, desde, hasta, p)
	cadena = Vector2i(-1, -1)
	Gambits.tras_captura(self, quien, hasta, p, capturada)
	Gambits.resolver_pendientes(self)
	if Cartas.tras_jugada(self, quien, hasta, p, capturada, tipo_antes):
		return true   # Ultima Defensa ha cortado el turno
	if capturada != null and p.tipo == "peon_chino" and tablero.pieza_en(hasta) == p \
			and not Habilidades.saltos_chino(self, hasta).is_empty():
		cadena = hasta
	_despues_de_jugar(quien)
	return true


func _despues_de_jugar(quien: String) -> void:
	if Habilidades.revisar_cadenas(tablero):
		estado_cambiado.emit()
	var rival: String = Bando.contrario(quien)
	if _revisar_fin(rival):
		return
	if cadena != Vector2i(-1, -1):
		return   # el peon chino aun puede seguir saltando
	if quien in jaque_cierra_turno_de and Movimientos.en_jaque(tablero, rival):
		terminar_turno()
	elif not queda_algo_util():
		terminar_turno()


# El HUD y el cierre de turno deben respetar despliegue, bloqueo y cartas.
func puede_mover_infanteria() -> bool:
	if acabado or not turno.infanteria_libre:
		return false
	for c: Vector2i in tablero.casillas_de(turno.bando):
		if Turno.es_comun(tablero.pieza_en(c).tipo) and not jugadas(c).is_empty():
			return true
	return false


# Lo de Turno.queda_algo_util mas las acciones de habilidad (un grillete sin
# presa no tiene jugadas, pero puede encadenar).
func queda_algo_util() -> bool:
	if turno.normales + turno.extras + turno.extras_caballo == 0:
		if puede_mover_infanteria():
			return true
	elif activo(turno.bando, "asalto_coordinado"):
		# Con Asalto la que ya movio no repite: hay que mirar pieza a pieza.
		for c: Vector2i in tablero.casillas_de(turno.bando):
			if not jugadas(c).is_empty():
				return true
	elif turno.queda_algo_util(tablero):
		return true
	for c: Vector2i in tablero.casillas_de(turno.bando):
		if not acciones(c).is_empty():
			return true
	return false


# Pieza del inventario al tablero. No gasta movimiento, pero cuenta para el
# tope de despliegues del turno, y la pieza no se mueve hasta el siguiente.
func desplegar(indice: int, casilla: Vector2i) -> bool:
	if acabado:
		return false
	var bando: String = turno.bando
	if casilla in casillas_despliegue(indice):
		Reyes.antes_de_desplegar(self, bando, indice)
		var inv: Array = economia.items(bando)
		if fiebre_arconte.get(bando, false) and String(inv[indice]) == "reina":
			inv[indice] = "arconte"
	if not economia.desplegar(tablero, bando, indice, casilla):
		return false
	desplegada.emit(casilla, tablero.pieza_en(casilla))
	Reyes.tras_desplegar(self, bando, casilla)
	_revisar_fin(Bando.contrario(bando))
	return true


func casillas_despliegue(indice: int) -> Array[Vector2i]:
	var bando: String = turno.bando
	var inv: Array = economia.items(bando)
	if acabado or indice < 0 or indice >= inv.size() or not economia.puede_desplegar_mas(bando):
		return []
	return Economia.casillas_despliegue(tablero, bando, String(inv[indice]))


# ------------------------------------------------------------ cartas

# "" si la carta del hueco 'indice' se puede usar ahora; si no, el motivo.
func puede_usar_carta(indice: int) -> String:
	var bando: String = turno.bando
	var lista: Array = economia.cartas[bando]
	return puede_usar_id(String(lista[indice])) if indice >= 0 and indice < lista.size() else "NO PUEDES USAR CARTAS AHORA"


# Lo mismo, para una carta cualquiera (las de la mesa, MesaCartas).
func puede_usar_id(id: String) -> String:
	var bando: String = turno.bando
	if acabado:
		return "NO PUEDES USAR CARTAS AHORA"
	if cadena != Vector2i(-1, -1):
		return "TERMINA ANTES LOS SALTOS"
	if cartas_usadas >= Cartas.LIMITE_POR_TURNO:
		return "LIMITE DE CARTAS POR TURNO"
	if activo(Bando.contrario(bando), "silencio_de_guerra"):
		return "SILENCIO DE GUERRA: NO PUEDES USAR CARTAS"
	return Cartas.puede_usar(self, bando, id)


func objetivos_carta(indice: int) -> Array[Vector2i]:
	if puede_usar_carta(indice) != "":
		return []
	return Cartas.objetivos(self, turno.bando, String(economia.cartas[turno.bando][indice]))


# La segunda casilla (Duelo, Intercambio...), ya elegida la primera.
func objetivos_carta2(indice: int, primero: Vector2i) -> Array[Vector2i]:
	if puede_usar_carta(indice) != "":
		return []
	return Cartas.objetivos2(self, turno.bando, String(economia.cartas[turno.bando][indice]), primero)


func usar_carta(indice: int, objetivo: Vector2i = Vector2i(-1, -1), objetivo2: Vector2i = Vector2i(-1, -1)) -> bool:
	if puede_usar_carta(indice) != "":
		return false
	var bando: String = turno.bando
	var id: String = economia.cartas[bando][indice]
	acabar_turno_tras_carta = false
	# se quita antes de hacer el efecto: Fortuna necesita su hueco
	economia.quitar_carta(bando, indice)
	var objetivos: Array[Vector2i] = []
	for o: Vector2i in [objetivo, objetivo2]:
		if o != Vector2i(-1, -1):
			objetivos.append(o)
	carta_por_usar.emit(bando, id, objetivos)
	if not Cartas.usar(self, bando, id, objetivo, objetivo2):
		economia.cartas[bando].insert(indice, id)
		economia.cartas_cambiadas.emit(bando)
		return false
	cartas_usadas += 1
	economia.apartar_sobrantes(bando)
	carta_usada.emit(bando, id)
	if Habilidades.revisar_cadenas(tablero):
		estado_cambiado.emit()
	Reyes.resolver_pendientes(self)
	Cartas.resolver_pendientes(self)
	if _revisar_fin(Bando.contrario(bando)):
		return true
	if acabar_turno_tras_carta:
		acabar_turno_tras_carta = false
		terminar_turno()
	return true


func comprar_sobre(i: int) -> Array[String]:
	var bando: String = turno.bando
	if acabado:
		return []
	var sobre: String = tienda_de(bando).sobres[i] if i >= 0 and i < Tienda.HUECOS_SOBRE else ""
	var cartas: Array[String] = tienda_de(bando).comprar_sobre(i, economia, bando)
	if not cartas.is_empty():
		sobre_abierto.emit(bando, sobre, cartas)
	return cartas


# El boton de fin de turno, y lo que usan el jaque, el ahogado y el paso solo.
func terminar_turno() -> void:
	if acabado:
		return
	cadena = Vector2i(-1, -1)
	Habilidades.al_acabar_turno(self, turno.bando)
	_acabar_efectos_del_turno(turno.bando)
	tablero.vetadas.erase(turno.bando)   # Sacro y Tabula: solo su turno
	turno.pasar()
	_al_empezar_turno()
	if turno.bando == Bando.BLANCAS and tormenta.al_empezar_ronda(tablero, turno.numero):
		if _revisar_reyes():
			return
	# Pacto Oscuro, Fallo Critico: ese bando se salta el turno entero
	if not acabado and int(turnos_perdidos[turno.bando]) > 0:
		turnos_perdidos[turno.bando] = int(turnos_perdidos[turno.bando]) - 1
		aviso.emit("PIERDE EL TURNO", turno.bando)
		terminar_turno()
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
	var blancas: bool = Gambits.vivo(tablero, Bando.BLANCAS)
	var negras: bool = Gambits.vivo(tablero, Bando.NEGRAS)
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
	turnos_propios[bando] = int(turnos_propios[bando]) + 1
	cartas_usadas = 0
	movidas_turno.clear()
	fulgur[bando] = 0
	Gambits.resolver_pendientes(self)
	if int(extras_pendientes[bando]) > 0:
		turno.dar_extras(int(extras_pendientes[bando]))
		extras_pendientes[bando] = 0
	for c: Vector2i in tablero.casillas_de(bando):
		tablero.pieza_en(c).recien_desplegada = false
	Reyes.antes_del_ingreso(self, bando)
	economia.al_empezar_turno(bando)
	Terreno.al_empezar_turno(self, bando)
	if bando == Bando.BLANCAS:
		_abrir_tienda()
		if turno.numero > 1 and Habilidades.pasar_ronda(self) > 0:
			Habilidades.revisar_cadenas(tablero)
	Habilidades.al_empezar_turno(self, bando)
	Reyes.al_empezar_turno(self, bando)
	_contar_efectos(bando)
	_actualizar_tienda(bando)
	Cartas.al_empezar_turno(self, bando)
	Gambits.al_empezar_turno(self, bando)
	Reyes.resolver_pendientes(self)


# El genero de este turno, con sus eventos y el mercado negro.
func _abrir_tienda() -> void:
	var avisos: PackedStringArray = []
	if eventos_tienda:
		tienda.tomar_eventos({"caido": bajas_ronda[Bando.BLANCAS], "desertor": bajas_ronda[Bando.NEGRAS]})
		for hueco: int in tienda.ofertas:
			var nombre: String = TranslationServer.translate(Catalogo.pieza(tienda.ofertas[hueco][1]).nombre).to_upper()
			avisos.append(TranslationServer.translate("CAÍDO EN COMBATE: %s, A MITAD DE PRECIO" if tienda.ofertas[hueco][0] == "caido" else "DESERTOR: %s, A MITAD DE PRECIO") % nombre)
		if Mercado.al_empezar_turno(self):
			avisos.append(TranslationServer.translate("MERCADO NEGRO: PIEZAS POR OTRAS MEJORES"))
	for b: String in bajas_ronda:
		(bajas_ronda[b] as Array).clear()
	tienda.al_empezar_turno_jugador(turno.numero)
	if not avisos.is_empty():
		aviso.emit("\n".join(avisos), Bando.BLANCAS)


# El trueque del mercado negro. Devuelve "" o por que no se puede.
func cambiar_en_mercado() -> String:
	if acabado or turno.bando != Bando.BLANCAS:
		return "NO ES TU TURNO"
	return Mercado.cambiar(self)


func _acabar(p_ganador: String, p_motivo: String) -> void:
	acabado = true
	ganador = p_ganador
	motivo = p_motivo
	terminado.emit(ganador, motivo)
