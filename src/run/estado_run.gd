class_name EstadoRun
extends RefCounted

# =========================================================
#  LA RUN: el estado de una partida larga, sin nodos.
#
#  Eliges rey y la run te sortea un JEFE. Antes de cada jefe juegas unos
#  combates normales (3 antes del primero, 2 antes de los demas); en cada
#  paso la Encrucijada te ofrece 3 rivales y eliges contra quien. Vencer al
#  jefe desbloquea su rey para futuras runs y te sube de escalon (otro jefe,
#  de un nivel mas). Pierdes un combate y la run se acaba: no hay vidas.
#  Unas tablas no cuentan, pero repetir el combate cuesta medallas (2, y 2
#  mas cada vez); sin pagar, la run se acaba.
#
#  EL EQUIPO: al empezar se sortean las piezas que tu tienda
#  puede ofrecer (EQUIPO_INICIAL) y las cartas que tienes en la run
#  (MAZO_INICIAL). Con ellas se prepara el MAZO de 20 cartas (8 comunes,
#  6 raras, 4 epicas y 2 legendarias), que es lo que puede salir en tus
#  sobres: las cartas que sobran o faltan se cambian en la Coleccion antes
#  de cada combate. Los gambits empiezan vacios. Cada victoria
#  contra un rival normal deja un PREMIO (draft, directo o cofre) que suma
#  piezas, cartas o gambits; hasta cobrarlo no se elige el siguiente rival.
#  Mientras no tengas ningun gambit, el premio es tu primero: 1 de 2 flojos.
#  De los gambits que tienes llevas equipados los de tus huecos (2, 3 con
#  el Soberano). Una de tus piezas de cada rareza puede ser FAVORITA: tu
#  tienda del combate la ofrece mas a menudo. Los gambits y las favoritas se
#  eligen en la Coleccion, antes de cada combate; las cartas del mazo tambien.
#
#  EL CAMPO: cada rival (el jefe tambien) trae su tablero (Forma: lado y
#  forma) y su terreno (Terreno), que se ven en su ficha. Los primeros
#  combates (COMBATES_LLANOS) van en llanura de 8x8.
#
#  Lo que dura entre runs (medallas, reyes desbloqueados, lo comprado) esta
#  en Progreso. Cada premio trae medallas y el jefe, 7.
# =========================================================

const COMBATES_POR_JEFE := 2
const COMBATES_ANTES_PRIMER_JEFE := 3
const NIVEL_MAX := 4
const OPCIONES := 3
const EQUIPO_INICIAL := {Rareza.COMUN: 2, Rareza.RARA: 1, Rareza.EPICA: 1, Rareza.LEGENDARIA: 1}
const MAZO_INICIAL := {"comun": 8, "rara": 6, "epica": 4, "legendaria": 2}
const MAX_FAVORITAS := 4          # una por rareza
const COMBATES_LLANOS := 2
const COSTE_TABLAS := 2
# El premio de quien aun no tiene gambits ("de": de donde salen).
const PRIMER_GAMBIT := {"modo": "draft", "tipo": "gambit", "rareza": "", "elegir": 1, "opciones": 2, "de": Rivales.GAMBITS_FLOJOS}

# Fuerza (1-5) segun la amenaza. Al principio de la run se comprime: los
# primeros combates son mas suaves aunque elijas la amenaza alta (fila =
# victorias de la run). Despues, la normal.
const FUERZA_NORMAL := [1, 3, 5]
const FUERZA_INICIO := [[1, 2, 3], [1, 3, 4], [1, 3, 4]]

static var actual: EstadoRun = null

var activa: bool = true
var ganada: bool = false          # se vencio al ultimo jefe
var rey: String = "estandar"
var jefe: String = ""             # rey del jefe que espera al final del tramo
var nivel_jefe: int = 1
var combates: int = 0             # ganados desde el ultimo jefe
var victorias: int = 0
var jefes_vencidos: Array[String] = []
var ofertas: Array = []           # lo que ofrece la Encrucijada ahora
var rival: Dictionary = {}        # el elegido; {} = aun no se ha elegido
var ultimo: Dictionary = {}       # lo que devolvio el ultimo ganar() (lo ensena la Encrucijada)
var piezas: Array[String] = []    # las que tu tienda puede ofrecer
var cartas: Array[String] = []    # todas las cartas que tienes en la run
var mazo: Array[String] = []      # las 20 del mazo (8/6/4/2): salen en tus sobres
var gambits: Array[String] = []   # los que tienes
var equipados: Array[String] = [] # los que llevas al combate
var favoritas: Array[String] = [] # piezas que tu tienda ofrece mas
# Premio por cobrar: {"modo", "tipo", "items": [{"tipo", "id"}], "elegir"}
var premio: Dictionary = {}
var medallas: int = 0             # las ganadas en esta run
var en_tablas: bool = false       # unas tablas por pagar: o se repite o se acaba
var tablas: int = 0               # las que has pagado
var cuentas: Dictionary = {}      # lo hecho en los combates (CuentasCombate)
var ultimo_rival: String = ""     # el nombre del ultimo elegido
# Como acabo: "victoria", "derrota", "tablas" o "abandono" ("" = sigue).
var final: String = ""
var partida: Dictionary = {}      # el combate a medias (CombateGuardado)
var rng := RandomNumberGenerator.new()


