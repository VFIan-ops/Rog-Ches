class_name Gambits
extends RefCounted

# =========================================================
#  GAMBITS: ventajas que lleva cada bando toda la partida.
#
#  Cada bando lleva HUECOS (2); el Soberano (pasiva tres_gambits), 3. Se
#  ponen con Combate.poner_gambits antes de empezar. El Rey Vidente (pasiva
#  anular_gambit) anula al empezar uno al azar del rival.
#  Los activos viven en TableroEstado.gambits (Rex Moritur cambia el jaque y
#  Movimientos tiene que verlo); aqui estan las reglas:
#  - al empezar tu turno: Alea, Candidum/Nigrum, Tandem Conatus, Vindicta y
#    los de cada N turnos (Turbatio, Gelu, Toxicum, Meteor, Tabula Possesum).
#  - tras una captura (Combate.jugar): Mercenarius, Fulgur, Sacro, Sanguis,
#    Instabilis (del rival) y Exitum (de la que cae).
#  - al perder una pieza: Vidua, Vindicta y Rex Moritur si cae tu rey.
#  - Vulnus esta en Cartas._curar; Hypnosis es solo de la vista.
# =========================================================

const HUECOS := 2
const HUECOS_SOBERANO := 3

const IMPLEMENTADOS: Array[String] = [
	"alea", "candidum", "exitum", "fulgur", "gelu", "hypnosis", "instabilis",
	"mercenarius", "meteor", "nigrum", "rex_moritur", "sacro", "sanguis",
	"tabula_possesum", "tandem_conatus", "toxicum", "turbatio", "vidua",
	"vindicta", "vulnus",
]

# Los que se disparan cada N turnos de su dueno.
const PERIODO := {"turbatio": 5, "gelu": 3, "toxicum": 5, "meteor": 5, "tabula_possesum": 3}

const ALEA_PIERDE := 5
const MERCENARIUS_ORO := 20
const VIDUA_ORO := 15
const TANDEM_LIMITE := 3
const GELU_CASILLAS := 4
const TOXICUM_CASILLAS := 6
const TABULA_VETADAS := 2
const EXITUM_PROB := 3       # 1 de cada 3
const INSTABILIS_PROB := 3   # 1 de cada 3


static func huecos(t: TableroEstado, bando: String) -> int:
	return HUECOS_SOBERANO if t.pasiva(bando) == "tres_gambits" else HUECOS


# Los de ese bando, sin repetir ni pasar de sus huecos.
static func poner(c: Combate, bando: String, ids: Array) -> void:
	var lista: Array[String] = []
	for id: Variant in ids:
		var g: String = String(id)
		if g in IMPLEMENTADOS and not g in lista and lista.size() < huecos(c.tablero, bando):
			lista.append(g)
	c.tablero.gambits[bando] = lista
	c.contador_gambits[bando] = {}


# Al empezar la partida: el Vidente anula uno del rival.
static func al_empezar_partida(c: Combate) -> void:
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		if c.tablero.pasiva(b) != "anular_gambit":
			continue
		var rival: String = Bando.contrario(b)
		var suyos: Array = c.tablero.gambits.get(rival, [])
		if suyos.is_empty():
			continue
		var g: String = suyos.pop_at(c.azar.randi_range(0, suyos.size() - 1))
		(c.gambits_anulados[rival] as Array).append(g)
		c.aviso.emit(TranslationServer.translate("EL VIDENTE ANULA %s") % TranslationServer.translate(Catalogo.gambit(g).nombre).to_upper(), b)


# Turnos propios que faltan para que salte uno periodico (-1 si no lo es).
static func turnos_para_disparo(c: Combate, bando: String, id: String) -> int:
	if not PERIODO.has(id) or not c.tablero.tiene_gambit(bando, id):
		return -1
	var n: int = int((c.contador_gambits.get(bando, {}) as Dictionary).get(id, 0))
	return maxi(1, int(PERIODO[id]) - n)


