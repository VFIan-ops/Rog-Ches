class_name Habilidades
extends RefCounted

# =========================================================
#  HABILIDADES de las piezas, sin nodos. Las llama Combate; aqui solo estan
#  las reglas.
#
#  Al moverse o al capturar (tras_jugada):
#  - ARANA: la pieza rival que pisa (o cruza deslizandose) una casilla que
#    amenaza una arana queda envenenada 5 rondas. El rey no se envenena.
#  - EMPERADOR: al moverse congela a las piezas rivales de su alrededor (no al
#    rey ni a otro emperador): no se mueven en su proximo turno.
#  - TORRE BASTION: al moverse empuja 1 casilla hacia fuera a las piezas de
#    alrededor (no al rey). Si no hay sitio detras, rebota y se queda. Si se
#    sale del tablero: el rival muere, la propia se queda.
#  - LOBO: con 3 lobos o mas, al moverse hace sangrar a los rivales de al
#    lado (veneno de 3 rondas).
#  - BRUJA: al capturar deja un peon suyo en la casilla de la que sale.
#  - APRENDIZ: el baby alfil a las 3 capturas pasa a alfil; la torre
#    ornamentada, a torre.
#  - PEGASO: al capturar gana un movimiento extra.
#  - PEON CHINO: si tras comer puede volver a saltar, sigue (la cadena); la
#    jugada no se acaba hasta que no puede o lo deja.
#
#  Acciones en vez de moverse (acciones / hacer_accion / usar_hilos):
#  - ASESINO, Ejecutor: elimina sin moverse a una pieza rival de al lado que
#    este tocada (envenenada, sangrando, congelada o encadenada). Gasta su
#    movimiento.
#  - GRILLETE: encadena a la primera pieza rival que ve en recto o diagonal
#    (no al rey). La presa no se mueve; el grillete avanza por la cadena
#    (Movimientos). Gasta el movimiento.
#  - MARIONETISTA, Hilos: carga 1 al empezar cada turno suyo; con 3, en vez
#    de moverse mueve una pieza rival a 2 casillas o menos (no el rey, ni
#    congelada, ni encadenada) con su movimiento: a vacia o comiendose a una
#    de las suyas. No puede dejar en jaque al rey propio. Gasta el normal.
#
#  Al pasar el tiempo:
#  - Veneno: baja 1 al empezar cada ronda; a 0, la pieza muere.
#  - Hielo: baja 1 al acabar cada turno de su dueno.
#
#  CABALLO GUERRERO / ARQUERO: matan sin moverse, como el rey
#  Verdugo / Vidente pero cada turno (Reyes.GOLPE / Reyes.DISPARO).
#
#  ABANDERADO: su despliegue esta en Economia.casillas_despliegue.
#  Lo de los reyes esta en Reyes. Una pieza protegida no se
#  ejecuta, no se cae del tablero y no se come con los hilos.
# =========================================================

const VENENO_RONDAS := 5
const SANGRADO_RONDAS := 3
const APRENDIZ_CAPTURAS := 3
const APRENDICES := {"baby_alfil": "alfil", "torre_ornamentada": "torre"}
const HILOS_CARGA := 3
const HILOS_ALCANCE := 2
const LOBOS_SANGRAN := 3

const EJECUTAR := "ejecutar"
const ENCADENAR := "encadenar"
const HILOS := "hilos"

# Las que no se deslizan: solo envenena la casilla donde caen.
const SALTADORAS: Array[String] = [
	"caballo", "caballo_guerrero", "caballo_arquero", "pegaso", "arana",
	"peon_chino", "lobo",
]


# ------------------------------------------------------------ al moverse

static func tras_jugada(c: Combate, desde: Vector2i, hasta: Vector2i, p: Pieza, capturada: Pieza) -> void:
	var t: TableroEstado = c.tablero
	_veneno_de_arana(c, desde, hasta, p)
	match p.tipo:
		"emperador":
			# Dominio Imperial: a 2 casillas
			var radio: int = 2 if c.activo(p.bando, "dominio_imperial") else 1
			var zona: Array[Vector2i] = _zona_helada(t, hasta, radio)
			c.onda_helada.emit(hasta, zona.filter(t.transitable))
			var heladas: int = congelar_alrededor(c, hasta, p.bando, radio)
			if heladas > 0:
				c.suceso.emit(p.bando, "congela", heladas)
		"torre_bastion":
			empujar_alrededor(c, hasta, p.bando)
		"lobo":
			if Movimientos.manada(t, p.bando) >= LOBOS_SANGRAN:
				_sangrar_alrededor(c, hasta, p.bando)
	if capturada == null:
		return
	match p.tipo:
		"bruja":
			if not t.hay_pieza(desde) and t.transitable(desde):
				t.colocar(desde, "peon", p.bando)
				c.aviso.emit("LA BRUJA INVOCA UN PEÓN", p.bando)
		"pegaso":
			c.turno.dar_extras(1)
			c.aviso.emit("PEGASO: +1 MOVIMIENTO EXTRA", p.bando)
	if APRENDICES.has(p.tipo):
		p.capturas += 1
		if p.capturas >= APRENDIZ_CAPTURAS:
			p.tipo = APRENDICES[p.tipo]
			p.capturas = 0
			c.cambiada.emit(hasta, p)
			c.aviso.emit("EL APRENDIZ HA APRENDIDO", p.bando)