static func nueva(p_rey: String, semilla: int = -1) -> EstadoRun:
	var r := EstadoRun.new()
	if semilla >= 0:
		r.rng.seed = semilla
	else:
		r.rng.randomize()
	r.rey = p_rey
	r.jefe = r.sortear_jefe(1)
	r._sortear_equipo()
	# lo comprado con medallas va siempre en el equipo
	for tipo: String in Progreso.comprados:
		for id: String in Progreso.comprados[tipo]:
			r.anadir(tipo, id)
	return r


func _sortear_equipo() -> void:
	for rareza: String in Rareza.ORDEN:
		piezas.append_array(_al_azar(_libres("pieza", rareza), int(EQUIPO_INICIAL[rareza])))
	var disponibles: Array[String] = piezas.duplicate()
	for id: String in Progreso.comprados["pieza"]:
		disponibles.append(id)
	for rareza: String in Rareza.ORDEN:
		var sorteadas: Array[String] = _al_azar(_libres("carta", rareza, disponibles), int(MAZO_INICIAL[rareza]))
		cartas.append_array(sorteadas)
		mazo.append_array(sorteadas)


# Lo que salio en el sorteo del principio (sin lo comprado con medallas, que
# se suma despues): lo ensena el equipo inicial.
func sorteo_piezas() -> Array[String]:
	return piezas.slice(0, _total(EQUIPO_INICIAL))


func sorteo_mazo() -> Array[String]:
	return cartas.slice(0, total_mazo())


# Lo que puede llevar el mazo: 20 cartas, con sus cupos por rareza.
static func total_mazo() -> int:
	return _total(MAZO_INICIAL)


static func limite_rareza(rareza: String) -> int:
	return int(MAZO_INICIAL.get(rareza, 0))


static func _total(reparto: Dictionary) -> int:
	var n: int = 0
	for k: String in reparto:
		n += int(reparto[k])
	return n


func combates_por_jefe() -> int:
	return COMBATES_ANTES_PRIMER_JEFE if nivel_jefe <= 1 else COMBATES_POR_JEFE


func toca_jefe() -> bool:
	return combates >= combates_por_jefe()


# La amenaza mas baja que puede salir: sube en los dos ultimos combates de
# cada tramo y con cada jefe vencido.
func amenaza_minima() -> int:
	var paso: int = maxi(0, combates - (combates_por_jefe() - COMBATES_POR_JEFE))
	return clampi(1 + paso + (nivel_jefe - 1), 1, 3)


func fuerza(amenaza: int) -> int:
	var am: int = clampi(amenaza, 1, 3)
	if nivel_jefe > 1 or victorias >= FUERZA_INICIO.size():
		return int(FUERZA_NORMAL[am - 1])
	return int((FUERZA_INICIO[victorias] as Array)[am - 1])


# Un rey de ese nivel que no sea el tuyo ni uno ya vencido en esta run.
func sortear_jefe(nivel: int) -> String:
	var candidatos: Array[String] = []
	for id: String in Catalogo.todos("reyes"):
		var def: ReyDef = Catalogo.rey(id)
		if def.nivel == nivel and id != rey and not id in jefes_vencidos:
			candidatos.append(id)
	candidatos.sort()
	if candidatos.is_empty():
		return ""
	return candidatos[rng.randi() % candidatos.size()]


