class_name Progreso
extends RefCounted

# =========================================================
#  LO QUE DURA ENTRE RUNS: medallas, reyes desbloqueados, lo comprado en
#  la tienda de medallas y sus ofertas.
#
#  Las MEDALLAS se ganan con cada premio (0-3 segun la amenaza, mas las de
#  un cofre) y 7 por jefe. Se gastan en la TIENDA DE MEDALLAS: 5 ofertas de
#  lo que aun no tienes para siempre (piezas, cartas, gambits y reyes).
#  Lo comprado es PERMANENTE: entra en la run en curso y en el equipo de
#  todas las siguientes; un rey comprado se puede elegir al empezar.
#
#  Estatico y sin nodos (como Catalogo) para que el core y las pruebas lo
#  usen sin montar nada.
#
#  EL GUARDADO: todo esto y la run en curso (EstadoRun.actual) van a un
#  solo fichero, user://progreso.save, con store_var. La Encrucijada lo
#  carga al abrirse la primera vez y lo guarda cada vez que cambia de
#  pantalla; el combate de la run, al acabar. Si cierras a mitad de un
#  combate, al volver ese combate empieza de nuevo contra el mismo rival
#  (no se puede salir de una derrota cerrando el juego).
#
#  EL TUTORIAL Y LAS GUIAS: si ya hiciste el tutorial y que guias
#  ya has visto (src/menus/guia.gd) tambien se guardan aqui.
# =========================================================

const OFERTAS := 5
const PRECIO_CAMBIAR := 1
const PRECIO_CARTA := {"comun": 1, "rara": 2, "epica": 3, "legendaria": 4}
const PRECIO_PIEZA := {"comun": 2, "rara": 3, "epica": 4, "legendaria": 6}
const PRECIO_GAMBIT := 4
const PRECIO_GAMBIT_FLOJO := 2
# Un rey es lo mas caro: una clase entera para toda la run. Sube con su nivel.
const PRECIO_REY := 10
const PRECIO_REY_POR_NIVEL := 2
const PESOS := {"pieza": 30.0, "carta": 40.0, "gambit": 30.0, "rey": 12.0}

static var medallas: int = 0
static var reyes_desbloqueados: Array[String] = ["estandar"]
static var comprados: Dictionary = {"pieza": [], "carta": [], "gambit": []}
# Premios de carta ya cobrados que se pueden consultar aunque acabe su run.
static var cartas_descubiertas: Array[String] = []
# Ofertas de la tienda: [{tipo, id, precio, comprado}]. Duran hasta comprarlas
# o cambiarlas.
static var ofertas: Array = []
static var tutorial_hecho: bool = false
static var tutorial_etapa: String = ""
static var gambit_tutorial: String = ""
static var guias_vistas: Array[String] = []
static var rng := RandomNumberGenerator.new()

const VERSION := 1
const RUTA_NORMAL := "user://progreso.save"
static var ruta: String = RUTA_NORMAL
static var cargado: bool = false


# Todo a cero (pruebas y, en la 7d, "borrar partida").
static func reiniciar() -> void:
	medallas = 0
	reyes_desbloqueados.assign(["estandar"])
	comprados = {"pieza": [], "carta": [], "gambit": []}
	cartas_descubiertas.clear()
	ofertas = []
	tutorial_hecho = false
	tutorial_etapa = ""
	gambit_tutorial = ""
	guias_vistas.clear()
	EstadoRun.actual = null


static func ganar_medallas(n: int) -> void:
	medallas += maxi(0, n)


# false si no te llega: entonces no se cobra nada.
static func gastar_medallas(n: int) -> bool:
	if medallas < n:
		return false
	medallas -= n
	return true


static func desbloquear_rey(id: String) -> bool:
	if id == "" or id in reyes_desbloqueados:
		return false
	reyes_desbloqueados.append(id)
	return true


static func desbloquear_para_pruebas() -> void:
	for id: String in disponibles("rey"):
		desbloquear_rey(id)
	for id: String in Catalogo.todos("piezas"):
		if not id in comprados["pieza"]:
			comprados["pieza"].append(id)
	for tipo: String in ["carta", "gambit"]:
		comprados[tipo].append_array(disponibles(tipo))
	ofertas.clear()


static func tiene(tipo: String, id: String) -> bool:
	if tipo == "rey":
		return id in reyes_desbloqueados
	return id in (comprados.get(tipo, []) as Array)


static func descubrir_carta(id: String) -> void:
	if id in Cartas.IMPLEMENTADAS and not tiene("carta", id) and not id in cartas_descubiertas:
		cartas_descubiertas.append(id)


static func precio(tipo: String, id: String) -> int:
	match tipo:
		"carta":
			return int(PRECIO_CARTA[Catalogo.carta(id).rareza])
		"pieza":
			return int(PRECIO_PIEZA[Catalogo.pieza(id).rareza])
		"gambit":
			return PRECIO_GAMBIT_FLOJO if id in Rivales.GAMBITS_FLOJOS else PRECIO_GAMBIT
		"rey":
			return PRECIO_REY + maxi(0, Catalogo.rey(id).nivel - 1) * PRECIO_REY_POR_NIVEL
	return 0


