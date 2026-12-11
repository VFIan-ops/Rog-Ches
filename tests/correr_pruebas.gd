extends SceneTree

# Lanza todas las pruebas de tests/unit en headless.
#   godot --headless --path . --script tests/correr_pruebas.gd
# Cada prueba es un .gd con funciones prueba_*() que devuelven "" si va bien
# o el motivo del fallo. Mantiene el formato de salida del proyecto viejo:
# lineas ">>" y al final ">> RESULTADO: bien" o ">> RESULTADO: MAL en N".

const CARPETA := "res://tests/unit"


func _init() -> void:
	var fallos: int = 0
	var total: int = 0
	for fichero: String in DirAccess.get_files_at(CARPETA):
		if not fichero.ends_with(".gd"):
			continue
		var script: GDScript = load(CARPETA.path_join(fichero))
		var prueba: Object = script.new()
		for m: Dictionary in script.get_script_method_list():
			var nombre: String = m["name"]
			if not nombre.begins_with("prueba_"):
				continue
			total += 1
			var motivo: String = prueba.call(nombre)
			if motivo == "":
				print(">> bien  %s.%s" % [fichero, nombre])
			else:
				fallos += 1
				print(">> MAL   %s.%s: %s" % [fichero, nombre, motivo])
	if total == 0:
		print(">> RESULTADO: MAL en 0 (no se ha encontrado ninguna prueba)")
		quit(1)
		return
	print(">> RESULTADO: bien" if fallos == 0 else ">> RESULTADO: MAL en %d" % fallos)
	quit(0 if fallos == 0 else 1)