# Lo que ofrece la Encrucijada. Se tira una vez por paso: volver a la
# pantalla no cambia los rivales.
func opciones() -> Array:
	if not ofertas.is_empty():
		return ofertas
	if toca_jefe():
		ofertas = [_con_campo(Rivales.rodar_jefe(jefe, nivel_jefe, rng))]
		return ofertas
	var ids: Array = Rivales.PLANTILLAS.keys()
	ids.sort()
	var minima: int = amenaza_minima()
	for i: int in OPCIONES:
		var id: String = String(ids.pop_at(rng.randi() % ids.size()))
		# el primero siempre a la amenaza minima: siempre hay una salida suave
		var am: int = minima if i == 0 else rng.randi_range(minima, 3)
		var r: Dictionary = Rivales.rodar(id, am, fuerza(am), rng)
		if gambits.is_empty():
			r["recompensa"] = PRIMER_GAMBIT.merged({"medallas": int(r["recompensa"]["medallas"])})
		ofertas.append(_con_campo(r))
	ofertas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["amenaza"]) < int(b["amenaza"]))
	return ofertas


# Le pone al rival su campo: "lado", "forma", "terreno" y "variante".
func _con_campo(r: Dictionary) -> Dictionary:
	if victorias < COMBATES_LLANOS:
		r.merge({"lado": 8, "forma": Forma.CUADRADO, "terreno": Terreno.LLANURA, "variante": 0})
	else:
		r.merge(Forma.sortear(rng))
		r.merge(Terreno.sortear(rng, String(r["forma"]), int(r["lado"])))
	return r


func elegir(i: int) -> bool:
	if not premio.is_empty():
		return false
	var ops: Array = opciones()
	if not activa or i < 0 or i >= ops.size():
		return false
	rival = ops[i]
	ultimo_rival = String(rival["nombre"])
	return true


# Ganaste el combate. Devuelve que ha pasado: {"jefe": id vencido o "",
# "desbloqueado": rey nuevo o "", "ganada": run terminada con victoria}.
func ganar() -> Dictionary:
	var out := {"jefe": "", "desbloqueado": "", "ganada": false, "medallas": 0}
	if not activa or rival.is_empty():
		return out
	victorias += 1
	var med: int = int((rival.get("recompensa", {}) as Dictionary).get("medallas", 0))
	Progreso.ganar_medallas(med)
	medallas += med
	out["medallas"] = med
	if bool(rival.get("es_jefe", false)):
		var vencido: String = String(rival["rey"])
		out["jefe"] = vencido
		jefes_vencidos.append(vencido)
		if Progreso.desbloquear_rey(vencido):
			out["desbloqueado"] = vencido
		combates = 0
		nivel_jefe += 1
		jefe = sortear_jefe(nivel_jefe) if nivel_jefe <= NIVEL_MAX else ""
		if jefe == "":
			activa = false
			ganada = true
			final = "victoria"
			out["ganada"] = true
	else:
		combates += 1
		premio = generar_premio(rival.get("recompensa", {}))
	rival = {}
	ofertas = []
	ultimo = out
	return out


# ------------------------------------------------------------ premios

# Lo concreto que da una receta, sin repetir lo que ya tienes.
func generar_premio(rec: Dictionary) -> Dictionary:
	if not rec.has("modo"):
		return {}
	var modo: String = String(rec["modo"])
	var items: Array = []
	match modo:
		"draft", "directo":
			var tipo: String = _tipo_con_algo(String(rec["tipo"]))
			var n: int = int(rec.get("opciones", rec.get("cuantas", 1)))
			var salen: Array[String] = _candidatos(tipo, String(rec["rareza"]), n, [])
			if rec.has("de"):
				salen = _al_azar(_libres(tipo, "").filter(func(id: String) -> bool: return id in rec["de"]), n)
			for id: String in salen:
				items.append({"tipo": tipo, "id": id})
		"cofre":
			var ya: Array[String] = []
			for h: Dictionary in rec["huecos"]:
				var tipo: String = _tipo_con_algo(String(h["tipo"]))
				var uno: Array[String] = _candidatos(tipo, String(h["rareza"]), 1, ya)
				if not uno.is_empty():
					ya.append(uno[0])
					items.append({"tipo": tipo, "id": uno[0]})
	if items.is_empty():
		return {}
	var elegir_n: int = mini(int(rec.get("elegir", items.size())), items.size()) if modo == "draft" else items.size()
	return {"modo": modo, "tipo": String(rec.get("tipo", "")), "rareza": String(rec["rareza"]), "items": items, "elegir": elegir_n}


