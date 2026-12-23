extends SceneTree

# Lanza todas las pruebas de tests/unit en headless.
#   godot --headless --path . --script tests/correr_pruebas.gd
# Con "-- 2/6" corre solo la segunda de seis partes (reparte los ficheros):
# para lanzarlas a la vez, cada proceso necesita su carpeta de usuario.
# Cada prueba es un .gd con funciones prueba_*() que devuelven "bien" si va
# bien o el motivo del fallo. "bien" y no "": una funcion -> String que se
# rompe a mitad (error de script) devuelve "" sin avisar, y con "" como
# exito una prueba rota saldria en verde. Salida: lineas ">>" y al final
# ">> RESULTADO: bien" o ">> RESULTADO: MAL en N".

const CARPETA := "res://tests/unit"


# En _initialize y no en _init: en _init el SceneTree aun no es el bucle
# principal (Engine.get_main_loop() es null) y las pruebas que montan escenas
# no tienen raiz donde colgarlas.
# Y tras un fotograma: antes, la raiz aun no esta dentro del arbol y una
# escena colgada de ella no recibe _ready.
func _initialize() -> void:
	await process_frame
	# Los autoloads SI estan con --script (Godot 4.5), y Ajustes ya ha cargado
	# los del jugador: lo que las pruebas cambien se guarda aparte y se borra.
	var aj: Node = root.get_node_or_null("Ajustes")
	if aj != null:
		aj.set("ruta", "user://pruebas_ajustes.cfg")
	Fx.temblores = true
	# Se pone a mano el idioma por defecto del juego (Ajustes.IDIOMA_DEFECTO),
	# o saldria el del sistema.
	TranslationServer.set_locale("es")
	# El guardado de las pruebas va aparte: nunca pisa el del juego.
	Progreso.ruta = "user://pruebas_progreso.save"
	Progreso.cargado = true
	# Las guias taparian las pantallas: sus pruebas las encienden.
	Guia.activas = false
	var fallos: int = 0
	var total: int = 0
	for fichero: String in _ficheros():
		var script: GDScript = load(CARPETA.path_join(fichero))
		var prueba: Object = script.new()
		for m: Dictionary in script.get_script_method_list():
			var nombre: String = m["name"]
			if not nombre.begins_with("prueba_"):
				continue
			total += 1
			var r: Variant = prueba.call(nombre)
			var motivo: String = r if r is String else ""
			if motivo == "":
				motivo = "la prueba se ha roto (mira los SCRIPT ERROR de arriba)"
			if motivo == "bien":
				print(">> bien  %s.%s" % [fichero, nombre])
			else:
				fallos += 1
				print(">> MAL   %s.%s: %s" % [fichero, nombre, motivo])
	if total == 0:
		print(">> RESULTADO: MAL en 0 (no se ha encontrado ninguna prueba)")
		quit(1)
		return
	Progreso.borrar()
	DirAccess.remove_absolute("user://pruebas_ajustes.cfg")
	print(">> RESULTADO: bien" if fallos == 0 else ">> RESULTADO: MAL en %d" % fallos)
	quit(0 if fallos == 0 else 1)


# Los de esta parte (todos, si no se pide ninguna).
func _ficheros() -> Array[String]:
	var parte: PackedStringArray = ["1", "1"]
	for arg: String in OS.get_cmdline_user_args():
		if arg.count("/") == 1:
			parte = arg.split("/")
	var out: Array[String] = []
	var n: int = 0
	for fichero: String in DirAccess.get_files_at(CARPETA):
		if not fichero.ends_with(".gd"):
			continue
		if n % maxi(int(parte[1]), 1) == int(parte[0]) - 1:
			out.append(fichero)
		n += 1
	return out