# Lo que aun no tienes para siempre, de un tipo.
static func disponibles(tipo: String) -> Array[String]:
	var todos: Array[String] = []
	match tipo:
		"pieza":
			for r: String in Rareza.ORDEN:
				todos.append_array(Tienda.ofertables(r))
		"carta":
			for id: String in Cartas.IMPLEMENTADAS:
				todos.append(id)
		"gambit":
			todos.append_array(Gambits.IMPLEMENTADOS)
		"rey":
			for id: String in Catalogo.todos("reyes"):
				todos.append(id)
	var out: Array[String] = []
	for id: String in todos:
		if not tiene(tipo, id):
			out.append(id)
	out.sort()
	return out


# Las ofertas de la tienda: si no hay, se sortean.
static func ver_ofertas() -> Array:
	if ofertas.is_empty():
		sortear_ofertas()
	return ofertas


static func sortear_ofertas() -> void:
	ofertas = []
	var ya: Array[String] = []
	var intentos: int = 0
	while ofertas.size() < OFERTAS and intentos < 50:
		intentos += 1
		var pesos: Dictionary = {}
		for t: String in PESOS:
			var hay: bool = false
			for id: String in disponibles(t):
				if not (t + ":" + id) in ya:
					hay = true
					break
			if hay:
				pesos[t] = PESOS[t]
		var tipo: String = Rivales._ponderado(pesos, [], rng)
		if tipo == "":
			break
		var libres: Array[String] = []
		for id: String in disponibles(tipo):
			if not (tipo + ":" + id) in ya:
				libres.append(id)
		var id: String = libres[rng.randi() % libres.size()]
		ya.append(tipo + ":" + id)
		ofertas.append({"tipo": tipo, "id": id, "precio": precio(tipo, id), "comprado": false})


# Otras ofertas, por medallas.
static func cambiar_ofertas() -> bool:
	if medallas < PRECIO_CAMBIAR:
		return false
	medallas -= PRECIO_CAMBIAR
	sortear_ofertas()
	return true


# Compra la oferta i. Si hay una run en marcha, entra tambien en su equipo.
static func comprar(i: int, run: EstadoRun = null) -> bool:
	var ofs: Array = ver_ofertas()
	if i < 0 or i >= ofs.size():
		return false
	var o: Dictionary = ofs[i]
	if bool(o["comprado"]) or medallas < int(o["precio"]):
		return false
	medallas -= int(o["precio"])
	o["comprado"] = true
	var tipo: String = String(o["tipo"])
	var id: String = String(o["id"])
	if tipo == "rey":
		desbloquear_rey(id)
	else:
		(comprados[tipo] as Array).append(id)
		if run != null and run.activa:
			run.anadir(tipo, id)
	return true


# ------------------------------------------------------------ guardado

static func a_dict() -> Dictionary:
	var run: EstadoRun = EstadoRun.actual
	return {
		"version": VERSION,
		"medallas": medallas,
		"reyes": Array(reyes_desbloqueados),
		"comprados": comprados.duplicate(true),
		"cartas_descubiertas": Array(cartas_descubiertas),
		"ofertas": ofertas.duplicate(true),
		"tutorial": tutorial_hecho,
		"tutorial_etapa": tutorial_etapa,
		"gambit_tutorial": gambit_tutorial,
		"guias": Array(guias_vistas).duplicate(),
		"run": run.a_dict() if run != null else {},
	}


static func desde_dict(d: Dictionary) -> bool:
	if int(d.get("version", 0)) != VERSION:
		return false
	medallas = int(d.get("medallas", 0))
	reyes_desbloqueados.assign(d.get("reyes", ["estandar"]))
	if not "estandar" in reyes_desbloqueados:
		reyes_desbloqueados.push_front("estandar")
	comprados = {"pieza": [], "carta": [], "gambit": []}
	var c: Dictionary = d.get("comprados", {})
	for tipo: String in comprados:
		(comprados[tipo] as Array).assign(c.get(tipo, []))
	cartas_descubiertas.assign(d.get("cartas_descubiertas", []))
	ofertas = (d.get("ofertas", []) as Array).duplicate(true)
	tutorial_hecho = bool(d.get("tutorial", false))
	tutorial_etapa = String(d.get("tutorial_etapa", ""))
	gambit_tutorial = String(d.get("gambit_tutorial", ""))
	guias_vistas.assign(d.get("guias", []))
	var run: Dictionary = d.get("run", {})
	EstadoRun.actual = EstadoRun.desde_dict(run) if not run.is_empty() else null
	if not d.has("cartas_descubiertas") and EstadoRun.actual != null:
		var actual: EstadoRun = EstadoRun.actual
		for id: String in actual.cartas.slice(actual.sorteo_mazo().size()):
			descubrir_carta(id)
	return true


static func guardar() -> bool:
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		push_warning("No se pudo guardar en %s" % ruta)
		return false
	f.store_var(a_dict())
	f.close()
	return true


# Lee el fichero. false si no hay o no vale (y entonces no toca nada).
static func cargar() -> bool:
	cargado = true
	if not FileAccess.file_exists(ruta):
		return false
	var f: FileAccess = FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		return false
	var d: Variant = f.get_var()
	f.close()
	return d is Dictionary and desde_dict(d)


# Empezar de cero: borra el fichero y lo que hay en memoria.
static func borrar() -> void:
	reiniciar()
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