# Cobra el premio. En un draft, 'indices' son los elegidos (tantos como
# premio.elegir); lo demas se lleva entero.
func cobrar(indices: Array = []) -> bool:
	if premio.is_empty():
		return false
	var items: Array = premio["items"]
	var coger: Array = []
	if String(premio["modo"]) == "draft":
		if indices.size() != int(premio["elegir"]):
			return false
		for i: int in indices:
			if i < 0 or i >= items.size() or items[i] in coger:
				return false
			coger.append(items[i])
	else:
		coger = items
	for it: Dictionary in coger:
		var tipo: String = String(it["tipo"])
		var id: String = String(it["id"])
		anadir(tipo, id)
		if tipo == "carta":
			Progreso.descubrir_carta(id)
	premio = {}
	return true


func anadir(tipo: String, id: String) -> void:
	match tipo:
		"pieza":
			if not id in piezas:
				piezas.append(id)
		"carta":
			if not id in cartas:
				cartas.append(id)
			# Si el mazo tiene hueco en su rareza, la nueva entra sola.
			if not id in mazo and cupo_mazo(Catalogo.carta(id).rareza) > 0:
				mazo.append(id)
		"gambit":
			if not id in gambits:
				gambits.append(id)
				if equipados.size() < huecos_gambit():
					equipados.append(id)


# Cuantas cartas de una rareza lleva el mazo ("" = todas).
func cartas_en_mazo(rareza: String = "") -> int:
	var n: int = 0
	for id: String in mazo:
		if rareza == "" or Catalogo.carta(id).rareza == rareza:
			n += 1
	return n


# Huecos libres del mazo en esa rareza.
func cupo_mazo(rareza: String) -> int:
	return maxi(0, limite_rareza(rareza) - cartas_en_mazo(rareza))


func mazo_completo() -> bool:
	for rareza: String in Rareza.ORDEN:
		if cartas_en_mazo(rareza) != limite_rareza(rareza):
			return false
	return true


# Mete o saca una carta de tu mazo. false si no es tuya o si la rareza ya
# tiene su cupo (8/6/4/2): el mazo nunca pasa de 20 cartas.
func marcar_carta(id: String) -> bool:
	if not id in cartas:
		return false
	if id in mazo:
		mazo.erase(id)
		return true
	if cupo_mazo(Catalogo.carta(id).rareza) <= 0:
		return false
	mazo.append(id)
	return true


# Se aplica al proximo combate. Si baja el cupo, los primeros gambits se
# quedan equipados y el resto sigue disponible en la coleccion.
func cambiar_rey(id: String) -> bool:
	if not activa or not partida.is_empty() or id == rey or not Progreso.tiene("rey", id):
		return false
	rey = id
	equipados.resize(mini(equipados.size(), huecos_gambit()))
	return true


func huecos_gambit() -> int:
	var def: ReyDef = Catalogo.rey(rey)
	return Gambits.HUECOS_SOBERANO if def != null and def.pasiva == "tres_gambits" else Gambits.HUECOS


# Pone o quita un gambit de los que llevas.
func equipar(id: String) -> bool:
	if id in equipados:
		equipados.erase(id)
		return true
	if not id in gambits or equipados.size() >= huecos_gambit():
		return false
	equipados.append(id)
	return true


# Marca o desmarca una pieza de tu equipo como favorita: tu tienda del
# combate la ofrece mas a menudo (como a los rivales, Tienda.favoritas). Hay
# una por rareza: la nueva le quita el sitio a la que hubiera de la suya.
func marcar_favorita(id: String) -> bool:
	if id in favoritas:
		favoritas.erase(id)
		return true
	if not id in piezas:
		return false
	var rareza: String = Catalogo.pieza(id).rareza
	for otra: String in favoritas.duplicate():
		if Catalogo.pieza(otra).rareza == rareza:
			favoritas.erase(otra)
	favoritas.append(id)
	return true


# Lo que aun no tienes de un tipo y rareza ("" = cualquiera).
func _libres(tipo: String, rareza: String, equipo: Array[String] = []) -> Array[String]:
	var out: Array[String] = []
	match tipo:
		"pieza":
			for r: String in Rareza.ORDEN:
				if rareza == "" or r == rareza:
					for id: String in Tienda.ofertables(r):
						if not id in piezas:
							out.append(id)
		"carta":
			var disponibles: Array[String] = piezas if equipo.is_empty() else equipo
			for r: String in Rareza.ORDEN:
				if rareza == "" or r == rareza:
					for cd: CartaDef in Catalogo.de_rareza("cartas", r):
						if cd.id in Cartas.IMPLEMENTADAS and not cd.id in cartas and cd.encaja_en_equipo(disponibles, rey):
							out.append(cd.id)
		"gambit":
			for id: String in Gambits.IMPLEMENTADOS:
				if not id in gambits:
					out.append(id)
	out.sort()
	return out