static func al_empezar_turno(c: Combate, bando: String) -> void:
	var t: TableroEstado = c.tablero
	if (t.gambits.get(bando, []) as Array).is_empty():
		return
	var rival: String = Bando.contrario(bando)
	var cuenta: Dictionary = c.contador_gambits.get(bando, {})
	c.contador_gambits[bando] = cuenta
	for id: String in PERIODO:
		if not t.tiene_gambit(bando, id):
			continue
		cuenta[id] = int(cuenta.get(id, 0)) + 1
		if int(cuenta[id]) < int(PERIODO[id]):
			continue
		cuenta[id] = 0
		match id:
			"turbatio":
				_turbatio(c, rival)
			"gelu":
				var n: int = 0
				var frias: Array[Vector2i] = _casillas_al_azar(c, bando, GELU_CASILLAS)
				for q: Vector2i in frias:
					var v: Pieza = t.pieza_en(q)
					if v != null and not v.inmune:
						v.congelada = maxi(v.congelada, 1)
						n += 1
				# Al recibir la señal la vista ya puede distinguir las piezas del suelo.
				c.gambit_salta.emit(id, bando, frias)
				c.aviso.emit(Reyes.tr_fmt("GELU: %d CONGELADAS", n), bando)
			"toxicum":
				var envenenadas: int = 0
				var toxicas: Array[Vector2i] = _casillas_al_azar(c, bando, TOXICUM_CASILLAS)
				for q: Vector2i in toxicas:
					if Habilidades.envenenar(t.pieza_en(q), Habilidades.VENENO_RONDAS):
						envenenadas += 1
				c.gambit_salta.emit(id, bando, toxicas)
				c.aviso.emit(Reyes.tr_fmt("TOXICUM: %d ENVENENADAS", envenenadas), bando)
			"meteor":
				var sitio: Array[Vector2i] = _casillas_al_azar(c, bando, 1)
				if not sitio.is_empty():
					var impacto: Vector2i = sitio[0]
					c.meteorito.emit(impacto)
					if t.hay_pieza(impacto):
						t.explotar(impacto)
					t.bloquear(impacto)
					t.crateres[impacto] = true
			"tabula_possesum":
				_tabula(c, bando)
		c.estado_cambiado.emit()
	if t.tiene_gambit(bando, "alea"):
		var cara: bool = c.azar.randi_range(0, 1) == 0
		var perdido: int = 0
		if cara:
			c.turno.dar_extras(1)
			c.aviso.emit("ALEA: CARA, +1 MOVIMIENTO", bando)
		else:
			perdido = mini(ALEA_PIERDE, int(c.economia.oro[bando]))
			c.economia.pagar(bando, perdido)
			c.aviso.emit(Reyes.tr_fmt("ALEA: CRUZ, -%d DE ORO", perdido), bando)
		c.alea_tirada.emit(bando, cara, perdido)
	if t.tiene_gambit(bando, "tandem_conatus") and t.casillas_de(bando).size() <= TANDEM_LIMITE:
		c.turno.dar_extras(1)
		c.gambit_salta.emit("tandem_conatus", bando, t.casillas_de(bando))
		c.aviso.emit("TANDEM CONATUS: +1 MOVIMIENTO", bando)
	if t.tiene_gambit(bando, "vindicta") and c.vindicta[bando]:
		c.vindicta[bando] = false
		c.turno.dar_extras(1)
		var rey: Vector2i = t.rey_de(bando)
		if t.dentro(rey):
			c.gambit_salta.emit("vindicta", bando, [rey] as Array[Vector2i])
		c.aviso.emit("VINDICTA: +1 MOVIMIENTO", bando)
	var cobros: Array[Vector2i] = []
	for q: Vector2i in t.casillas_de(bando):
		var clara: bool = (q.x + q.y) % 2 == 0
		if (clara and t.tiene_gambit(bando, "candidum")) or (not clara and t.tiene_gambit(bando, "nigrum")):
			cobros.append(q)
	if not cobros.is_empty():
		var oro: int = cobros.size()
		c.economia.ganar(bando, oro)
		c.gambit_salta.emit("tributo", bando, cobros)
		c.aviso.emit(Reyes.tr_fmt("+%d DE ORO", oro), bando)


