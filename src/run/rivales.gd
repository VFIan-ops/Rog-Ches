class_name Rivales
extends RefCounted

# =========================================================
#  LOS RIVALES DE LA RUN
#
#  Cada rival es una PLANTILLA: sus piezas favoritas (fijas y con
#  probabilidad), los gambits que le pegan con su peso y la pieza que saca
#  si no le queda ninguna favorita. rodar() hace una TIRADA concreta: que
#  favoritas trae esta vez, 0-2 gambits y lo fuerte que juega.
#
#  El rival no tiene mazo propio: compra sobres en su tienda como tu. Los
#  "rasgos" (como juega cada uno) llegan cuando la IA sepa jugarlos;
#  ensenarlos antes seria prometer en falso.
#
#  Todo con un RandomNumberGenerator que se pasa: con la misma semilla sale
#  la misma tirada (las pruebas y, mas adelante, el guardado lo necesitan).
# =========================================================

# Hasta que rareza de pieza saca un rival (0 comun .. 3 legendaria) segun su
# NIVEL DE FUERZA: su tienda no ofrece nada por encima y la ficha no promete
# favoritas que no va a sacar.
# Nivel de fuerza (1-5) -> [dificultad de la IA, rareza maxima, gambits como amenaza]
const NIVELES_FUERZA := {
	1: [IARival.Dificultad.FACIL, 1, 1],
	2: [IARival.Dificultad.FACIL, 2, 2],
	3: [IARival.Dificultad.NORMAL, 2, 2],
	4: [IARival.Dificultad.NORMAL, 3, 3],
	5: [IARival.Dificultad.DIFICIL, 3, 3],
}

const PLANTILLAS := {
	"nigromante": {
		"nombre": "El Nigromante", "favorita_base": "peon",
		"fijas": ["bruja"],
		"opcionales": [["arana", 0.75], ["", 0.25]],
		"gambits": {"instabilis": 25.0, "toxicum": 20.0, "exitum": 15.0, "hypnosis": 12.0, "vidua": 8.0, "nigrum": 7.0},
	},
	"avaro": {
		"nombre": "El Avaro", "favorita_base": "caballo",
		"fijas": ["reina"],
		"opcionales": [["", 0.50], ["", 0.35]],
		"gambits": {"mercenarius": 28.0, "vidua": 26.0, "candidum": 23.0, "nigrum": 23.0},
	},
	"fortaleza": {
		"nombre": "La Fortaleza", "favorita_base": "torre_ornamentada",
		"fijas": ["torre"],
		"opcionales": [["torre_bastion", 0.50], ["torre_ornamentada", 0.75], ["", 0.25]],
		"gambits": {"gelu": 25.0, "sacro": 22.0, "rex_moritur": 18.0, "vindicta": 15.0, "tandem_conatus": 12.0},
	},
	"horda": {
		"nombre": "La Horda", "favorita_base": "peon",
		"fijas": ["peon"],
		"opcionales": [["peon_chino", 0.75], ["", 0.25]],
		"gambits": {"exitum": 25.0, "vindicta": 20.0, "meteor": 18.0, "instabilis": 15.0, "tandem_conatus": 12.0, "turbatio": 10.0},
	},
	"caballeria": {
		"nombre": "La Caballería", "favorita_base": "caballo",
		"fijas": ["caballo"],
		"opcionales": [["pegaso", 0.60], ["", 0.30]],
		"gambits": {"fulgur": 28.0, "vindicta": 24.0, "tandem_conatus": 20.0, "turbatio": 16.0},
	},
	"verdugo": {
		"nombre": "El Verdugo", "favorita_base": "asesino",
		"fijas": ["asesino"],
		"opcionales": [["torre_bastion", 0.75], ["", 0.25]],
		"gambits": {"exitum": 26.0, "instabilis": 22.0, "sanguis": 22.0, "rex_moritur": 18.0, "toxicum": 16.0, "vulnus": 14.0, "vindicta": 10.0, "meteor": 8.0},
	},
	"enjambre": {
		"nombre": "El Enjambre", "favorita_base": "peon_chino",
		"fijas": ["arana"],
		"opcionales": [["rosa_de_los_vientos", 0.60], ["", 0.25]],
		"gambits": {"toxicum": 30.0, "instabilis": 20.0, "gelu": 14.0, "hypnosis": 10.0, "vidua": 8.0},
	},
	"alquimista": {
		"nombre": "El Alquimista", "favorita_base": "baby_alfil",
		"fijas": ["bruja"],
		"opcionales": [["rosa_de_los_vientos", 0.60], ["", 0.30]],
		"gambits": {"turbatio": 24.0, "hypnosis": 20.0, "alea": 20.0, "meteor": 18.0, "gelu": 14.0, "instabilis": 10.0},
	},
	"monarca": {
		"nombre": "El Monarca", "favorita_base": "peon",
		"fijas": ["reina"],
		"opcionales": [["emperador", 0.60], ["", 0.30]],
		"gambits": {"sacro": 24.0, "candidum": 20.0, "rex_moritur": 18.0, "gelu": 14.0, "vindicta": 14.0},
	},
	"vidente": {
		"nombre": "El Vidente", "favorita_base": "baby_alfil",
		"fijas": ["alfil"],
		"opcionales": [["baby_alfil", 0.75], ["emperador", 0.50], ["", 0.25]],
		"gambits": {"hypnosis": 26.0, "gelu": 18.0, "sacro": 14.0, "candidum": 12.0, "turbatio": 8.0},
	},
}

