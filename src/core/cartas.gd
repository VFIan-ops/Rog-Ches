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
#  SINERGIAS: cada rey mejora unas cuantas (ReyDef.sinergia_cartas, con el
#  texto de la mejora). Lo pregunta Combate.mejorada(); lo que dura cada
#  carta, con y sin mejora, esta en TURNOS.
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
	# --- Tanda 2
	# tienda y oro
	"buen_regateador", "gran_regateador", "regateador_magistral",
	"broche_del_constructor", "tributo_forzoso", "mercader_de_sombras",
	"pieza_clave", "herencia_maldita", "carronero", "cazarrecompensas",
	# movimientos que duran
	"peon_rapido", "infiltracion_del_alfil", "regla_flexible",
	"asalto_coordinado", "campo_encantado", "lobo_alfa",
	"mejora_de_torre_bastion", "dominio_imperial",
	# proteccion y curas
	"torre_inamovible", "tregua", "cura_mas", "cura_mas_mas",
	"silencio_de_guerra",
	# vuelven y aparecen
	"lazaro", "la_marcha_de_los_caidos", "reservas_infinitas", "pacto_oscuro",
	# suerte y hielo
	"fallo_critico", "ventisca",
	# --- Tanda 3
	# dos objetivos
	"duelo", "intercambio_forzado", "sacrificio_estrategico",
	"redireccion_rapida", "ojo_del_vidente",
	# objetos y marcas
	"totem_protector", "fuente_sagrada", "bomba_de_relojeria", "mal_de_ojo",
	# reglas que duran
	"ascenso_en_campana", "fortificacion_real", "impulso_tactico",
	"pocion_de_velocidad", "prioridad_alterada", "rebote", "rosas_con_espinas",
	"ultima_defensa", "ultimo_aliento", "nigromancia", "mercenarios",
	"mejora_de_pegaso", "sentido_aracnido",
	# caos
	"ruleta_del_destino",
]

# Las que la IA no juega: son de la tienda del jugador o se la juegan a
# ella misma (perder el turno, perder todo el oro...).
const IA_EVITA: Array[String] = [
	"buen_regateador", "gran_regateador", "regateador_magistral",
	"broche_del_constructor", "mercader_de_sombras", "tributo_forzoso",
	"herencia_maldita", "fallo_critico", "pacto_oscuro", "retirada",
	"pocion_extrana", "dados_del_caos", "cara_o_cruz", "fortuna",
	"inversion_dudosa", "ruleta_del_destino", "redireccion_rapida",
	"ojo_del_vidente", "bomba_de_relojeria",
]

# Que pieza pide cada carta: "propia" o "rival". Las demas, ninguna.
const OBJETIVO := {
	"cura": "propia", "sangria": "propia", "retirada": "propia",
	"caballo_guerrero": "propia", "caballo_arquero": "propia",
	"caballo_torre": "propia", "caballo_alfil": "propia",
	"hilos_tensos": "propia",
	"pocion_extrana": "propia", "tiron_de_cadena": "propia",
	"casilla_trampa": "rival", "congelacion_absoluta": "rival",
	"pieza_clave": "propia", "torre_inamovible": "propia", "cura_mas": "propia",
	"lobo_alfa": "propia", "ventisca": "rival",
	# tanda 3. "vacia": una casilla libre junto a tu rey (como desplegar)
	"bomba_de_relojeria": "propia", "duelo": "propia",
	"intercambio_forzado": "rival", "mal_de_ojo": "rival",
	"ojo_del_vidente": "rival", "redireccion_rapida": "propia",
	"sacrificio_estrategico": "propia",
	"fuente_sagrada": "vacia", "totem_protector": "vacia",
}

# Al azar, salvo que tu rey las mejore: entonces eliges tu la pieza.
const ELIGE_MEJORADA: Array[String] = ["evolucion", "mejora_aleatoria", "mejora_de_caballo"]
const DESCUENTOS := {"regateador_magistral": 0.5, "gran_regateador": 0.4, "buen_regateador": 0.25}

# Los turnos que dura cada carta: [normal, con la mejora de tu rey]. 0 =
# este turno; -1 = siempre. Cuentan al empezar los turnos de su bando.
const TURNOS := {
	"buen_regateador": [1, 2], "gran_regateador": [1, 2], "regateador_magistral": [3, 4],
	"peon_rapido": [3, 5], "campo_encantado": [3, 5], "regla_flexible": [0, 2],
	"dominio_imperial": [4, -1], "cura_mas_mas": [2, 3], "silencio_de_guerra": [2, 3],
	"fortificacion_real": [1, 2], "prioridad_alterada": [1, 2], "ultima_defensa": [1, 2],
	"pocion_de_velocidad": [2, 3], "ultimo_aliento": [3, 5], "nigromancia": [3, 5],
	"congelacion_absoluta": [1, 3], "mal_de_ojo": [3, 6],
}

# Las que piden una segunda casilla despues de la primera (objetivos2).
const SEGUNDO: Array[String] = [
	"duelo", "intercambio_forzado", "sacrificio_estrategico",
	"redireccion_rapida", "ojo_del_vidente",
]
# Para la IA: en estas, la primera pieza (la suya) mejor la que menos vale.
const IA_BARATA: Array[String] = ["duelo", "sacrificio_estrategico"]

const SE_REPITE := "AZAR: SE REPITE LA TIRADA"
const CARA_MOVIMIENTOS := 2
const DADOS_CARAS: Array[String] = ["oro", "sin_oro", "congelar", "movimiento", "movimientos", "turno"]
const DADOS_MALOS: Array[String] = ["sin_oro", "turno"]
const DADOS_ORO := 10
const DADOS_ORO_PERDIDO := 5
const REFUERZOS_MAX := 5
const SUPER_TURNO_EXTRAS := 2          # mueves 3 veces: el normal y 2 mas
const TESORO := 30
const POCION_HIELO := 3
const POCION_TEXTOS := {
	"hielo": "POCIÓN: SE CONGELA", "reina": "POCIÓN: ¡SE VUELVE REINA!",
	"muerte": "POCIÓN: LA PIEZA MUERE", "evoluciona": "POCIÓN: EVOLUCIONA",
}
const TRAMPA_RONDAS := 5
const BROCHE_REBAJA := 3
const BROCHE_MEJORADO := 5
const CARRONERO_ORO := 8
const PIEZA_CLAVE_ORO := 3
const TRIBUTO_PRESTAMO := 25
const TRIBUTO_DEVOLUCION := 30
const CURA_RADIO := 2
const VENTISCA_TURNOS := 2
const BOMBA_TURNOS := 3
const MAL_DE_OJO_FALLA := 3            # 1 de cada 3
const MERCENARIOS := 3
const MERCENARIO_PRECIO := 1
const MERCENARIO_TURNOS := 4
const MERCENARIO_ORO := 5
const REBOTE_EXTRA := 3                # 1 de cada 3, mueves otra vez
const REBOTE_MUERE := 5                # 1 de cada 5, tu pieza cae