# Tras una jugada con captura de 'quien' (Combate.jugar).
static func tras_captura(c: Combate, quien: String, hasta: Vector2i, p: Pieza, capturada: Pieza) -> void:
	var t: TableroEstado = c.tablero
	if capturada == null or capturada.es_objeto():
		return
	var rival: String = Bando.contrario(quien)
	if t.tiene_gambit(quien, "mercenarius"):
		c.economia.ganar(quien, MERCENARIUS_ORO)
		c.gambit_salta.emit("mercenarius", quien, [hasta] as Array[Vector2i])
		c.aviso.emit(Reyes.tr_fmt("MERCENARIUS: +%d DE ORO", MERCENARIUS_ORO), quien)
	if t.tiene_gambit(quien, "sacro"):
		var lista: Array = t.vetadas.get(rival, [])
		lista.append(hasta)
		t.vetadas[rival] = lista
		c.gambit_salta.emit("sacro", quien, [hasta] as Array[Vector2i])
	if t.tiene_gambit(quien, "sanguis"):
		var heridas: Array[Vector2i] = []
		for d: Vector2i in Movimientos.OCHO:
			var v: Pieza = t.pieza_en(hasta + d)
			if v != null and v.bando == rival and Habilidades.sangrar(v):
				heridas.append(hasta + d)
		if not heridas.is_empty():
			c.gambit_salta.emit("sanguis", quien, heridas)
		c.estado_cambiado.emit()
	if t.tiene_gambit(quien, "fulgur") and int(c.fulgur[quien]) < 2:
		var prob: int = 2 if int(c.fulgur[quien]) == 0 else 4
		if c.azar.randi_range(1, prob) == 1:
			c.fulgur[quien] = int(c.fulgur[quien]) + 1
			c.turno.dar_extras(1)
			if t.pieza_en(hasta) == p:
				c.gambit_salta.emit("fulgur", quien, [hasta] as Array[Vector2i])
			c.aviso.emit("FULGUR: +1 MOVIMIENTO", quien)
	var sigue: bool = t.pieza_en(hasta) == p and not p.es_rey()
	# Exitum (de la que cae): 1/3 explota la captora y las suyas de al lado
	if sigue and t.tiene_gambit(capturada.bando, "exitum") and c.azar.randi_range(1, EXITUM_PROB) == 1:
		c.gambit_salta.emit("exitum", rival, [hasta] as Array[Vector2i])
		for d: Vector2i in [Vector2i.ZERO] + Movimientos.OCHO:
			var v2: Pieza = t.pieza_en(hasta + d)
			if v2 != null and v2.bando == quien and not v2.es_rey() and not v2.es_objeto():
				t.explotar(hasta + d)
		c.aviso.emit("EXITUM: ¡EXPLOTA!", capturada.bando)
		return
	# Instabilis (del rival): 1/3 la captora muere
	if sigue and t.tiene_gambit(rival, "instabilis") and c.azar.randi_range(1, INSTABILIS_PROB) == 1:
		c.gambit_salta.emit("instabilis", rival, [hasta] as Array[Vector2i])
		t.capturar(hasta, TableroEstado.CausaBaja.INESTABILIDAD)
		c.aviso.emit("INSTABILIS: LA CAPTORA CAE", rival)


# Cuando muere una pieza de p.bando (Combate la escucha en el tablero).
static func al_perder(c: Combate, casilla: Vector2i, p: Pieza) -> void:
	var t: TableroEstado = c.tablero
	var b: String = p.bando
	if p.es_rey() and t.tiene_gambit(b, "rex_moritur"):
		# cae el rey: todo sube un nivel y el proximo turno mueves uno mas
		c.rey_caido_pendiente[b] = true
		c.gambit_salta.emit("rex_moritur", b, [casilla] as Array[Vector2i])
	if t.tiene_gambit(b, "vidua"):
		c.economia.ganar(b, VIDUA_ORO)
		c.gambit_salta.emit("vidua", b, [casilla] as Array[Vector2i])
		c.aviso.emit(Reyes.tr_fmt("VIDUA: +%d DE ORO", VIDUA_ORO), b)
	if t.tiene_gambit(b, "vindicta"):
		c.vindicta[b] = true


# Rex Moritur, despues de la jugada (las piezas ya estan quietas).
static func resolver_pendientes(c: Combate) -> void:
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		if not c.rey_caido_pendiente[b]:
			continue
		c.rey_caido_pendiente[b] = false
		for q: Vector2i in Cartas._evolucionables(c.tablero, b):
			Cartas.evolucionar(c, q)
		c.extras_pendientes[b] = int(c.extras_pendientes[b]) + 1
		c.aviso.emit("REX MORITUR: ¡TUS PIEZAS SUBEN DE NIVEL!", b)


