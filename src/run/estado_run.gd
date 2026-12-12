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
#  Unas tablas no cuentan: se repite el combate.
#
#  Lo que dura entre runs (los reyes desbloqueados) vive en una variable
#  estatica hasta que llegue el guardado (fase 7d).
# =========================================================

const COMBATES_POR_JEFE := 2
const COMBATES_ANTES_PRIMER_JEFE := 3
const NIVEL_MAX := 4
const OPCIONES := 3

# Fuerza (1-5) segun la amenaza. Al principio de la run se comprime: los
# primeros combates son mas suaves aunque elijas la amenaza alta (fila =
# victorias de la run). Despues, la normal.
const FUERZA_NORMAL := [1, 3, 5]
const FUERZA_INICIO := [[1, 2, 3], [1, 3, 4], [1, 3, 4]]

static var actual: EstadoRun = null
static var reyes_desbloqueados: Array[String] = ["estandar"]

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
var rng := RandomNumberGenerator.new()


static func nueva(p_rey: String, semilla: int = -1) -> EstadoRun:
	var r := EstadoRun.new()
	if semilla >= 0:
		r.rng.seed = semilla
	else:
		r.rng.randomize()
	r.rey = p_rey
	r.jefe = r.sortear_jefe(1)
	return r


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
		ofertas = [Rivales.rodar_jefe(jefe, nivel_jefe, rng)]
		return ofertas
	var ids: Array = Rivales.PLANTILLAS.keys()
	ids.sort()
	var minima: int = amenaza_minima()
	for i: int in OPCIONES:
		var id: String = String(ids.pop_at(rng.randi() % ids.size()))
		# el primero siempre a la amenaza minima: siempre hay una salida suave
		var am: int = minima if i == 0 else rng.randi_range(minima, 3)
		ofertas.append(Rivales.rodar(id, am, fuerza(am), rng))
	ofertas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["amenaza"]) < int(b["amenaza"]))
	return ofertas


func elegir(i: int) -> bool:
	var ops: Array = opciones()
	if not activa or i < 0 or i >= ops.size():
		return false
	rival = ops[i]
	return true


# Ganaste el combate. Devuelve que ha pasado: {"jefe": id vencido o "",
# "desbloqueado": rey nuevo o "", "ganada": run terminada con victoria}.
func ganar() -> Dictionary:
	var out := {"jefe": "", "desbloqueado": "", "ganada": false}
	if not activa or rival.is_empty():
		return out
	victorias += 1
	if bool(rival.get("es_jefe", false)):
		var vencido: String = String(rival["rey"])
		out["jefe"] = vencido
		jefes_vencidos.append(vencido)
		if not vencido in reyes_desbloqueados:
			reyes_desbloqueados.append(vencido)
			out["desbloqueado"] = vencido
		combates = 0
		nivel_jefe += 1
		jefe = sortear_jefe(nivel_jefe) if nivel_jefe <= NIVEL_MAX else ""
		if jefe == "":
			activa = false
			ganada = true
			out["ganada"] = true
	else:
		combates += 1
	rival = {}
	ofertas = []
	ultimo = out
	return out


# Perdiste: la run se acaba.
func perder() -> void:
	activa = false
	rival = {}
	ultimo = {}