# Que hay que elegir al jugarla: "propia", "rival", "vacia" o "" (nada).
static func pide(c: Combate, bando: String, id: String) -> String:
	if id in ELIGE_MEJORADA and c.mejorada(bando, id):
		return "propia"
	return OBJETIVO.get(id, "")


static func turnos(c: Combate, bando: String, id: String) -> int:
	return TURNOS[id][1 if c.mejorada(bando, id) else 0]


# Lo que quita el Broche (acumulado) a cada precio de la tienda.
static func rebaja_broche(c: Combate, bando: String) -> int:
	return (BROCHE_MEJORADO if c.mejorada(bando, "broche_del_constructor") else BROCHE_REBAJA) * c.veces(bando, "broche_del_constructor")


# Las casillas que vale tocar para esa carta (vacio si no pide pieza).
static func objetivos(c: Combate, bando: String, id: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var que: String = pide(c, bando, id)
	if que == "":
		return out
	var t: TableroEstado = c.tablero
	if que == "vacia":
		out = Economia.casillas_despliegue(t, bando, "torre")
		out.sort()
		return out
	var lado: String = bando if que == "propia" else Bando.contrario(bando)
	for casilla: Vector2i in t.casillas_de(lado):
		if _vale(c, bando, id, casilla):
			out.append(casilla)
	out.sort()
	return out


static func _vale(c: Combate, bando: String, id: String, casilla: Vector2i) -> bool:
	var t: TableroEstado = c.tablero
	var p: Pieza = t.pieza_en(casilla)
	if p == null or p.es_rey() or p.es_objeto():
		return false
	match id:
		"bomba_de_relojeria":
			return p.bomba == 0 and _en_zona(t, bando, casilla)
		"mal_de_ojo":
			return p.maldita == 0
		"duelo", "intercambio_forzado", "ojo_del_vidente", "redireccion_rapida", "sacrificio_estrategico":
			return not objetivos2(c, bando, id, casilla).is_empty()
		"cura":
			return herida(t, p)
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
		"evolucion", "mejora_aleatoria":
			return Reyes.EVOLUCIONES.has(p.tipo)
		"hilos_tensos":
			return p.tipo == "marionetista" and p.hilos < Habilidades.HILOS_CARGA
		"pocion_extrana":
			return true
		"tiron_de_cadena":
			var presa: Vector2i = Movimientos.presa_de(t, casilla)
			return p.tipo == "grillete" and presa != Vector2i(-1, -1) and not t.pieza_en(presa).protegida
		"casilla_trampa":
			return p.veneno <= 0 and not p.inmune
		"congelacion_absoluta":
			return p.congelada <= 0 and not p.inmune
		"pieza_clave":
			return not p.de_oro
		"torre_inamovible":
			return p.tipo in Reyes.TORRES and not p.protegida
		"cura_mas":
			for q: Vector2i in _cerca(t, casilla, CURA_RADIO, bando):
				if herida(t, t.pieza_en(q)):
					return true
			return false
		"lobo_alfa":
			return p.tipo == "lobo" and not p.alfa
		"ventisca":
			return true
	return false


# "" si se puede usar ya; si no, el motivo (para el HUD).
static func puede_usar(c: Combate, bando: String, id: String) -> String:
	if not id in IMPLEMENTADAS:
		return "ESTA CARTA AUN NO FUNCIONA"
	var t: TableroEstado = c.tablero
	if pide(c, bando, id) != "":
		return "" if not objetivos(c, bando, id).is_empty() else "NO HAY A QUIEN APLICARLA"
	match id:
		"mejora_de_caballo":
			return "" if not _caballos(t, bando).is_empty() else "NO TIENES CABALLOS"
		"carga_de_caballeria":
			return "" if _contar(t, bando, Turno.es_caballo) > 0 else "NO TIENES CABALLOS"
		"hermandad", "muralla_china", "llamada_de_la_manada", "ejercito_aleatorio", \
				"refuerzos_de_elite", "la_ultima_legion":
			return "" if not Economia.casillas_despliegue(t, bando, "caballo").is_empty() else "NO HAY SITIO JUNTO A TU REY"
		"peloton_peon":
			return "" if not _fila_para_peones(t, bando, _peloton(c, bando)).is_empty() else "NO HAY SITIO PARA EL PELOTÓN"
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
		"mercader_de_sombras":
			return "" if not true in c.tienda_de(bando).gratis else "YA ESTÁ ACTIVA"
		"herencia_maldita", "carronero", "peon_rapido", "campo_encantado", "tregua", \
				"silencio_de_guerra", "reservas_infinitas", "mejora_de_torre_bastion", \
				"dominio_imperial", "infiltracion_del_alfil", "regla_flexible", "broche_del_constructor", \
				"ascenso_en_campana", "fortificacion_real", "pocion_de_velocidad", "rebote", \
				"ultima_defensa", "ultimo_aliento", "mejora_de_pegaso", "sentido_aracnido":
			return "" if not (c.activo(bando, id) and id != "broche_del_constructor") else "YA ESTÁ ACTIVA"
		"cazarrecompensas":
			return "" if not _no_reyes(t, Bando.contrario(bando)).is_empty() else "EL RIVAL NO TIENE PIEZAS"
		"lazaro", "la_marcha_de_los_caidos":
			var roba: bool = id != "lazaro" and c.mejorada(bando, id) and not (c.cementerio[Bando.contrario(bando)] as Array).is_empty()
			if (c.cementerio[bando] as Array).is_empty() and not roba:
				return "NO SE TE HA MUERTO NADIE"
			return "" if not Economia.casillas_despliegue(t, bando, "caballo").is_empty() else "NO HAY SITIO JUNTO A TU REY"
		"pacto_oscuro":
			return "" if not Economia.casillas_despliegue(t, bando, "caballo").is_empty() else "NO HAY SITIO JUNTO A TU REY"
		"rosas_con_espinas":
			if c.activo(bando, id):
				return "YA ESTÁ ACTIVA"
			return "" if _contar(t, bando, func(tipo: String) -> bool: return _pincha(t, bando, tipo)) > 0 else "NO TIENES ROSA DE LOS VIENTOS"
		"nigromancia":
			if c.activo(bando, id):
				return "YA ESTÁ ACTIVA"
			return "" if _contar(t, bando, func(tipo: String) -> bool: return tipo == "bruja") > 0 else "NO TIENES BRUJA"
		"prioridad_alterada":
			if c.activo(bando, id):
				return "YA ESTÁ ACTIVA"
			var u: Pieza = c.ultima_movida.get(Bando.contrario(bando), null)
			return "" if u != null and t.casilla_de(u) != Vector2i(-1, -1) else "EL RIVAL AÚN NO HA MOVIDO"
		"mercenarios":
			if int(c.economia.oro[bando]) < MERCENARIO_PRECIO:
				return "NO TIENES ORO SUFICIENTE"
			return "" if not Economia.casillas_despliegue(t, bando, "asesino").is_empty() else "NO HAY SITIO JUNTO A TU REY"
		"ruleta_del_destino":
			return "" if not (_no_reyes(t, bando).is_empty() and _no_reyes(t, Bando.contrario(bando)).is_empty()) else "NO HAY PIEZAS"
	return ""


# Por que esa casilla no vale como primera para la carta, cuando la regla no
# se ve en el tablero ("" si no hay nada que explicar).
static func por_que_no_vale(c: Combate, bando: String, id: String, casilla: Vector2i) -> String:
	var p: Pieza = c.tablero.pieza_en(casilla)
	if p == null or p.es_rey() or p.es_objeto() or p.bando != (bando if pide(c, bando, id) == "propia" else Bando.contrario(bando)):
		return ""
	match id:
		"intercambio_forzado":
			for q: Vector2i in _no_reyes(c.tablero, bando):
				if _rareza(c.tablero.pieza_en(q)) + _margen(c, bando, id) >= _rareza(p):
					return "ESE CAMBIO TE DEJARÍA EN JAQUE"
			return "PARA CAMBIAR ESA NECESITAS UNA PIEZA TUYA DE SU RAREZA O MEJOR"
		"sacrificio_estrategico":
			return "NO HAY PIEZA RIVAL DE ESA RAREZA O MENOS"
	return ""


# Segunda casilla de las cartas de SEGUNDO, ya elegida la primera.
static func objetivos2(c: Combate, bando: String, id: String, primero: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var t: TableroEstado = c.tablero
	var p: Pieza = t.pieza_en(primero)
	if p == null:
		return out
	var rival: String = Bando.contrario(bando)
	match id:
		"duelo":
			for d: Vector2i in Movimientos.OCHO:
				var v: Pieza = t.pieza_en(primero + d)
				if v != null and v.bando == rival and not v.es_rey() and not v.es_objeto() \
						and not Movimientos.intocable(t, primero + d):
					out.append(primero + d)
		"intercambio_forzado", "redireccion_rapida":
			# rival por una tuya de igual o mas rareza; o dos tuyas
			for q: Vector2i in _no_reyes(t, bando):
				if q == primero:
					continue
				if id == "intercambio_forzado" and _rareza(t.pieza_en(q)) + _margen(c, bando, id) < _rareza(p):
					continue
				var sim: TableroEstado = t.copiar()
				_cambiar_sitio(sim, primero, q)
				if not Movimientos.en_jaque(sim, bando):
					out.append(q)
		"sacrificio_estrategico":
			for q: Vector2i in _no_reyes(t, rival):
				if _rareza(t.pieza_en(q)) > _rareza(p) + _margen(c, bando, id) or Movimientos.intocable(t, q):
					continue
				var sim2: TableroEstado = t.copiar()
				sim2.quitar(primero)
				sim2.quitar(q)
				if not Movimientos.en_jaque(sim2, bando):
					out.append(q)
		"ojo_del_vidente":
			# a cualquier casilla libre, sin dejarte en jaque
			for y: int in t.alto:
				for x: int in t.ancho:
					var m := Vector2i(x, y)
					if not t.transitable(m) or t.hay_pieza(m):
						continue
					var sim3: TableroEstado = t.copiar()
					sim3.poner(m, sim3.quitar(primero))
					if not Movimientos.en_jaque(sim3, bando):
						out.append(m)
	out.sort()
	return out


# Hace el efecto. Devuelve si se ha usado (si no, la carta se queda).
static func usar(c: Combate, bando: String, id: String, objetivo: Vector2i = Vector2i(-1, -1),
		objetivo2: Vector2i = Vector2i(-1, -1)) -> bool:
	if puede_usar(c, bando, id) != "":
		return false
	if pide(c, bando, id) != "" and not objetivo in objetivos(c, bando, id):
		return false
	if id in SEGUNDO and not objetivo2 in objetivos2(c, bando, id, objetivo):
		return false
	var t: TableroEstado = c.tablero
	var rival: String = Bando.contrario(bando)
	var eco: Economia = c.economia
	var p: Pieza = t.pieza_en(objetivo) if t.dentro(objetivo) else null
	var mejor: bool = c.mejorada(bando, id)
	match id:
		# ---- oro y suerte
		"moneda_antigua":
			var n: int = c.azar.randi_range(7, 14) * (2 if mejor else 1)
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
				var pierde: int = 0 if mejor else mini(c.azar.randi_range(1, 5), int(eco.oro[bando]))
				eco.pagar(bando, pierde)
				c.aviso.emit(Reyes.tr_fmt("SAQUEO FALLIDO: PIERDES %d DE ORO", pierde), bando)
		"cara_o_cruz":
			var cara: bool = _moneda(c, bando, id, mejor)
			if cara:
				c.turno.dar_extras(CARA_MOVIMIENTOS)
			else:
				c.acabar_turno_tras_carta = true
			c.carta_sorteada.emit(bando, id, 0 if cara else 1,
				"CARA: MUEVES 2 VECES MÁS" if cara else "CRUZ: SE ACABA TU TURNO", Reyes.SIN_CASILLA)
		"dados_del_caos":
			_dado(c, bando, mejor)
		"golpe_fortuito":
			var lado: String = rival if c.azar.randi_range(1, 3) <= 2 or (mejor and c.azar.randi_range(1, 3) <= 2) else bando
			var victimas: Array[Vector2i] = _no_reyes(t, lado)
			if victimas.is_empty():
				lado = Bando.contrario(lado)
				victimas = _no_reyes(t, lado)
			t.explotar(victimas[c.azar.randi_range(0, victimas.size() - 1)])
			c.aviso.emit("¡BOOM! EXPLOTA UNA PIEZA RIVAL" if lado == rival else "¡BOOM! EXPLOTA UNA PIEZA TUYA", bando)
		"fortuna":
			var sobre: String = c.tienda_de(bando).sobre_al_azar(c.turno.numero)
			var cartas: Array[String] = c.tienda_de(bando).abrir_sobre_gratis(eco, bando, sobre)
			c.sobre_abierto.emit(bando, sobre, cartas)
		# ---- movimientos
		"super_turno":
			c.turno.dar_extras(SUPER_TURNO_EXTRAS)
			c.aviso.emit("SUPER TURNO: MUEVES 3 VECES", bando)
		"carga_de_caballeria":
			var k: int = _contar(t, bando, Turno.es_caballo) + int(mejor)
			c.turno.extras_caballo += k
			c.aviso.emit(Reyes.tr_fmt("CARGA: +%d MOVIMIENTOS DE CABALLO", k), bando)
		"toque_de_corneta":
			c.turno.dar_infanteria()
			c.turno.corneta = true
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
			_aparecer(c, bando, _repetida("asesino", 3 if mejor else 2))
		"muralla_china":
			_aparecer(c, bando, _repetida("peon_chino", 3 if mejor else 2))
		"llamada_de_la_manada":
			_aparecer(c, bando, _repetida("lobo", 4))
		"peloton_peon":
			for casilla: Vector2i in _fila_para_peones(t, bando, _peloton(c, bando)):
				t.colocar(casilla, "peon", bando).recien_desplegada = true
		"refuerzos_inesperados":
			var tipos: Array[String] = []
			for i: int in c.azar.randi_range(1 if mejor else 0, REFUERZOS_MAX):
				tipos.append(_al_azar(c, [Rareza.COMUN]))
			var llegan: int = _aparecer(c, bando, tipos, false)
			var texto: String = "NO LLEGA NADIE..."
			if llegan == 0 and not tipos.is_empty():
				texto = "NO HAY ESPACIO PARA LOS REFUERZOS"
			elif llegan > 0:
				texto = Reyes.tr_fmt("APARECEN %d PIEZAS", llegan) if llegan > 1 else "APARECE UNA PIEZA"
			c.carta_sorteada.emit(bando, id, llegan, texto, Reyes.SIN_CASILLA)
		"ejercito_aleatorio":
			var de: Array = _sin_comunes() if mejor else Rareza.ORDEN
			_aparecer(c, bando, [_al_azar(c, de), _al_azar(c, de)])
		"refuerzos_de_elite":
			_aparecer(c, bando, [_al_azar(c, _sin_comunes()), _al_azar(c, _sin_comunes())])
		"la_ultima_legion":
			var legion: Array[String] = []
			for i: int in 4:
				legion.append(_al_azar(c, _sin_comunes()))
			_aparecer(c, bando, legion)
		"inversion_dudosa":
			var tipo: String = _al_azar(c, _sin_comunes() if mejor else Rareza.ORDEN)
			eco.guardar(bando, tipo)
			c.aviso.emit(TranslationServer.translate("INVERSIÓN: ") + TranslationServer.translate(Catalogo.pieza(tipo).nombre).to_upper(), bando)
		# ---- mejoras
		"evolucion":
			if mejor:
				evolucionar(c, objetivo)
			else:
				Reyes.evolucionar_menor(c, bando)
		"mejora_aleatoria":
			var cands: Array[Vector2i] = _evolucionables(t, bando)
			evolucionar(c, objetivo if mejor else cands[c.azar.randi_range(0, cands.size() - 1)])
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
			if mejor:
				t.corona_antes.append(bando)
			c.aviso.emit("TUS PEONES CORONARÁN EN ARCONTE", bando)
		"caballo_guerrero", "caballo_arquero", "caballo_torre", "caballo_alfil":
			_cambiar(c, objetivo, id)
		"mejora_de_caballo":
			var caballos: Array[Vector2i] = _caballos(t, bando)
			_cambiar(c, objetivo if mejor else caballos[c.azar.randi_range(0, caballos.size() - 1)], Reyes.CABALLOS_EVOLUCIONADOS[c.azar.randi_range(0, 3)])
		"hilos_tensos":
			p.hilos = Habilidades.HILOS_CARGA
			c.estado_cambiado.emit()
			c.aviso.emit("MARIONETISTA: HILOS LISTOS", bando)
		"pocion_extrana":
			_pocion(c, objetivo, p, mejor)
		# ---- estados
		"cura":
			curar(t, p)
			c.estado_cambiado.emit()
			c.aviso.emit("¡CURADA!", bando)
		"casilla_trampa":
			Habilidades.envenenar(p, TRAMPA_RONDAS)
			if mejor:
				for q: Vector2i in _cerca(t, objetivo, 1, rival):
					if not t.pieza_en(q).es_rey():
						Habilidades.envenenar(t.pieza_en(q), TRAMPA_RONDAS)
			c.estado_cambiado.emit()
			c.aviso.emit("¡ENVENENADA!", bando)
		"congelacion_absoluta":
			p.congelada = maxi(p.congelada, turnos(c, bando, id))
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
			Habilidades.empujar_alrededor(c, t.rey_de(rival), bando, TRAMPA_RONDAS if mejor else 0)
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
			return _usar_tanda_2(c, bando, id, objetivo, p, objetivo2)
	return true


# ------------------------------------------------------------ tanda 2

static func _usar_tanda_2(c: Combate, bando: String, id: String, objetivo: Vector2i, p: Pieza,
		objetivo2: Vector2i) -> bool:
	var t: TableroEstado = c.tablero
	var rival: String = Bando.contrario(bando)
	var eco: Economia = c.economia
	var mejor: bool = c.mejorada(bando, id)
	match id:
		"buen_regateador", "gran_regateador":
			c.poner_efecto(bando, id, turnos(c, bando, id), 1)      # tu proximo turno
			c.aviso.emit("TU PRÓXIMO TURNO, LA TIENDA MÁS BARATA", bando)
		"regateador_magistral":
			c.poner_efecto(bando, id, turnos(c, bando, id))
			c.aviso.emit("LA TIENDA A MITAD DE PRECIO", bando)
		"broche_del_constructor":
			c.poner_efecto(bando, id, -1)
			c.aviso.emit(Reyes.tr_fmt("LA TIENDA CUESTA %d MENOS", rebaja_broche(c, bando)), bando)
		"tributo_forzoso":
			eco.ganar(bando, TRIBUTO_PRESTAMO)
			c.poner_efecto(bando, id, 2)
			c.aviso.emit(Reyes.tr_fmt("PRÉSTAMO: +%d DE ORO", TRIBUTO_PRESTAMO), bando)
		"mercader_de_sombras":
			var td: Tienda = c.tienda_de(bando)
			var legendarias: Array[String] = Tienda.ofertables(Rareza.LEGENDARIA)
			td.huecos[0] = legendarias[c.azar.randi_range(0, legendarias.size() - 1)]
			td.gratis[0] = true
			td.escaparate_cambiado.emit()
			c.aviso.emit("UNA LEGENDARIA GRATIS EN LA TIENDA", bando)
		"pieza_clave":
			p.de_oro = true
			c.estado_cambiado.emit()
			c.aviso.emit("PIEZA DE ORO", bando)
		"herencia_maldita":
			var n: int = c.azar.randi_range(40, 80)
			eco.ganar(bando, n)
			c.poner_efecto(bando, id, -1)
			c.aviso.emit(Reyes.tr_fmt("HERENCIA: +%d DE ORO", n), bando)
		"carronero":
			c.poner_efecto(bando, id, 3)
			c.aviso.emit("CARROÑERO", bando)
		"cazarrecompensas":
			var vs: Array[Vector2i] = _no_reyes(t, rival)
			t.pieza_en(vs[c.azar.randi_range(0, vs.size() - 1)]).recompensa = true
			c.poner_efecto(bando, id, 3)
			c.aviso.emit("SE BUSCA: CAPTÚRALA Y COBRA", bando)
		"peon_rapido", "campo_encantado":
			c.poner_efecto(bando, id, turnos(c, bando, id))
			c.aviso.emit("PEÓN RÁPIDO" if id == "peon_rapido" else "CAMPO ENCANTADO", bando)
		"infiltracion_del_alfil", "regla_flexible":
			c.poner_efecto(bando, id, turnos(c, bando, id) if TURNOS.has(id) else 0)
			c.aviso.emit("TUS ALFILES ATRAVIESAN PIEZAS" if id == "infiltracion_del_alfil" else "REGLA FLEXIBLE", bando)
		"asalto_coordinado":
			c.turno.dar_extras(1)
			c.poner_efecto(bando, id, 0)
			c.aviso.emit("ASALTO: MUEVE OTRA PIEZA", bando)
		"lobo_alfa":
			p.alfa = true
			c.estado_cambiado.emit()
			c.aviso.emit("LOBO ALFA", bando)
		"mejora_de_torre_bastion":
			c.poner_efecto(bando, id, -1)
			c.aviso.emit("TORRE BASTIÓN MEJORADA", bando)
		"dominio_imperial":
			c.poner_efecto(bando, id, turnos(c, bando, id))
			c.aviso.emit("DOMINIO IMPERIAL", bando)
		"torre_inamovible":
			p.protegida = true
			p.guardia = int(mejor)
			c.estado_cambiado.emit()
			c.aviso.emit("TORRE INAMOVIBLE", bando)
		"tregua":
			c.poner_efecto(bando, id, 1)
			c.aviso.emit("TREGUA: NADIE CAPTURA", bando)
		"cura_mas":
			for q: Vector2i in _cerca(t, objetivo, CURA_RADIO, bando):
				curar(t, t.pieza_en(q))
			c.estado_cambiado.emit()
			c.aviso.emit("¡CURADAS!", bando)
		"cura_mas_mas":
			for q: Vector2i in t.casillas_de(bando):
				var cp: Pieza = t.pieza_en(q)
				curar(t, cp)
				cp.inmune = not cp.es_rey()
			c.poner_efecto(bando, id, turnos(c, bando, id))
			c.estado_cambiado.emit()
			c.aviso.emit("CURADAS E INMUNES", bando)
		"silencio_de_guerra":
			c.poner_efecto(bando, id, turnos(c, bando, id))
			c.aviso.emit("SILENCIO DE GUERRA", bando)
		"lazaro":
			_revivir(c, bando, 2 if mejor else 1)
		"la_marcha_de_los_caidos":
			var caidos: Array = c.cementerio[bando]
			var huecos: int = Economia.casillas_despliegue(t, bando, "caballo").size()
			var vuelven: Array = caidos.slice(maxi(0, caidos.size() - huecos))
			caidos.resize(caidos.size() - vuelven.size())
			if mejor and vuelven.size() < huecos and not (c.cementerio[rival] as Array).is_empty():
				vuelven.append((c.cementerio[rival] as Array).pop_back())
			_aparecer(c, bando, vuelven)
		"reservas_infinitas":
			c.poner_efecto(bando, id, -1)
			c.aviso.emit("RESERVAS INFINITAS", bando)
		"pacto_oscuro":
			_aparecer(c, bando, [_al_azar(c, [Rareza.LEGENDARIA])])
			if mejor:
				_revivir(c, bando, 1)
			c.turnos_perdidos[bando] = int(c.turnos_perdidos[bando]) + 1
			c.aviso.emit("PACTO OSCURO: PIERDES TU PRÓXIMO TURNO", bando)
		"fallo_critico":
			# la moneda antes que la explosion, que espera a que caiga
			if _moneda(c, bando, id, mejor):
				c.carta_sorteada.emit(bando, id, 0, "CARA: EL RIVAL PIERDE SU TURNO", Reyes.SIN_CASILLA)
				c.turnos_perdidos[rival] = int(c.turnos_perdidos[rival]) + 1
			else:
				c.carta_sorteada.emit(bando, id, 1, "CRUZ: EXPLOTA UNA PIEZA TUYA", Reyes.SIN_CASILLA)
				var mias: Array[Vector2i] = _no_reyes(t, bando)
				if not mias.is_empty():
					t.explotar(mias[c.azar.randi_range(0, mias.size() - 1)])
		"ventisca":
			var n2: int = 0
			for q: Vector2i in t.casillas_de(rival):
				var v: Pieza = t.pieza_en(q)
				if q.y == objetivo.y and not v.es_rey() and not v.inmune:
					v.congelada = maxi(v.congelada, VENTISCA_TURNOS)
					n2 += 1
			c.estado_cambiado.emit()
			c.aviso.emit(Reyes.tr_fmt("VENTISCA: %d CONGELADAS", n2), bando)
		_:
			return _usar_tanda_3(c, bando, id, objetivo, p, objetivo2)
	return true


# ------------------------------------------------------------ tanda 3

static func _usar_tanda_3(c: Combate, bando: String, id: String, objetivo: Vector2i, p: Pieza,
		objetivo2: Vector2i) -> bool:
	var t: TableroEstado = c.tablero
	var rival: String = Bando.contrario(bando)
	match id:
		# ---- dos objetivos
		"duelo":
			var cae: Vector2i = objetivo if c.azar.randi_range(0, 1) == 0 else objetivo2
			t.capturar(cae)
			c.aviso.emit("DUELO: ¡GANAS!" if cae == objetivo2 else "DUELO: PIERDES", bando)
		"intercambio_forzado", "redireccion_rapida":
			_cambiar_sitio(t, objetivo, objetivo2)
			c.aviso.emit("CAMBIAN DE SITIO", bando)
		"sacrificio_estrategico":
			t.capturar(objetivo, TableroEstado.CausaBaja.SACRIFICIO)
			t.capturar(objetivo2, TableroEstado.CausaBaja.SACRIFICIO)
			c.aviso.emit("SACRIFICIO", bando)
		"ojo_del_vidente":
			t.mover(objetivo, objetivo2)
			c.aviso.emit("OJO DEL VIDENTE", bando)
		# ---- objetos y marcas
		"totem_protector", "fuente_sagrada":
			t.colocar(objetivo, "totem" if id == "totem_protector" else "fuente", bando)
			c.aviso.emit("TÓTEM: PROTEGE A LAS DE AL LADO" if id == "totem_protector" else "FUENTE SAGRADA", bando)
		"bomba_de_relojeria":
			p.bomba = BOMBA_TURNOS
			c.estado_cambiado.emit()
			c.aviso.emit(Reyes.tr_fmt("BOMBA: EXPLOTA EN %d TURNOS", BOMBA_TURNOS), bando)
		"mal_de_ojo":
			p.maldita = turnos(c, bando, id)
			c.estado_cambiado.emit()
			c.aviso.emit("MAL DE OJO", bando)
		# ---- reglas que duran (cuentan al empezar tu turno)
		"ascenso_en_campana", "mejora_de_pegaso", "sentido_aracnido":
			c.poner_efecto(bando, id, -1)
			c.aviso.emit(TranslationServer.translate(Catalogo.carta(id).nombre).to_upper(), bando)
		"fortificacion_real", "prioridad_alterada", "ultima_defensa":
			c.poner_efecto(bando, id, turnos(c, bando, id))    # sin mejora, hasta que te vuelve el turno
			c.aviso.emit(TranslationServer.translate(Catalogo.carta(id).nombre).to_upper(), bando)
		"impulso_tactico":
			c.turno.dar_extras(1)
			c.poner_efecto(bando, id, 0)
			c.aviso.emit("IMPULSO: MUEVES OTRA VEZ, SIN CAPTURAR", bando)
		"pocion_de_velocidad":
			c.poner_efecto(bando, id, turnos(c, bando, id))
			c.aviso.emit("POCIÓN DE VELOCIDAD", bando)
		"rebote", "ultimo_aliento", "nigromancia":
			c.poner_efecto(bando, id, turnos(c, bando, id) if TURNOS.has(id) else 3)
			c.aviso.emit(TranslationServer.translate(Catalogo.carta(id).nombre).to_upper(), bando)
		"rosas_con_espinas":
			c.poner_efecto(bando, id, 4)
			c.aviso.emit("ROSAS CON ESPINAS", bando)
		"mercenarios":
			var n: int = 0
			var sitios: Array[Vector2i] = Economia.casillas_despliegue(t, bando, "asesino")
			sitios.sort()
			while n < MERCENARIOS + int(c.mejorada(bando, id)) and not sitios.is_empty() and c.economia.pagar(bando, MERCENARIO_PRECIO):
				var m: Vector2i = sitios.pop_at(c.azar.randi_range(0, sitios.size() - 1))
				var a: Pieza = t.colocar(m, "asesino", bando)
				a.recien_desplegada = true
				a.mercenario = MERCENARIO_TURNOS
				n += 1
			c.aviso.emit(Reyes.tr_fmt("LLEGAN %d MERCENARIOS", n), bando)
		# ---- caos
		"ruleta_del_destino":
			var cambiadas: Array[Vector2i] = []
			for b: String in [bando, rival]:
				for q: Vector2i in _no_reyes(t, b):
					if c.azar.randi_range(0, 1) == 0:
						var v: Pieza = t.pieza_en(q)
						v.bando = Bando.contrario(v.bando)
						v.presa = null
						v.recien_desplegada = true
						c.cambiada.emit(q, v)
						if q in cambiadas:
							cambiadas.erase(q)
						else:
							cambiadas.append(q)
			Habilidades.revisar_cadenas(t)
			c.carta_sorteada.emit(bando, id, cambiadas.size(),
				Reyes.tr_fmt("RULETA: %d CAMBIAN DE BANDO", cambiadas.size()), Reyes.SIN_CASILLA)
		_:
			return false
	return true


# Tras una jugada de 'quien' (Combate.jugar). true si ha cortado el turno.
static func tras_jugada(c: Combate, quien: String, hasta: Vector2i, p: Pieza, capturada: Pieza, tipo_antes: String) -> bool:
	var t: TableroEstado = c.tablero
	var sigue: bool = t.pieza_en(hasta) == p
	if capturada != null and not capturada.es_objeto():
		if p.mercenario > 0:
			c.economia.ganar(quien, MERCENARIO_ORO)
			c.aviso.emit(Reyes.tr_fmt("MERCENARIO: +%d DE ORO", MERCENARIO_ORO), quien)
		if sigue and not capturada.es_rey() and Turno.es_comun(tipo_antes) and c.activo(quien, "ascenso_en_campana"):
			p.tipo = capturada.tipo
			(t.efectos[quien] as Dictionary).erase("ascenso_en_campana")
			c.cambiada.emit(hasta, p)
			c.aviso.emit("ASCENSO EN CAMPAÑA", quien)
		if tipo_antes == "bruja" and c.activo(quien, "nigromancia") and not (c.cementerio[quien] as Array).is_empty():
			_aparecer(c, quien, [(c.cementerio[quien] as Array).pop_back()])
		if sigue and _pincha(t, capturada.bando, capturada.tipo) and not p.es_rey() \
				and c.activo(capturada.bando, "rosas_con_espinas"):
			t.capturar(hasta, TableroEstado.CausaBaja.ESPINAS)
			sigue = false
			c.aviso.emit("ROSAS CON ESPINAS: ¡SE PINCHA!", capturada.bando)
		if sigue and not p.es_rey() and c.activo(quien, "rebote"):
			if not c.mejorada(quien, "rebote") and c.azar.randi_range(1, REBOTE_MUERE) == 1:
				t.capturar(hasta, TableroEstado.CausaBaja.INESTABILIDAD)
				sigue = false
				c.aviso.emit("REBOTE: TU PIEZA CAE", quien)
			elif c.azar.randi_range(1, REBOTE_EXTRA) == 1:
				c.turno.dar_extras(1)
				c.aviso.emit("REBOTE: MUEVES OTRA VEZ", quien)
	resolver_pendientes(c)
	# Ultima Defensa: si te dan jaque, esa pieza cae y su turno se acaba
	var defensor: String = Bando.contrario(quien)
	if c.activo(defensor, "ultima_defensa") and Movimientos.en_jaque(t, defensor):
		var rey: Vector2i = t.rey_de(defensor)
		for q: Vector2i in t.casillas_de(quien):
			if not t.pieza_en(q).es_rey() and Movimientos.ataca(t, q, rey):
				t.capturar(q, TableroEstado.CausaBaja.HECHIZO)
		(t.efectos[defensor] as Dictionary).erase("ultima_defensa")
		c.aviso.emit("ÚLTIMA DEFENSA", defensor)
		c.terminar_turno()
		return true
	return false


# Las explosiones de Ultimo Aliento esperan a que la captora aterrice.
static func resolver_pendientes(c: Combate) -> void:
	while not c.explosiones.is_empty():
		_explotar(c, c.explosiones.pop_front())


# Muere la de 'centro' y las de al lado, menos reyes y objetos (Bomba,
# Ultimo Aliento).
static func _explotar(c: Combate, centro: Vector2i) -> void:
	var t: TableroEstado = c.tablero
	for d: Vector2i in [Vector2i.ZERO] + Movimientos.OCHO:
		var v: Pieza = t.pieza_en(centro + d)
		if v != null and not v.es_rey() and not v.es_objeto():
			t.explotar(centro + d)
		elif d == Vector2i.ZERO:
			t.explosion.emit(centro)   # Ultimo Aliento: la que cayo ya no esta
	c.estado_cambiado.emit()


# Prioridad Alterada: ¿esa pieza no puede moverse porque su bando solo
# puede mover la ultima que movio? Si esa ya no puede (o te dan jaque), libre.
static func frenada(c: Combate, p: Pieza) -> bool:
	var t: TableroEstado = c.tablero
	if t.efectos.is_empty() or not c.activo(Bando.contrario(p.bando), "prioridad_alterada"):
		return false
	var u: Pieza = c.ultima_movida.get(p.bando, null)
	if u == null or u == p:
		return false
	var donde: Vector2i = t.casilla_de(u)
	if donde == Vector2i(-1, -1) or u.congelada > 0 or Movimientos.en_jaque(t, p.bando):
		return false
	return not Movimientos.legales(t, donde).is_empty()


# Zona de despliegue: junto a tu rey o a un abanderado tuyo.
static func _en_zona(t: TableroEstado, bando: String, c: Vector2i) -> bool:
	for q: Vector2i in t.casillas_de(bando):
		var p: Pieza = t.pieza_en(q)
		if (p.es_rey() or p.tipo == "abanderado") and q != c and maxi(absi(q.x - c.x), absi(q.y - c.y)) <= 1:
			return true
	return false


static func _rareza(p: Pieza) -> int:
	var d: PiezaDef = Catalogo.pieza(p.tipo)
	return Rareza.indice(d.rareza) if d != null else 0


static func _cambiar_sitio(t: TableroEstado, a: Vector2i, b: Vector2i) -> void:
	var pa: Pieza = t.quitar(a)
	var pb: Pieza = t.quitar(b)
	t.poner(a, pb)
	t.poner(b, pa)


# Al empezar el turno de 'bando' (Combate, despues de contar los efectos).
static func al_empezar_turno(c: Combate, bando: String) -> void:
	var t: TableroEstado = c.tablero
	var eco: Economia = c.economia
	var de_oro: int = 0
	for q: Vector2i in t.casillas_de(bando):
		if t.pieza_en(q).de_oro:
			de_oro += 1
	if de_oro > 0:
		eco.ganar(bando, PIEZA_CLAVE_ORO * de_oro * (2 if c.mejorada(bando, "pieza_clave") else 1))
	if c.activo(bando, "herencia_maldita") and int(c.turnos_propios[bando]) > 1:
		if _moneda(c, bando, "", c.mejorada(bando, "herencia_maldita")):
			eco.ganar(bando, int(eco.oro[bando]))
			c.aviso.emit("HERENCIA: ¡DOBLAS TU ORO!", bando)
		else:
			eco.pagar(bando, int(eco.oro[bando]))
			(t.efectos[bando] as Dictionary).erase("herencia_maldita")
			c.aviso.emit("HERENCIA: LO PIERDES TODO", bando)
	if c.activo(bando, "reservas_infinitas"):
		_aparecer(c, bando, [_al_azar(c, Rareza.ORDEN)])
	# tanda 3: fuentes, bombas, mercenarios y el Mal de Ojo que echaste
	var cambio: bool = false
	for q: Vector2i in t.casillas_de(bando):
		var p: Pieza = t.pieza_en(q)
		if p.tipo == "fuente":
			for d: Vector2i in Movimientos.OCHO:
				var v: Pieza = t.pieza_en(q + d)
				if v != null and v.bando == bando and herida(t, v):
					curar(t, v)
					cambio = true
		if p.mercenario > 0:
			p.mercenario -= 1
			if p.mercenario == 0:
				t.quitar(q)
				c.aviso.emit("LOS MERCENARIOS SE VAN", bando)
	for q: Vector2i in t.casillas_de(Bando.contrario(bando)):
		var v2: Pieza = t.pieza_en(q)
		if v2.maldita > 0:
			v2.maldita -= 1
			cambio = true
	for q: Vector2i in t.casillas_de(bando):
		var b: Pieza = t.pieza_en(q)
		if b != null and b.bomba > 0:
			b.bomba -= 1
			cambio = true
			if b.bomba == 0:
				c.aviso.emit("¡BUM!", bando)
				_explotar(c, q)
	if cambio:
		c.estado_cambiado.emit()


# Cuando se acaba un efecto.
static func al_expirar(c: Combate, bando: String, id: String) -> void:
	var t: TableroEstado = c.tablero
	match id:
		"tributo_forzoso":
			var debe: int = TRIBUTO_PRESTAMO if c.mejorada(bando, id) else TRIBUTO_DEVOLUCION
			var n: int = mini(debe, int(c.economia.oro[bando]))
			c.economia.pagar(bando, n)
			c.aviso.emit(Reyes.tr_fmt("TRIBUTO: DEVUELVES %d DE ORO", n), bando)
		"cazarrecompensas":
			for q: Vector2i in t.casillas_de(Bando.contrario(bando)):
				t.pieza_en(q).recompensa = false
		"cura_mas_mas":
			for q: Vector2i in t.casillas_de(bando):
				t.pieza_en(q).inmune = t.pieza_en(q).es_objeto()
	c.estado_cambiado.emit()


# Cuando muere una pieza (Combate la escucha en el tablero).
static func al_perder(c: Combate, casilla: Vector2i, p: Pieza) -> void:
	var cazador: String = Bando.contrario(p.bando)
	# Ultimo Aliento: la primera que te cae vuelve al inventario o explota
	if not p.es_rey() and not p.es_objeto() and c.activo(p.bando, "ultimo_aliento"):
		(c.tablero.efectos[p.bando] as Dictionary).erase("ultimo_aliento")
		if c.azar.randi_range(0, 1) == 0 and c.economia.guardar(p.bando, p.tipo):
			c.aviso.emit("ÚLTIMO ALIENTO: VUELVE AL INVENTARIO", p.bando)
		else:
			c.explosiones.append(casilla)
			c.aviso.emit("ÚLTIMO ALIENTO: ¡EXPLOTA!", p.bando)
	if p.recompensa and c.activo(cazador, "cazarrecompensas"):
		var def: PiezaDef = Catalogo.pieza(p.tipo)
		var n: int = def.precio if def != null else 0
		c.economia.ganar(cazador, n)
		c.aviso.emit(Reyes.tr_fmt("RECOMPENSA: +%d DE ORO", n), cazador)


static func herida(t: TableroEstado, p: Pieza) -> bool:
	return p != null and (p.veneno > 0 or p.congelada > 0 or Habilidades.encadenada(t, p))


static func curar(t: TableroEstado, p: Pieza) -> void:
	# Vulnus: el sangrado del rival no se cura
	var rival := Bando.contrario(p.bando)
	if p.sangra and t.tiene_gambit(rival, "vulnus"):
		t.sangrado_persistente.emit(t.casilla_de(p), rival)
	else:
		p.veneno = 0
		p.sangra = false
	p.congelada = 0
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for g: Vector2i in t.casillas_de(b):
			if t.pieza_en(g).presa == p:
				t.pieza_en(g).presa = null


# Casillas de piezas de 'bando' a 'radio' o menos de 'centro' (incluida).
static func _cerca(t: TableroEstado, centro: Vector2i, radio: int, bando: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for q: Vector2i in t.casillas_de(bando):
		if maxi(absi(q.x - centro.x), absi(q.y - centro.y)) <= radio:
			out.append(q)
	return out


# ------------------------------------------------------------ ayudas

# Cara o cruz. Con 'repite' (la mejora del rey), la cruz se tira otra vez, y
# se ven las dos tiradas si 'id' es una carta que ensena la moneda.
static func _moneda(c: Combate, bando: String, id: String, repite: bool) -> bool:
	if c.azar.randi_range(0, 1) == 0:
		return true
	if not repite:
		return false
	if id != "":
		c.carta_sorteada.emit(bando, id, 1, SE_REPITE, Reyes.SIN_CASILLA)
	return c.azar.randi_range(0, 1) == 0


static func _sin_comunes() -> Array[String]:
	return [Rareza.RARA, Rareza.EPICA, Rareza.LEGENDARIA]


static func _repetida(tipo: String, n: int) -> Array[String]:
	var out: Array[String] = []
	out.resize(n)
	out.fill(tipo)
	return out


# Cuantos peones pone el peloton.
static func _peloton(c: Combate, bando: String) -> int:
	return 4 if c.mejorada(bando, "peloton_peon") else 3


# Escalones de rareza de mas que se admiten al cambiar o sacrificar.
static func _margen(c: Combate, bando: String, id: String) -> int:
	return int(c.mejorada(bando, id))


# Rosas con Espinas: ¿quien se coma esa pieza se pincha?
static func _pincha(t: TableroEstado, bando: String, tipo: String) -> bool:
	return tipo == "rosa_de_los_vientos" or (tipo == "arana" and t.mejorada(bando, "rosas_con_espinas"))


static func _caballos(t: TableroEstado, bando: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for casilla: Vector2i in t.casillas_de(bando):
		if t.pieza_en(casilla).tipo == "caballo":
			out.append(casilla)
	out.sort()
	return out


# Vuelven las ultimas 'n' del cementerio, si caben.
static func _revivir(c: Combate, bando: String, n: int) -> void:
	var caidos: Array = c.cementerio[bando]
	var vuelven: Array = []
	n = mini(n, Economia.casillas_despliegue(c.tablero, bando, "caballo").size())
	while n > vuelven.size() and not caidos.is_empty():
		vuelven.append(caidos.pop_back())
	if not vuelven.is_empty():
		_aparecer(c, bando, vuelven)


static func _dado(c: Combate, bando: String, repite: bool) -> void:
	var cara: String = DADOS_CARAS[c.azar.randi_range(0, DADOS_CARAS.size() - 1)]
	if repite and cara in DADOS_MALOS:
		c.carta_sorteada.emit(bando, "dados_del_caos", DADOS_CARAS.find(cara), SE_REPITE, Reyes.SIN_CASILLA)
		cara = DADOS_CARAS[c.azar.randi_range(0, DADOS_CARAS.size() - 1)]
	var eco: Economia = c.economia
	var texto: String
	match cara:
		"oro":
			eco.ganar(bando, DADOS_ORO)
			texto = Reyes.tr_fmt("DADO: +%d DE ORO", DADOS_ORO)
		"sin_oro":
			var n: int = mini(DADOS_ORO_PERDIDO, int(eco.oro[bando]))
			eco.pagar(bando, n)
			texto = Reyes.tr_fmt("DADO: PIERDES %d DE ORO", n)
		"congelar":
			var vs: Array[Vector2i] = _no_reyes(c.tablero, Bando.contrario(bando))
			texto = "NO HAY PIEZAS"
			if not vs.is_empty():
				var v: Pieza = c.tablero.pieza_en(vs[c.azar.randi_range(0, vs.size() - 1)])
				var congelada: bool = not v.inmune
				if congelada:
					v.congelada = maxi(v.congelada, 1)
				c.estado_cambiado.emit()
				texto = "DADO: CONGELAS UNA PIEZA RIVAL" if congelada else "ESA PIEZA ES INMUNE"
		"movimiento":
			c.turno.dar_extras(1)
			texto = "DADO: +1 MOVIMIENTO"
		"movimientos":
			c.turno.dar_extras(2)
			texto = "DADO: +2 MOVIMIENTOS"
		"turno":
			c.acabar_turno_tras_carta = true
			texto = "DADO: PIERDES EL TURNO"
	c.carta_sorteada.emit(bando, "dados_del_caos", DADOS_CARAS.find(cara), texto, Reyes.SIN_CASILLA)


static func _pocion(c: Combate, casilla: Vector2i, p: Pieza, repite: bool) -> void:
	var opciones: Array[String] = ["hielo", "reina", "muerte"]
	if Reyes.EVOLUCIONES.has(p.tipo):
		opciones.append("evoluciona")
	var sale: String = opciones[c.azar.randi_range(0, opciones.size() - 1)]
	if repite and sale in ["hielo", "muerte"]:
		c.carta_sorteada.emit(p.bando, "pocion_extrana", opciones.find(sale), SE_REPITE, casilla)
		sale = opciones[c.azar.randi_range(0, opciones.size() - 1)]
	var texto: String = POCION_TEXTOS[sale]
	if sale == "hielo" and p.inmune:
		texto = "ESA PIEZA ES INMUNE"
	# antes que el efecto, que no se ve hasta que el frasco se abre
	c.carta_sorteada.emit(p.bando, "pocion_extrana", opciones.find(sale), texto, casilla)
	match sale:
		"hielo":
			if not p.inmune:
				p.congelada = maxi(p.congelada, POCION_HIELO)
			c.estado_cambiado.emit()
		"reina":
			_cambiar(c, casilla, "reina")
		"muerte":
			c.tablero.capturar(casilla, TableroEstado.CausaBaja.HECHIZO)
		"evoluciona":
			evolucionar(c, casilla)


static func _cambiar(c: Combate, casilla: Vector2i, tipo: String) -> void:
	var p: Pieza = c.tablero.pieza_en(casilla)
	p.tipo = tipo
	p.capturas = 0
	c.cambiada.emit(casilla, p)


# Evoluciona la pieza de esa casilla (tabla Reyes.EVOLUCIONES).
static func evolucionar(c: Combate, casilla: Vector2i) -> void:
	var p: Pieza = c.tablero.pieza_en(casilla)
	var destino: Variant = Reyes.EVOLUCIONES.get(p.tipo, "")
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
		if not t.pieza_en(casilla).es_rey() and not t.pieza_en(casilla).es_objeto():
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
static func _aparecer(c: Combate, bando: String, tipos: Array, avisar: bool = true) -> int:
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
	if n > 0 and avisar:
		c.aviso.emit(Reyes.tr_fmt("APARECEN %d PIEZAS", n) if n > 1 else "APARECE UNA PIEZA", bando)
	return n


# 'largo' casillas seguidas libres en tu fila de salida (la segunda empezando
# por tu lado), lo mas cerca posible de tu rey. Vacio si no hay.
static func _fila_para_peones(t: TableroEstado, bando: String, largo: int) -> Array[Vector2i]:
	var fila: int = t.alto - 2 if bando == Bando.BLANCAS else 1
	var rey: Vector2i = t.rey_de(bando)
	var mejor: Array[Vector2i] = []
	var mejor_d: int = 1 << 30
	for x: int in range(0, t.ancho - largo + 1):
		var seguidas: Array[Vector2i] = []
		for i: int in largo:
			seguidas.append(Vector2i(x + i, fila))
		var libre: bool = true
		for casilla: Vector2i in seguidas:
			if not t.transitable(casilla) or t.hay_pieza(casilla):
				libre = false
		var d: int = absi(x + floori(largo / 2.0) - rey.x) if rey.x >= 0 else 0
		if libre and d < mejor_d:
			mejor = seguidas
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
