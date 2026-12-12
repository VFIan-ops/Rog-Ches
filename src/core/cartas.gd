class_name Cartas
extends RefCounted

# =========================================================
#  CARTAS, sin nodos. Los textos y la rareza estan en datos/cartas/*.tres
#  (CartaDef); aqui esta lo que HACE cada una.
#
#  Reglas de uso (Combate.usar_carta):
#  - Solo en tu turno, como mucho LIMITE_POR_TURNO cartas.
#  - Una carta que no puede hacer nada no se gasta (puede_usar da el motivo).
#  - Las que piden pieza (OBJETIVO) se juegan en dos clics: la carta y la
#    casilla. objetivos() dice que casillas valen.
#  - Las piezas que aparecen por una carta salen junto a tu rey (las casillas
#    de despliegue) y no se mueven ese turno, como las desplegadas.
#
#  Se van metiendo por tandas: IMPLEMENTADAS es la lista de las que ya
#  funcionan, y los sobres solo reparten esas.
# =========================================================

const LIMITE_POR_TURNO := 2

# Tanda 1
const IMPLEMENTADAS: Array[String] = [
	# oro y suerte
	"moneda_antigua", "tesoro_real", "saqueo", "cara_o_cruz", "dados_del_caos",
	"golpe_fortuito", "fortuna",
	# movimientos
	"super_turno", "carga_de_caballeria", "toque_de_corneta", "marcha_forzada",
	# piezas nuevas
	"hermandad", "muralla_china", "llamada_de_la_manada", "peloton_peon",
	"refuerzos_inesperados", "ejercito_aleatorio", "refuerzos_de_elite",
	"la_ultima_legion", "inversion_dudosa",
	# mejoras
	"evolucion", "mejora_aleatoria", "fiebre_del_arconte", "promocion_exclusiva",
	"caballo_guerrero", "caballo_arquero", "caballo_torre", "caballo_alfil",
	"mejora_de_caballo", "hilos_tensos", "pocion_extrana",
	# estados
	"cura", "casilla_trampa", "congelacion_absoluta", "sangria", "marea_roja",
	"contagio",
	# tablero
	"pulso_telurico", "retirada", "tiron_de_cadena",
]

# Que pieza pide cada carta: "propia" o "rival". Las demas, ninguna.
const OBJETIVO := {
	"cura": "propia", "sangria": "propia", "retirada": "propia",
	"caballo_guerrero": "propia", "caballo_arquero": "propia",
	"caballo_torre": "propia", "caballo_alfil": "propia",
	"mejora_de_caballo": "propia", "hilos_tensos": "propia",
	"pocion_extrana": "propia", "tiron_de_cadena": "propia",
	"casilla_trampa": "rival", "congelacion_absoluta": "rival",
}

const CARA_MOVIMIENTOS := 2
const DADOS_CARAS: Array[String] = ["oro", "sin_oro", "congelar", "movimiento", "movimientos", "turno"]
const DADOS_ORO := 10
const DADOS_ORO_PERDIDO := 5
const SUPER_TURNO_EXTRAS := 2          # mueves 3 veces: el normal y 2 mas
const TESORO := 30
const POCION_HIELO := 3
const TRAMPA_RONDAS := 5


static func pide_objetivo(id: String) -> bool:
	return OBJETIVO.has(id)