# Que plantilla acompana a cada coleccion de rey: el jefe saca la suya.
const DE_COLECCION := {
	"nigromancia": "nigromante", "avaricia": "avaro", "alquimia": "alquimista",
	"horda": "horda", "fortaleza": "fortaleza", "verdugos": "verdugo",
	"videncia": "vidente", "enjambre": "enjambre", "monarquia": "monarca",
	"caballeria": "caballeria",
}

# EL JEFE no tiene suerte: escoge a proposito. Mas favoritas (con alguna
# legendaria), siempre 2 gambits (3 con el Soberano) y solo de los fuertes.
const JEFE_FAVORITAS := 4
const JEFE_TEMA_MAX := 2
const GAMBITS_FLOJOS := ["candidum", "nigrum", "vidua", "mercenarius", "gelu"]


# Una tirada de un rival normal. amenaza 1-3 (lo que promete: premio y
# calaveras); nivel 1-5 (lo fuerte que es de verdad; 0 = el de su amenaza).
static func rodar(id: String, amenaza: int, nivel: int, rng: RandomNumberGenerator) -> Dictionary:
	var def: Dictionary = PLANTILLAS[id]
	var am: int = clampi(amenaza, 1, 3)
	var nv: int = clampi(nivel, 1, 5) if nivel > 0 else am * 2 - 1
	var datos: Array = NIVELES_FUERZA[nv]
	return {
		"id": id,
		"nombre": String(def["nombre"]),
		"rey": "estandar",
		"es_jefe": false,
		"amenaza": am,
		"nivel": nv,
		"dificultad": int(datos[0]),
		"rareza_max": int(datos[1]),
		"favoritas": _favoritas(def, int(datos[1]), rng),
		"gambits": _gambits(def, int(datos[2]), rng),
	}


# El jefe de la run: lleva su rey y la plantilla de su coleccion.
# nivel_jefe 1 juega en normal; del segundo en adelante, en dificil.
static func rodar_jefe(rey_id: String, nivel_jefe: int, rng: RandomNumberGenerator) -> Dictionary:
	var rey: ReyDef = Catalogo.rey(rey_id)
	var id: String = plantilla_de_rey(rey_id)
	var def: Dictionary = PLANTILLAS[id]
	var cuantos: int = Gambits.HUECOS_SOBERANO if rey.pasiva == "tres_gambits" else Gambits.HUECOS
	return {
		"id": id,
		"nombre": rey.nombre,
		"rey": rey_id,
		"es_jefe": true,
		"nivel_jefe": nivel_jefe,
		"amenaza": 3,
		"nivel": 5,
		"dificultad": IARival.Dificultad.NORMAL if nivel_jefe <= 1 else IARival.Dificultad.DIFICIL,
		"rareza_max": 3,
		"favoritas": _favoritas_jefe(def, rng),
		"gambits": _gambits_jefe(def, cuantos, rng),
	}


static func plantilla_de_rey(rey_id: String) -> String:
	if PLANTILLAS.has(rey_id):
		return rey_id
	var rey: ReyDef = Catalogo.rey(rey_id)
	if rey != null and DE_COLECCION.has(rey.coleccion):
		return String(DE_COLECCION[rey.coleccion])
	return "horda"


static func rango(pieza: String) -> int:
	var p: PiezaDef = Catalogo.pieza(pieza)
	return Rareza.indice(p.rareza) if p != null else 0


