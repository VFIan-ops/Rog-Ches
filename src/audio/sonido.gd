class_name Sonido
extends RefCounted

# =========================================================
#  SONIDO: por donde se piden los sonidos desde cualquier sitio.
#
#      Sonido.efecto("mover")                 uno de mover_1, mover_2 al azar
#      Sonido.efecto("desplegar", "rara")     desplegar_rara (o desplegar)
#
#  Estatico para que lo use cualquiera sin buscar nodos. Lo que suena de
#  verdad lo hace el autoload Audio (src/autoload/audio.gd); sin el (pruebas con
#  --script) no suena nada, pero se apunta en 'pedidos', y asi las pruebas
#  miran que sonido ha pedido cada cosa.
#
#  Los ficheros estan en assets/audio/sfx/ y se llaman como lo que hacen.
#  Pedir uno que no existe no pasa nada: calla.
# =========================================================

const MAX_PEDIDOS := 40

static var pedidos: Array[String] = []


static func efecto(nombre: String, variante: String = "", volumen: float = 1.0) -> void:
	pedidos.append(nombre if variante == "" else nombre + "_" + variante)
	if pedidos.size() > MAX_PEDIDOS:
		pedidos.pop_front()
	var audio: Node = _audio()
	if audio != null:
		audio.call("efecto", nombre, variante, volumen)


# Musica: la pista de cada pantalla, por nombre (menu,
# encrucijada, encrucijada_jefe, coleccion, tienda, combate, tormenta, jefe,
# victoria). 'musica_actual' es la que toca, para las pruebas.
static var musica_actual: String = ""
static var cortinilla_ultima: String = ""


static func musica(nombre: String) -> void:
	musica_actual = nombre
	var audio: Node = _audio()
	if audio != null:
		audio.call("musica", nombre)


# Victoria o derrota: corta la musica, suena la cortinilla y luego 'luego'
# ("" = silencio).
static func cortinilla(nombre: String, luego: String = "") -> void:
	cortinilla_ultima = nombre
	musica_actual = luego
	var audio: Node = _audio()
	if audio != null:
		audio.call("cortinilla", nombre, luego)


static func ultimo() -> String:
	return pedidos.back() if not pedidos.is_empty() else ""


static func _audio() -> Node:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	return arbol.root.get_node_or_null("Audio") if arbol != null else null


# "mover_1.ogg" y "mover_2.ogg" van a "mover"; "desplegar_rara.ogg" a
# "desplegar_rara". Solo se quita el numero del final.
static func montar_indice(dir: String) -> Dictionary:
	var idx: Dictionary = {}
	if not DirAccess.dir_exists_absolute(dir):
		return idx
	for f: String in ResourceLoader.list_directory(dir):
		if not f.ends_with(".ogg") and not f.ends_with(".wav"):
			continue
		# La firma se queda en el archivo. Las acciones se piden por nombre.
		var base: String = f.get_basename().trim_prefix("vfian_")
		var partes: PackedStringArray = base.rsplit("_", true, 1)
		if partes.size() == 2 and partes[1].is_valid_int():
			base = partes[0]
		if not idx.has(base):
			idx[base] = []
		(idx[base] as Array).append(dir.path_join(f))
	return idx


static func poner_volumen(bus: String, lineal: float) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i == -1:
		return
	AudioServer.set_bus_mute(i, lineal <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(lineal, 0.001)))