# Las casillas que vale tocar para esa carta (vacio si no pide pieza).
static func objetivos(c: Combate, bando: String, id: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not OBJETIVO.has(id):
		return out
	var t: TableroEstado = c.tablero
	var lado: String = bando if OBJETIVO[id] == "propia" else Bando.contrario(bando)
	for casilla: Vector2i in t.casillas_de(lado):
		if _vale(c, bando, id, casilla):
			out.append(casilla)
	out.sort()
	return out


static func _vale(c: Combate, bando: String, id: String, casilla: Vector2i) -> bool:
	var t: TableroEstado = c.tablero
	var p: Pieza = t.pieza_en(casilla)
	if p == null or p.es_rey():
		return false
	match id:
		"cura":
			return p.veneno > 0 or p.congelada > 0 or Habilidades.encadenada(t, p)
		"sangria":
			for d: Vector2i in Movimientos.OCHO:
				var v: Pieza = t.pieza_en(casilla + d)
				if v != null and v.bando != bando and not v.es_rey():
					return true
			return false
		"retirada":
			return c.economia.hay_hueco(bando)
		"caballo_guerrero", "caballo_arquero", "caballo_torre", "caballo_alfil", "mejora_de_caballo":
			return p.tipo == "caballo"
		"hilos_tensos":
			return p.tipo == "marionetista" and p.hilos < Habilidades.HILOS_CARGA
		"pocion_extrana":
			return true
		"tiron_de_cadena":
			var presa: Vector2i = Movimientos.presa_de(t, casilla)
			return p.tipo == "grillete" and presa != Vector2i(-1, -1) and not t.pieza_en(presa).protegida
		"casilla_trampa":
			return p.veneno <= 0
		"congelacion_absoluta":
			return p.congelada <= 0
	return false


# "" si se puede usar ya; si no, el motivo (para el HUD).
static func puede_usar(c: Combate, bando: String, id: String) -> String:
	if not id in IMPLEMENTADAS:
		return "ESTA CARTA AUN NO FUNCIONA"
	var t: TableroEstado = c.tablero
	if OBJETIVO.has(id):
		return "" if not objetivos(c, bando, id).is_empty() else "NO HAY A QUIEN APLICARLA"
	match id:
		"carga_de_caballeria":
			return "" if _contar(t, bando, Turno.es_caballo) > 0 else "NO TIENES CABALLOS"
		"hermandad", "muralla_china", "llamada_de_la_manada", "ejercito_aleatorio", \
				"refuerzos_de_elite", "la_ultima_legion":
			return "" if not Economia.casillas_despliegue(t, bando, "caballo").is_empty() else "NO HAY SITIO JUNTO A TU REY"
		"peloton_peon":
			return "" if not _fila_para_peones(t, bando).is_empty() else "NO HAY SITIO PARA EL PELOTÓN"
		"inversion_dudosa":
			return "" if c.economia.hay_hueco(bando) else "INVENTARIO LLENO"
		"fortuna":
			return ""
		"evolucion", "mejora_aleatoria":
			return "" if not _evolucionables(t, bando).is_empty() else "NO HAY PIEZAS QUE PUEDAN EVOLUCIONAR"
		"fiebre_del_arconte":
			return "" if _contar(t, bando, func(tipo: String) -> bool: return tipo == "reina") > 0 \
				or c.corona_a[bando] != "arconte" else "YA TIENES LA FIEBRE"
		"promocion_exclusiva":
			return "" if c.corona_a[bando] != "arconte" else "YA ESTÁ ACTIVA"
		"marcha_forzada":
			return "" if not _peones_que_avanzan(t, bando).is_empty() else "NINGÚN PEÓN PUEDE AVANZAR"
		"marea_roja":
			return "" if _contar(t, Bando.contrario(bando), func(tipo: String) -> bool: return tipo != "rey") > 0 else "EL RIVAL NO TIENE PIEZAS"
		"contagio":
			for casilla: Vector2i in t.casillas_de(Bando.contrario(bando)):
				if t.pieza_en(casilla).veneno > 0:
					return ""
			return "NINGUNA PIEZA RIVAL ESTÁ ENVENENADA"
		"golpe_fortuito":
			return "" if _contar(t, bando, func(tipo: String) -> bool: return tipo != "rey") \
				+ _contar(t, Bando.contrario(bando), func(tipo: String) -> bool: return tipo != "rey") > 0 else "NO HAY PIEZAS"
		"pulso_telurico":
			return "" if t.rey_de(Bando.contrario(bando)) != Vector2i(-1, -1) else "NO HAY REY RIVAL"
	return ""


# Hace el efecto. Devuelve si se ha usado (si no, la carta se queda).
static func usar(c: Combate, bando: String, id: String, objetivo: Vector2i = Vector2i(-1, -1)) -> bool:
	if puede_usar(c, bando, id) != "":
		return false
	if OBJETIVO.has(id) and not objetivo in objetivos(c, bando, id):
		return false
	var t: TableroEstado = c.tablero
	var rival: String = Bando.contrario(bando)
	var eco: Economia = c.economia
	var p: Pieza = t.pieza_en(objetivo) if t.dentro(objetivo) else null
	match id:
		# ---- oro y suerte
		"moneda_antigua":
			var n: int = c.azar.randi_range(7, 14)
			eco.ganar(bando, n)
			c.aviso.emit(Reyes.tr_fmt("+%d DE ORO", n), bando)
		"tesoro_real":
			eco.ganar(bando, TESORO)
			c.aviso.emit(Reyes.tr_fmt("+%d DE ORO", TESORO), bando)
		"saqueo":
			if c.azar.randi_range(0, 1) == 0:
				var robo: int = mini(c.azar.randi_range(10, 20), int(eco.oro[rival]))
				eco.pagar(rival, robo)
				eco.ganar(bando, robo)
				c.aviso.emit(Reyes.tr_fmt("SAQUEO: ROBAS %d DE ORO", robo), bando)
			else:
				var pierde: int = mini(c.azar.randi_range(1, 5), int(eco.oro[bando]))
				eco.pagar(bando, pierde)
				c.aviso.emit(Reyes.tr_fmt("SAQUEO FALLIDO: PIERDES %d DE ORO", pierde), bando)
		"cara_o_cruz":
			if c.azar.randi_range(0, 1) == 0:
				c.turno.dar_extras(CARA_MOVIMIENTOS)
				c.aviso.emit("CARA: MUEVES 2 VECES MÁS", bando)
			else:
				c.acabar_turno_tras_carta = true
				c.aviso.emit("CRUZ: SE ACABA TU TURNO", bando)
		"dados_del_caos":
			_dado(c, bando)
		"golpe_fortuito":
			var lado: String = rival if c.azar.randi_range(1, 3) <= 2 else bando
			var victimas: Array[Vector2i] = _no_reyes(t, lado)
			if victimas.is_empty():
				lado = Bando.contrario(lado)
				victimas = _no_reyes(t, lado)
			t.capturar(victimas[c.azar.randi_range(0, victimas.size() - 1)])
			c.aviso.emit("¡BOOM! EXPLOTA UNA PIEZA RIVAL" if lado == rival else "¡BOOM! EXPLOTA UNA PIEZA TUYA", bando)
		"fortuna":
			var cartas: Array[String] = c.tienda.abrir_sobre_gratis(eco, bando, c.turno.numero)
			c.sobre_abierto.emit(bando, cartas)
		# ---- movimientos
		"super_turno":
			c.turno.dar_extras(SUPER_TURNO_EXTRAS)
			c.aviso.emit("SUPER TURNO: MUEVES 3 VECES", bando)
		"carga_de_caballeria":
			var k: int = _contar(t, bando, Turno.es_caballo)
			c.turno.extras_caballo += k
			c.aviso.emit(Reyes.tr_fmt("CARGA: +%d MOVIMIENTOS DE CABALLO", k), bando)
		"toque_de_corneta":
			c.turno.infanteria_libre = true
			for casilla: Vector2i in t.casillas_de(bando):
				var q: Pieza = t.pieza_en(casilla)
				if Turno.es_comun(q.tipo):
					q.recien_desplegada = false
			c.aviso.emit("TOQUE DE CORNETA: +1 INFANTERÍA", bando)
		"marcha_forzada":
			for casilla: Vector2i in _peones(t, bando):
				var destino: Vector2i = casilla + Bando.adelante(bando)
				if not t.transitable(destino) or t.hay_pieza(destino):
					continue
				t.mover(casilla, destino)
				var peon: Pieza = t.pieza_en(destino)
				if Movimientos.corona_en(t, bando, destino):
					peon.tipo = String(c.corona_a[bando])
					c.coronada.emit(destino, peon)
			c.aviso.emit("MARCHA FORZADA", bando)
		# ---- piezas nuevas
		"hermandad":
			_aparecer(c, bando, ["asesino", "asesino"])
		"muralla_china":
			_aparecer(c, bando, ["peon_chino", "peon_chino"])
		"llamada_de_la_manada":
			_aparecer(c, bando, ["lobo", "lobo", "lobo", "lobo"])
		"peloton_peon":
			for casilla: Vector2i in _fila_para_peones(t, bando):
				t.colocar(casilla, "peon", bando).recien_desplegada = true
		"refuerzos_inesperados":
			var tipos: Array[String] = []
			for i: int in c.azar.randi_range(0, 5):
				tipos.append(_al_azar(c, [Rareza.COMUN]))
			if tipos.is_empty():
				c.aviso.emit("NO LLEGA NADIE...", bando)
			_aparecer(c, bando, tipos)
		"ejercito_aleatorio":
			_aparecer(c, bando, [_al_azar(c, Rareza.ORDEN), _al_azar(c, Rareza.ORDEN)])
		"refuerzos_de_elite":
			var buenas: Array[String] = [Rareza.RARA, Rareza.EPICA, Rareza.LEGENDARIA]
			_aparecer(c, bando, [_al_azar(c, buenas), _al_azar(c, buenas)])
		"la_ultima_legion":
			var buenas2: Array[String] = [Rareza.RARA, Rareza.EPICA, Rareza.LEGENDARIA]
			var legion: Array[String] = []
			for i: int in 4:
				legion.append(_al_azar(c, buenas2))
			_aparecer(c, bando, legion)
		"inversion_dudosa":
			var tipo: String = _al_azar(c, Rareza.ORDEN)
			eco.guardar(bando, tipo)
			c.aviso.emit(TranslationServer.translate("INVERSIÓN: ") + TranslationServer.translate(Catalogo.pieza(tipo).nombre).to_upper(), bando)
		# ---- mejoras
		"evolucion":
			Reyes.evolucionar_menor(c, bando)
		"mejora_aleatoria":
			var cands: Array[Vector2i] = _evolucionables(t, bando)
			evolucionar(c, cands[c.azar.randi_range(0, cands.size() - 1)])
		"fiebre_del_arconte":
			for casilla: Vector2i in t.casillas_de(bando):
				var q2: Pieza = t.pieza_en(casilla)
				if q2.tipo == "reina":
					q2.tipo = "arconte"
					c.cambiada.emit(casilla, q2)
			c.corona_a[bando] = "arconte"
			c.fiebre_arconte[bando] = true
			c.aviso.emit("FIEBRE DEL ARCONTE", bando)
		"promocion_exclusiva":
			c.corona_a[bando] = "arconte"
			c.aviso.emit("TUS PEONES CORONARÁN EN ARCONTE", bando)
		"caballo_guerrero", "caballo_arquero", "caballo_torre", "caballo_alfil":
			_cambiar(c, objetivo, id)
		"mejora_de_caballo":
			_cambiar(c, objetivo, Reyes.CABALLOS_EVOLUCIONADOS[c.azar.randi_range(0, 3)])
		"hilos_tensos":
			p.hilos = Habilidades.HILOS_CARGA
			c.estado_cambiado.emit()
			c.aviso.emit("MARIONETISTA: HILOS LISTOS", bando)
		"pocion_extrana":
			_pocion(c, objetivo, p)
		# ---- estados
		"cura":
			p.veneno = 0
			p.sangra = false
			p.congelada = 0
			for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
				for g: Vector2i in t.casillas_de(b):
					if t.pieza_en(g).presa == p:
						t.pieza_en(g).presa = null
			c.estado_cambiado.emit()
			c.aviso.emit("¡CURADA!", bando)
		"casilla_trampa":
			Habilidades.envenenar(p, TRAMPA_RONDAS)
			c.estado_cambiado.emit()
			c.aviso.emit("¡ENVENENADA!", bando)
		"congelacion_absoluta":
			p.congelada = maxi(p.congelada, 1)
			c.estado_cambiado.emit()
			c.aviso.emit("¡CONGELADA!", bando)
		"sangria":
			for d: Vector2i in Movimientos.OCHO:
				var v2: Pieza = t.pieza_en(objetivo + d)
				if v2 != null and v2.bando != bando:
					Habilidades.sangrar(v2)
			c.estado_cambiado.emit()
			c.aviso.emit("SANGRÍA", bando)
		"marea_roja":
			for casilla: Vector2i in t.casillas_de(rival):
				Habilidades.sangrar(t.pieza_en(casilla))
			c.estado_cambiado.emit()
			c.aviso.emit("MAREA ROJA", bando)
		"contagio":
			var nuevas: Dictionary = {}   # Pieza -> sangra
			for casilla: Vector2i in t.casillas_de(rival):
				var foco: Pieza = t.pieza_en(casilla)
				if foco.veneno <= 0:
					continue
				for d: Vector2i in Movimientos.OCHO:
					var v: Pieza = t.pieza_en(casilla + d)
					if v != null and v.bando == rival and not v.es_rey() and v.veneno <= 0:
						nuevas[v] = foco.sangra
			for v: Pieza in nuevas:
				if nuevas[v]:
					Habilidades.sangrar(v)
				else:
					Habilidades.envenenar(v, Habilidades.VENENO_RONDAS)
			c.estado_cambiado.emit()
			c.aviso.emit(Reyes.tr_fmt("CONTAGIO: %d PIEZAS", nuevas.size()), bando)
		# ---- tablero
		"pulso_telurico":
			Habilidades.empujar_alrededor(c, t.rey_de(rival), bando)
			c.aviso.emit("PULSO TELÚRICO", bando)
		"retirada":
			t.quitar(objetivo)
			eco.guardar(bando, p.tipo)
			c.aviso.emit("RETIRADA: VUELVE AL INVENTARIO", bando)
		"tiron_de_cadena":
			t.capturar(Movimientos.presa_de(t, objetivo))
			Reyes.contar_captura(c, bando)
			c.aviso.emit("TIRÓN DE CADENA", bando)
		_:
			return false
	return true


# ------------------------------------------------------------ ayudas

static func _dado(c: Combate, bando: String) -> void:
	var cara: String = DADOS_CARAS[c.azar.randi_range(0, DADOS_CARAS.size() - 1)]
	var eco: Economia = c.economia
	match cara:
		"oro":
			eco.ganar(bando, DADOS_ORO)
			c.aviso.emit(Reyes.tr_fmt("DADO: +%d DE ORO", DADOS_ORO), bando)
		"sin_oro":
			var n: int = mini(DADOS_ORO_PERDIDO, int(eco.oro[bando]))
			eco.pagar(bando, n)
			c.aviso.emit(Reyes.tr_fmt("DADO: PIERDES %d DE ORO", n), bando)
		"congelar":
			var vs: Array[Vector2i] = _no_reyes(c.tablero, Bando.contrario(bando))
			if not vs.is_empty():
				var v: Pieza = c.tablero.pieza_en(vs[c.azar.randi_range(0, vs.size() - 1)])
				v.congelada = maxi(v.congelada, 1)
				c.estado_cambiado.emit()
			c.aviso.emit("DADO: CONGELAS UNA PIEZA RIVAL", bando)
		"movimiento":
			c.turno.dar_extras(1)
			c.aviso.emit("DADO: +1 MOVIMIENTO", bando)
		"movimientos":
			c.turno.dar_extras(2)
			c.aviso.emit("DADO: +2 MOVIMIENTOS", bando)
		"turno":
			c.acabar_turno_tras_carta = true
			c.aviso.emit("DADO: PIERDES EL TURNO", bando)


static func _pocion(c: Combate, casilla: Vector2i, p: Pieza) -> void:
	var opciones: Array[String] = ["hielo", "reina", "muerte"]
	if Reyes.EVOLUCIONES.has(p.tipo):
		opciones.append("evoluciona")
	match opciones[c.azar.randi_range(0, opciones.size() - 1)]:
		"hielo":
			p.congelada = maxi(p.congelada, POCION_HIELO)
			c.estado_cambiado.emit()
			c.aviso.emit("POCIÓN: SE CONGELA", p.bando)
		"reina":
			_cambiar(c, casilla, "reina")
			c.aviso.emit("POCIÓN: ¡SE VUELVE REINA!", p.bando)
		"muerte":
			c.tablero.capturar(casilla)
			c.aviso.emit("POCIÓN: NO LO HA SUPERADO", p.bando)
		"evoluciona":
			evolucionar(c, casilla)
			c.aviso.emit("POCIÓN: EVOLUCIONA", p.bando)


static func _cambiar(c: Combate, casilla: Vector2i, tipo: String) -> void:
	var p: Pieza = c.tablero.pieza_en(casilla)
	p.tipo = tipo
	p.capturas = 0
	c.cambiada.emit(casilla, p)


# Evoluciona la pieza de esa casilla (tabla Reyes.EVOLUCIONES).
static func evolucionar(c: Combate, casilla: Vector2i) -> void:
	var p: Pieza = c.tablero.pieza_en(casilla)
	var destino = Reyes.EVOLUCIONES.get(p.tipo, "")
	if destino is Array:
		destino = (destino as Array)[c.azar.randi_range(0, (destino as Array).size() - 1)]
	if String(destino) != "":
		_cambiar(c, casilla, String(destino))


static func _evolucionables(t: TableroEstado, bando: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for casilla: Vector2i in t.casillas_de(bando):
		if Reyes.EVOLUCIONES.has(t.pieza_en(casilla).tipo):
			out.append(casilla)
	out.sort()
	return out


static func _contar(t: TableroEstado, bando: String, filtro: Callable) -> int:
	var n: int = 0
	for casilla: Vector2i in t.casillas_de(bando):
		if bool(filtro.call(t.pieza_en(casilla).tipo)):
			n += 1
	return n


static func _no_reyes(t: TableroEstado, bando: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for casilla: Vector2i in t.casillas_de(bando):
		if not t.pieza_en(casilla).es_rey():
			out.append(casilla)
	out.sort()
	return out


# Una pieza de tienda al azar de esas rarezas, con los pesos de la tienda
# de esta ronda.
static func _al_azar(c: Combate, rarezas: Array) -> String:
	var pesos: Dictionary = c.tienda.pesos(c.turno.numero)
	var total: float = 0.0
	for r: String in rarezas:
		if not Tienda.ofertables(r).is_empty():
			total += float(pesos[r])
	var tiro: float = c.azar.randf() * total
	for r: String in rarezas:
		var lista: Array[String] = Tienda.ofertables(r)
		if lista.is_empty():
			continue
		tiro -= float(pesos[r])
		if tiro <= 0.0:
			return lista[c.azar.randi_range(0, lista.size() - 1)]
	var ultimas: Array[String] = Tienda.ofertables(rarezas.back())
	return ultimas[c.azar.randi_range(0, ultimas.size() - 1)] if not ultimas.is_empty() else "peon"


# Pone esas piezas junto al rey (las que quepan). Devuelve cuantas.
static func _aparecer(c: Combate, bando: String, tipos: Array) -> int:
	var t: TableroEstado = c.tablero
	var n: int = 0
	for tipo: String in tipos:
		var sitios: Array[Vector2i] = Economia.casillas_despliegue(t, bando, tipo)
		if sitios.is_empty():
			continue
		sitios.sort()
		var p: Pieza = t.colocar(sitios[c.azar.randi_range(0, sitios.size() - 1)], tipo, bando)
		p.recien_desplegada = true
		n += 1
	if n > 0:
		c.aviso.emit(Reyes.tr_fmt("APARECEN %d PIEZAS", n) if n > 1 else "APARECE UNA PIEZA", bando)
	return n


# Tres casillas seguidas libres en tu fila de salida (la segunda empezando
# por tu lado), lo mas cerca posible de tu rey. Vacio si no hay.
static func _fila_para_peones(t: TableroEstado, bando: String) -> Array[Vector2i]:
	var fila: int = t.alto - 2 if bando == Bando.BLANCAS else 1
	var rey: Vector2i = t.rey_de(bando)
	var mejor: Array[Vector2i] = []
	var mejor_d: int = 1 << 30
	for x: int in range(0, t.ancho - 2):
		var tres: Array[Vector2i] = [Vector2i(x, fila), Vector2i(x + 1, fila), Vector2i(x + 2, fila)]
		var libre: bool = true
		for casilla: Vector2i in tres:
			if not t.transitable(casilla) or t.hay_pieza(casilla):
				libre = false
		var d: int = absi(x + 1 - rey.x) if rey.x >= 0 else 0
		if libre and d < mejor_d:
			mejor = tres
			mejor_d = d
	return mejor


# Peones de ese bando, de delante a atras (asi, al avanzar todos, el de
# delante deja sitio al de detras).
static func _peones(t: TableroEstado, bando: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var f: Vector2i = Bando.adelante(bando)
	for casilla: Vector2i in t.casillas_de(bando):
		if t.pieza_en(casilla).tipo == "peon":
			out.append(casilla)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y * f.y > b.y * f.y or (a.y == b.y and a.x < b.x))
	return out


# Los que tienen ya la casilla de delante libre.
static func _peones_que_avanzan(t: TableroEstado, bando: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for casilla: Vector2i in _peones(t, bando):
		var d: Vector2i = casilla + Bando.adelante(bando)
		if t.transitable(d) and not t.hay_pieza(d):
			out.append(casilla)
	return out