# Las piezas que la tienda puede ofrecer, hasta una rareza.
static func piezas_hasta(tope: int) -> Array[String]:
	var out: Array[String] = []
	for i: int in range(0, tope + 1):
		out.append_array(Tienda.ofertables(Rareza.ORDEN[i]))
	return out


# ------------------------------------------------------------ tiradas

static func _favoritas(def: Dictionary, tope: int, rng: RandomNumberGenerator) -> Array[String]:
	var out: Array[String] = []
	for p: String in def["fijas"]:
		if not p in out and rango(p) <= tope:
			out.append(p)
	for opc: Array in def["opcionales"]:
		if rng.randf() > float(opc[1]):
			continue
		var p: String = String(opc[0])
		if p == "":
			p = _al_azar(piezas_hasta(tope), out, rng)
		if p != "" and not p in out and rango(p) <= tope:
			out.append(p)
	if out.is_empty():
		out.append(String(def["favorita_base"]))
	return out


# Cuantos gambits (0-2): a mas amenaza, mas facil que sean 2.
static func num_gambits(amenaza: int, rng: RandomNumberGenerator) -> int:
	var r: float = rng.randf()
	var cortes: Array = {1: [0.40, 0.85], 2: [0.20, 0.65], 3: [0.05, 0.40]}[clampi(amenaza, 1, 3)]
	if r < float(cortes[0]):
		return 0
	return 1 if r < float(cortes[1]) else 2


static func _gambits(def: Dictionary, amenaza: int, rng: RandomNumberGenerator) -> Array[String]:
	var out: Array[String] = []
	for i: int in num_gambits(amenaza, rng):
		var g: String = _ponderado(def["gambits"], out, rng)
		if g == "":
			break
		out.append(g)
	return out


# Su tema (hasta 2, lo mas caro primero) + una legendaria + epicas o
# legendarias hasta 4.
static func _favoritas_jefe(def: Dictionary, rng: RandomNumberGenerator) -> Array[String]:
	var tema: Array[String] = []
	for p: String in def["fijas"]:
		if not p in tema:
			tema.append(p)
	for opc: Array in def["opcionales"]:
		if String(opc[0]) != "" and not String(opc[0]) in tema:
			tema.append(String(opc[0]))
	tema.sort_custom(func(a: String, b: String) -> bool: return rango(a) > rango(b))
	var out: Array[String] = tema.slice(0, JEFE_TEMA_MAX)
	var legend: String = _al_azar(Tienda.ofertables(Rareza.LEGENDARIA), out, rng)
	if legend != "" and out.size() < JEFE_FAVORITAS:
		out.append(legend)
	var caras: Array[String] = Tienda.ofertables(Rareza.EPICA) + Tienda.ofertables(Rareza.LEGENDARIA)
	while out.size() < JEFE_FAVORITAS:
		var p: String = _al_azar(caras, out, rng)
		if p == "":
			break
		out.append(p)
	return out


static func _gambits_jefe(def: Dictionary, cuantos: int, rng: RandomNumberGenerator) -> Array[String]:
	var pesos: Dictionary = {}
	for g: String in def["gambits"]:
		if not g in GAMBITS_FLOJOS:
			pesos[g] = def["gambits"][g]
	var out: Array[String] = []
	while out.size() < cuantos:
		var g: String = _ponderado(pesos, out, rng)
		if g == "":
			break
		out.append(g)
	var fuertes: Array[String] = []
	for g: String in Gambits.IMPLEMENTADOS:
		if not g in GAMBITS_FLOJOS:
			fuertes.append(g)
	while out.size() < cuantos:
		var g: String = _al_azar(fuertes, out, rng)
		if g == "":
			break
		out.append(g)
	return out


static func _al_azar(de: Array[String], excluir: Array[String], rng: RandomNumberGenerator) -> String:
	var libres: Array[String] = []
	for p: String in de:
		if not p in excluir:
			libres.append(p)
	return "" if libres.is_empty() else libres[rng.randi() % libres.size()]


static func _ponderado(pesos: Dictionary, excluir: Array[String], rng: RandomNumberGenerator) -> String:
	var total: float = 0.0
	for k: String in pesos:
		if not k in excluir:
			total += float(pesos[k])
	if total <= 0.0:
		return ""
	var r: float = rng.randf() * total
	for k: String in pesos:
		if k in excluir:
			continue
		r -= float(pesos[k])
		if r <= 0.0:
			return k
	return ""