# ¿Puede el peon chino de 'c' seguir comiendo saltando?
static func saltos_chino(c: Combate, casilla: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var p: Pieza = c.tablero.pieza_en(casilla)
	if p == null or p.tipo != "peon_chino":
		return out
	for m: Vector2i in Movimientos.legales(c.tablero, casilla):
		if absi(m.x - casilla.x) == 2:
			out.append(m)
	return out


static func _veneno_de_arana(c: Combate, desde: Vector2i, hasta: Vector2i, p: Pieza) -> void:
	var t: TableroEstado = c.tablero
	if p.es_rey() or t.pieza_en(hasta) != p:
		return
	var aranas: Array[Vector2i] = []
	var rival: String = Bando.contrario(p.bando)
	for a: Vector2i in t.casillas_de(rival):
		var ap: Pieza = t.pieza_en(a)
		# Rey del Enjambre: lo que amenaza su rey envenena igual
		if ap.tipo == "arana" or (ap.es_rey() and t.pasiva(rival) == "amenaza_venenosa"):
			aranas.append(a)
	if aranas.is_empty():
		return
	for casilla: Vector2i in casillas_recorridas(desde, hasta, p.tipo):
		for a: Vector2i in aranas:
			if Movimientos.ataca(t, a, casilla):
				if envenenar(p, VENENO_RONDAS):
					c.estado_cambiado.emit()
					c.aviso.emit("¡ENVENENADA!", rival)
					c.suceso.emit(rival, "envenena", 1)
					if t.pieza_en(a).es_rey():
						c.rey_actua.emit(rival, casilla)
				return


# Las casillas por las que pasa: las intermedias si va deslizandose en
# linea; solo el destino si salta.
static func casillas_recorridas(desde: Vector2i, hasta: Vector2i, tipo: String) -> Array[Vector2i]:
	var d: Vector2i = hasta - desde
	var en_linea: bool = d.x == 0 or d.y == 0 or absi(d.x) == absi(d.y)
	if tipo in SALTADORAS or not en_linea:
		return [hasta]
	var out: Array[Vector2i] = []
	var paso := Vector2i(signi(d.x), signi(d.y))
	var m: Vector2i = desde + paso
	while m != hasta:
		out.append(m)
		m += paso
	out.append(hasta)
	return out


# Envenena si no lo estaba ya (no se reinicia la cuenta). El rey, nunca.
static func envenenar(p: Pieza, rondas: int) -> bool:
	if p == null or p.es_rey() or p.veneno > 0 or p.inmune:
		return false
	p.veneno = rondas
	p.sangra = false
	return true


# Sangrado: un veneno mas corto. Si ya sangraba no cambia; si estaba
# envenenada se queda con la cuenta mas corta.
static func sangrar(p: Pieza) -> bool:
	if p == null or p.es_rey() or p.inmune or (p.sangra and p.veneno > 0):
		return false
	p.veneno = mini(p.veneno, SANGRADO_RONDAS) if p.veneno > 0 else SANGRADO_RONDAS
	p.sangra = true
	return true


static func _sangrar_alrededor(c: Combate, centro: Vector2i, bando: String) -> void:
	var n: int = 0
	for d: Vector2i in Movimientos.OCHO:
		var v: Pieza = c.tablero.pieza_en(centro + d)
		if v != null and v.bando != bando and sangrar(v):
			n += 1
	if n > 0:
		c.estado_cambiado.emit()
		c.aviso.emit("LA MANADA MUERDE", bando)


static func _zona_helada(t: TableroEstado, centro: Vector2i, radio: int) -> Array[Vector2i]:
	var zona: Array[Vector2i] = []
	for dy: int in range(-radio, radio + 1):
		for dx: int in range(-radio, radio + 1):
			var q: Vector2i = centro + Vector2i(dx, dy)
			if q != centro and t.dentro(q):
				zona.append(q)
	return zona


# Devuelve cuantas congela.
static func congelar_alrededor(c: Combate, centro: Vector2i, bando: String, radio: int = 1) -> int:
	var n: int = 0
	for q: Vector2i in _zona_helada(c.tablero, centro, radio):
		var v: Pieza = c.tablero.pieza_en(q)
		if v == null or v.bando == bando or v.es_rey() or v.tipo == "emperador" or v.inmune:
			continue
		v.congelada = maxi(v.congelada, 1)
		n += 1
	if n > 0:
		c.estado_cambiado.emit()
	return n


# 'veneno': rondas de veneno para las rivales que se mueven (0 = no envenena).
static func empujar_alrededor(c: Combate, centro: Vector2i, bando: String, veneno: int = 0) -> void:
	var t: TableroEstado = c.tablero
	for d: Vector2i in Movimientos.OCHO:
		var desde: Vector2i = centro + d
		var v: Pieza = t.pieza_en(desde)
		if v == null or v.es_rey() or v.es_objeto():
			continue
		var hasta: Vector2i = desde + d
		if not t.dentro(hasta):
			if v.bando != bando and not Movimientos.intocable(t, desde):
				t.capturar(desde, TableroEstado.CausaBaja.CAIDA, d)
				c.suceso.emit(bando, "empuja_fuera", 1)
			continue
		if t.hay_pieza(hasta) or not t.transitable(hasta):
			# Mejora de Torre Bastion: contra algo, la rival muere
			if v.bando != bando and not Movimientos.intocable(t, desde) and c.activo(bando, "mejora_de_torre_bastion"):
				t.capturar(desde, TableroEstado.CausaBaja.CHOQUE, d)
				c.suceso.emit(bando, "empuja_fuera", 1)
			continue                     # rebota
		t.mover(desde, hasta)
		if veneno > 0 and v.bando != bando:
			envenenar(v, veneno)


# ------------------------------------------------------------ el tiempo

# Al empezar cada ronda (turno de las blancas): baja el veneno y mueren las
# que llegan a 0. Devuelve cuantas han muerto.
static func pasar_ronda(c: Combate) -> int:
	var t: TableroEstado = c.tablero
	var muertas: int = 0
	var bajas_sangrado: int = 0
	var cambio: bool = false
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for casilla: Vector2i in t.casillas_de(b):
			var p: Pieza = t.pieza_en(casilla)
			if p.veneno <= 0:
				continue
			p.veneno -= 1
			cambio = true
			if p.veneno <= 0:
				# Carronero: el que tiene la carta cobra por la pieza rival que cae
				if c.activo(Bando.contrario(p.bando), "carronero"):
					c.economia.ganar(Bando.contrario(p.bando), Cartas.CARRONERO_ORO)
				var causa: TableroEstado.CausaBaja = TableroEstado.CausaBaja.SANGRADO if p.sangra else TableroEstado.CausaBaja.VENENO
				if p.sangra:
					bajas_sangrado += 1
				t.capturar(casilla, causa)
				muertas += 1
	if muertas > 0:
		var aviso: String = "EL VENENO SE COBRA SU PIEZA"
		if bajas_sangrado > 0:
			aviso = "BAJAS POR SANGRADO" if bajas_sangrado == muertas else "BAJAS POR VENENO Y SANGRADO"
		c.aviso.emit(aviso, "")
	if cambio:
		c.estado_cambiado.emit()
	return muertas


static func al_empezar_turno(c: Combate, bando: String) -> void:
	for casilla: Vector2i in c.tablero.casillas_de(bando):
		var p: Pieza = c.tablero.pieza_en(casilla)
		if p.tipo == "marionetista" and p.hilos < HILOS_CARGA:
			p.hilos += 1
			if p.hilos == HILOS_CARGA:
				c.aviso.emit("MARIONETISTA: HILOS LISTOS", bando)


static func al_acabar_turno(c: Combate, bando: String) -> void:
	var cambio: bool = false
	for casilla: Vector2i in c.tablero.casillas_de(bando):
		var p: Pieza = c.tablero.pieza_en(casilla)
		if p.congelada > 0:
			p.congelada -= 1
			cambio = true
	if cambio:
		c.estado_cambiado.emit()


# Borra las cadenas rotas: presa muerta, fuera de linea o tapada.
static func revisar_cadenas(t: TableroEstado) -> bool:
	var cambio: bool = false
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for casilla: Vector2i in t.casillas_de(b):
			var g: Pieza = t.pieza_en(casilla)
			if g.presa != null and Movimientos.presa_de(t, casilla) == Vector2i(-1, -1):
				g.presa = null
				cambio = true
	return cambio


# ¿La tiene un grillete vivo encadenada (y la cadena sigue valida)?
static func encadenada(t: TableroEstado, p: Pieza) -> bool:
	if p == null:
		return false
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for casilla: Vector2i in t.casillas_de(b):
			var g: Pieza = t.pieza_en(casilla)
			if g.presa == p and Movimientos.presa_de(t, casilla) != Vector2i(-1, -1):
				return true
	return false


# ¿Puede esta pieza actuar este turno? (le toca, no esta congelada ni
# encadenada, no se ha desplegado ahora y queda movimiento para su tipo)
static func puede_actuar(c: Combate, p: Pieza) -> bool:
	return p != null and not c.acabado and p.bando == c.turno.bando and p.congelada <= 0 \
		and not encadenada(c.tablero, p) and not _recien_llegada(c, p) and c.turno.puede_mover_tipo(p.tipo) \
		and not (c.activo(p.bando, "asalto_coordinado") and p in c.movidas_turno) \
		and not Cartas.frenada(c, p)


# Desplegada este turno, asi que aun no se mueve (salvo una comun con el Toque
# de Corneta).
static func _recien_llegada(c: Combate, p: Pieza) -> bool:
	return p.recien_desplegada and not (c.turno.corneta and Turno.es_comun(p.tipo))


# Por que no puede hacer nada ahora la pieza p del bando que juega ("" =
# si puede). Lo dice la escena al pulsarla; mismo orden que puede_actuar.
static func por_que_quieta(c: Combate, p: Pieza) -> String:
	if p == null or c.acabado or p.bando != c.turno.bando:
		return ""
	if p.congelada > 0:
		return "ESTA PIEZA ESTÁ CONGELADA"
	if encadenada(c.tablero, p):
		return "ESTA PIEZA ESTÁ ENCADENADA"
	if _recien_llegada(c, p):
		return "ESTA PIEZA NO PUEDE MOVERSE EL MISMO TURNO EN QUE SE DESPLIEGA"
	if not c.turno.puede_mover_tipo(p.tipo):
		if Turno.es_comun(p.tipo):
			return "YA HAS USADO LA INFANTERÍA ESTE TURNO"
		if c.turno.infanteria_libre:
			return "INFANTERÍA: MUEVE UNA PIEZA COMÚN O PASA TURNO"
		return "NO TE QUEDAN MOVIMIENTOS: PASA TURNO"
	if c.activo(p.bando, "asalto_coordinado") and p in c.movidas_turno:
		return "YA MOVISTE ESA PIEZA, USA OTRA"
	if Cartas.frenada(c, p):
		return "PRIORIDAD ALTERADA:\nSOLO PUEDES MOVER TU ÚLTIMA PIEZA"
	var donde: Vector2i = c.tablero.casilla_de(p)
	if c.cadena == Vector2i(-1, -1) and c.jugadas(donde).is_empty() and acciones(c, donde).is_empty():
		if Movimientos.en_jaque(c.tablero, p.bando):
			return "ESTÁS EN JAQUE: ESA PIEZA NO LO PARA"
		return "ESTA PIEZA NO TIENE A DÓNDE IR"
	return ""


# ------------------------------------------------------------ acciones

# Casilla -> accion (EJECUTAR, ENCADENAR o HILOS) de la pieza de 'desde'.
static func acciones(c: Combate, desde: Vector2i) -> Dictionary:
	var out: Dictionary = {}
	var t: TableroEstado = c.tablero
	var p: Pieza = t.pieza_en(desde)
	if c.cadena != Vector2i(-1, -1) or not puede_actuar(c, p):
		return out
	match p.tipo:
		"rey":
			return Reyes.acciones(c, desde, p)
		"caballo_guerrero", "caballo_arquero":
			# el guerrero mata al de al lado; el arquero dispara a 2 (recto o
			# diagonal, por encima). Sin moverse, cada turno.
			var guerrero: bool = p.tipo == "caballo_guerrero"
			for d: Vector2i in Movimientos.OCHO:
				var m: Vector2i = desde + (d if guerrero else d * 2)
				var v: Pieza = t.pieza_en(m)
				if v == null or v.bando == p.bando or v.es_rey() or Movimientos.intocable(t, m) or not t.transitable(m):
					continue
				out[m] = Reyes.GOLPE if guerrero else Reyes.DISPARO
		"asesino":
			var normales: Array[Vector2i] = Movimientos.pseudo(t, desde)
			for d: Vector2i in Movimientos.OCHO:
				var v: Pieza = t.pieza_en(desde + d)
				if v == null or v.bando == p.bando or v.es_rey() or Movimientos.intocable(t, desde + d) or (desde + d) in normales:
					continue
				if v.veneno > 0 or v.congelada > 0 or encadenada(t, v):
					out[desde + d] = EJECUTAR
		"grillete":
			if Movimientos.en_jaque(t, p.bando):
				return out
			var presa: Vector2i = Movimientos.presa_de(t, desde)
			for d: Vector2i in Movimientos.OCHO:
				var m: Vector2i = desde + d
				while t.transitable(m) and not t.hay_pieza(m):
					m += d
				var v: Pieza = t.pieza_en(m)
				if v != null and v.bando != p.bando and not v.es_rey() and m != presa:
					out[m] = ENCADENAR
		"marionetista":
			if p.hilos < HILOS_CARGA or c.turno.normales <= 0:
				return out
			for dy: int in range(-HILOS_ALCANCE, HILOS_ALCANCE + 1):
				for dx: int in range(-HILOS_ALCANCE, HILOS_ALCANCE + 1):
					var m: Vector2i = desde + Vector2i(dx, dy)
					var v: Pieza = t.pieza_en(m)
					if v == null or v.bando == p.bando or v.es_rey() or v.es_objeto() or v.congelada > 0 or encadenada(t, v):
						continue
					if not destinos_hilos(c, desde, m).is_empty():
						out[m] = HILOS
	return out


# Ejecutar o encadenar. Devuelve si se ha hecho.
static func hacer_accion(c: Combate, desde: Vector2i, objetivo: Vector2i) -> bool:
	var tipo: String = acciones(c, desde).get(objetivo, "")
	var t: TableroEstado = c.tablero
	var p: Pieza = t.pieza_en(desde)
	match tipo:
		EJECUTAR:
			c.turno.gastar(p.tipo)
			t.capturar(objetivo)
			c.aviso.emit("¡EJECUTADA!", p.bando)
			Reyes.contar_captura(c, p.bando)
		ENCADENAR:
			c.turno.gastar(p.tipo)
			p.presa = t.pieza_en(objetivo)
			c.estado_cambiado.emit()
			c.aviso.emit("¡ENCADENADA!", p.bando)
		Reyes.GOLPE, Reyes.DISPARO:
			if p.es_rey():
				Reyes.atacar(c, desde, objetivo)
			else:
				c.turno.gastar(p.tipo)
				t.capturar(objetivo)
				c.aviso.emit("¡GOLPE!" if tipo == Reyes.GOLPE else "¡FLECHAZO!", p.bando)
				Reyes.contar_captura(c, p.bando)
		_:
			return false
	return true


# A donde puede mandar el marionetista de 'm' a la pieza rival de 'objetivo'.
static func destinos_hilos(c: Combate, m: Vector2i, objetivo: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var t: TableroEstado = c.tablero
	var yo: Pieza = t.pieza_en(m)
	var v: Pieza = t.pieza_en(objetivo)
	if yo == null or v == null or v.bando == yo.bando:
		return out
	var cand: Array[Vector2i] = []
	for d: Vector2i in Movimientos.pseudo(t, objetivo):
		if t.hay_pieza(d) or (v.tipo == "peon_chino" and absi(d.x - objetivo.x) == 2):
			continue
		cand.append(d)
	# comiendose a una de las suyas (no al rey)
	if v.tipo != "peon_chino" and v.tipo != "abanderado":
		for casilla: Vector2i in t.casillas_de(v.bando):
			if casilla == objetivo or t.pieza_en(casilla).es_rey() or Movimientos.intocable(t, casilla):
				continue
			if Movimientos.ataca(t, objetivo, casilla):
				cand.append(casilla)
	for d: Vector2i in cand:
		var sim: TableroEstado = t.copiar()
		sim.mover(objetivo, d)
		if not Movimientos.en_jaque(sim, yo.bando):
			out.append(d)
	return out


static func usar_hilos(c: Combate, m: Vector2i, objetivo: Vector2i, destino: Vector2i) -> bool:
	if acciones(c, m).get(objetivo, "") != HILOS or not destino in destinos_hilos(c, m, objetivo):
		return false
	var yo: Pieza = c.tablero.pieza_en(m)
	c.turno.gastar(yo.tipo)
	yo.hilos = 0
	c.tablero.mover(objetivo, destino)
	c.estado_cambiado.emit()
	c.aviso.emit("HILOS: LA MARIONETA SE MUEVE", yo.bando)
	return true