# ¿Sigue vivo ese bando? Con Rex Moritur, mientras le quede una pieza.
static func vivo(t: TableroEstado, bando: String) -> bool:
	if t.rey_de(bando) != Vector2i(-1, -1):
		return true
	if not t.tiene_gambit(bando, "rex_moritur"):
		return false
	for q: Vector2i in t.casillas_de(bando):
		if not t.pieza_en(q).es_objeto():
			return true
	return false


# Casillas al azar sin piezas del dueno ni reyes ni bloqueadas.
static func _casillas_al_azar(c: Combate, dueno: String, cantidad: int) -> Array[Vector2i]:
	var t: TableroEstado = c.tablero
	var cand: Array[Vector2i] = []
	for y: int in t.alto:
		for x: int in t.ancho:
			var q := Vector2i(x, y)
			if not t.transitable(q):
				continue
			var v: Pieza = t.pieza_en(q)
			if v != null and (v.bando == dueno or v.es_rey() or v.es_objeto()):
				continue
			cand.append(q)
	var out: Array[Vector2i] = []
	for i: int in mini(cantidad, cand.size()):
		out.append(cand.pop_at(c.azar.randi_range(0, cand.size() - 1)))
	return out


# Turbatio: baraja las casillas de las piezas del rival (no su rey).
static func _turbatio(c: Combate, rival: String) -> void:
	var t: TableroEstado = c.tablero
	var sitios: Array[Vector2i] = Cartas._no_reyes(t, rival)
	if sitios.size() < 2:
		return
	c.barajando.emit(sitios)
	var piezas: Array[Pieza] = []
	for q: Vector2i in sitios:
		piezas.append(t.quitar(q))
	for q: Vector2i in sitios:
		t.poner(q, piezas.pop_at(c.azar.randi_range(0, piezas.size() - 1)))
	Habilidades.revisar_cadenas(t)
	c.aviso.emit("TURBATIO: EL RIVAL SE DESORDENA", Bando.contrario(rival))


# Tabula Possesum: el tablero se come una rival, le veta casillas o te
# devuelve una caida. Si el elegido no puede, prueba otro.
static func _tabula(c: Combate, bando: String) -> void:
	var t: TableroEstado = c.tablero
	var rival: String = Bando.contrario(bando)
	var estados: Array[String] = ["come", "veta", "revive"]
	while not estados.is_empty():
		var e: String = estados.pop_at(c.azar.randi_range(0, estados.size() - 1))
		match e:
			"come":
				var vs: Array[Vector2i] = Cartas._no_reyes(t, rival)
				if vs.is_empty():
					continue
				var presa: Vector2i = vs[c.azar.randi_range(0, vs.size() - 1)]
				c.gambit_salta.emit("tabula_come", bando, [presa] as Array[Vector2i])
				t.capturar(presa)
				c.aviso.emit("TABULA: EL TABLERO DEVORA UNA PIEZA", bando)
				return
			"veta":
				var libres: Array[Vector2i] = []
				for y: int in t.alto:
					for x: int in t.ancho:
						if t.transitable(Vector2i(x, y)) and not t.hay_pieza(Vector2i(x, y)):
							libres.append(Vector2i(x, y))
				if libres.is_empty():
					continue
				var cerradas: Array[Vector2i] = []
				for i: int in mini(TABULA_VETADAS, libres.size()):
					cerradas.append(libres.pop_at(c.azar.randi_range(0, libres.size() - 1)))
				t.vetadas[rival] = (t.vetadas.get(rival, []) as Array) + cerradas
				c.gambit_salta.emit("tabula_veta", bando, cerradas)
				c.aviso.emit("TABULA: EL TABLERO CIERRA CASILLAS", bando)
				return
			"revive":
				var caidos: Array = c.cementerio[bando]
				if caidos.is_empty():
					continue
				var sitios: Array[Vector2i] = Economia.casillas_despliegue(t, bando, String(caidos.back()))
				if sitios.is_empty():
					continue
				var sitio_vuelve: Vector2i = sitios[c.azar.randi_range(0, sitios.size() - 1)]
				c.gambit_salta.emit("tabula_revive", bando, [sitio_vuelve] as Array[Vector2i])
				t.colocar(sitio_vuelve, String(caidos.pop_back()), bando).recien_desplegada = true
				c.aviso.emit("TABULA: EL TABLERO TE DEVUELVE UNA PIEZA", bando)
				return