# n de ese tipo, de su rareza; si no llegan, de las rarezas mas cercanas.
func _candidatos(tipo: String, rareza: String, n: int, excluir: Array[String]) -> Array[String]:
	var orden: Array[String] = [rareza]
	if tipo != "gambit" and rareza != "":
		var i: int = Rareza.indice(rareza)
		for d: int in range(1, 4):
			for j: int in [i - d, i + d]:
				if j >= 0 and j < Rareza.ORDEN.size():
					orden.append(Rareza.ORDEN[j])
	else:
		orden = [""]
	var out: Array[String] = []
	for r: String in orden:
		var libres: Array[String] = []
		for id: String in _libres(tipo, r):
			if not id in excluir and not id in out:
				libres.append(id)
		out.append_array(_al_azar(libres, n - out.size()))
		if out.size() >= n:
			break
	return out


# Si ya lo tienes todo de un tipo, el premio pasa a otro que aun de algo.
func _tipo_con_algo(tipo: String) -> String:
	if not _libres(tipo, "").is_empty():
		return tipo
	for otro: String in ["carta", "pieza", "gambit"]:
		if not _libres(otro, "").is_empty():
			return otro
	return tipo


func _al_azar(de: Array[String], n: int) -> Array[String]:
	var resto: Array[String] = de.duplicate()
	var out: Array[String] = []
	while out.size() < n and not resto.is_empty():
		out.append(resto.pop_at(rng.randi() % resto.size()))
	return out


# ------------------------------------------------------------ guardado

const CAMPOS := ["activa", "ganada", "rey", "jefe", "nivel_jefe", "combates", "victorias",
	"ofertas", "rival", "ultimo", "premio", "medallas", "en_tablas", "tablas", "cuentas",
	"ultimo_rival", "final", "partida"]
const LISTAS := ["jefes_vencidos", "piezas", "cartas", "mazo", "gambits", "equipados", "favoritas"]


# El mazo guarda como mucho 8/6/4/2. Lo que sobra se queda en cartas.
func _recortar_mazo() -> void:
	var recortado: Array[String] = []
	var cuenta: Dictionary = {}
	for id: String in mazo:
		var rareza: String = Catalogo.carta(id).rareza
		var n: int = int(cuenta.get(rareza, 0))
		if n >= limite_rareza(rareza) or id in recortado:
			continue
		recortado.append(id)
		cuenta[rareza] = n + 1
	mazo.assign(recortado)


# Todo lo de la run en un diccionario para el disco (Progreso.guardar). Con
# el estado del dado: al cargar, lo que salga despues es lo mismo.
func a_dict() -> Dictionary:
	var d: Dictionary = {"rng_seed": rng.seed, "rng_state": rng.state}
	for k: String in CAMPOS:
		d[k] = get(k)
	for k: String in LISTAS:
		d[k] = Array(get(k))
	return d.duplicate(true)


static func desde_dict(d: Dictionary) -> EstadoRun:
	var r := EstadoRun.new()
	for k: String in CAMPOS:
		if d.has(k):
			r.set(k, d[k])
	for k: String in LISTAS:
		if k != "favoritas":
			(r.get(k) as Array).assign(d.get(k, []))
	# Si el guardado no trae la lista de cartas, las tuyas son las del mazo.
	if not d.has("cartas"):
		r.cartas.assign(r.mazo)
	for id: String in r.mazo.duplicate():
		if not id in r.cartas:
			r.cartas.append(id)
	r._recortar_mazo()
	for id: String in d.get("favoritas", []):
		r.marcar_favorita(id)   # respeta la de una por rareza
	r.rng.seed = int(d.get("rng_seed", 0))
	r.rng.state = int(d.get("rng_state", 0))
	return r


# Lo que ha contado un combate, al acabarlo.
func sumar_cuentas(de: Dictionary) -> void:
	for k: String in de:
		cuentas[k] = int(cuentas.get(k, 0)) + int(de[k])


func coste_tablas() -> int:
	return COSTE_TABLAS * (tablas + 1)


# Paga las tablas para repetir contra el mismo rival. false si no te llega.
func pagar_tablas() -> bool:
	if not en_tablas or not Progreso.gastar_medallas(coste_tablas()):
		return false
	en_tablas = false
	tablas += 1
	return true


# La run se acaba sin completarla ('por': ver final).
func perder(por: String = "derrota") -> void:
	activa = false
	en_tablas = false
	partida = {}
	final = por
	rival = {}
	ultimo = {}
