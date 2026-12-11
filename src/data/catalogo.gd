class_name Catalogo
extends RefCounted

# =========================================================
#  CATALOGO: carga los .tres de res://datos/ y los da por id.
#  Estatico y perezoso: no es un autoload para que el core y las pruebas
#  headless lo usen sin montar nada.
#
#  Trampa de exportacion: en una build los .tres aparecen como
#  "x.tres.remap" al listar la carpeta. Se quita el ".remap" y load() hace
#  el resto. Sin esto el catalogo saldria vacio solo en la build.
# =========================================================

const CARPETAS := {
	"piezas": "res://datos/piezas",
	"cartas": "res://datos/cartas",
	"gambits": "res://datos/gambits",
	"reyes": "res://datos/reyes",
	"sobres": "res://datos/sobres",
}
const TIENDA := "res://datos/tienda.tres"

static var _cache: Dictionary = {}   # tipo -> {id -> Resource}


static func todos(tipo: String) -> Dictionary:
	if not _cache.has(tipo):
		_cache[tipo] = _cargar(CARPETAS[tipo])
	return _cache[tipo]


static func pieza(id: String) -> PiezaDef:
	return todos("piezas").get(id, null) as PiezaDef


static func carta(id: String) -> CartaDef:
	return todos("cartas").get(id, null) as CartaDef


static func gambit(id: String) -> GambitDef:
	return todos("gambits").get(id, null) as GambitDef


static func rey(id: String) -> ReyDef:
	return todos("reyes").get(id, null) as ReyDef


static func sobre(id: String) -> SobreDef:
	return todos("sobres").get(id, null) as SobreDef


static func tienda() -> ReglasTienda:
	return load(TIENDA) as ReglasTienda


# Piezas o cartas de una rareza, en orden de id.
static func de_rareza(tipo: String, rareza: String) -> Array:
	var out: Array = []
	for id: String in todos(tipo):
		var r: Resource = todos(tipo)[id]
		if String(r.get("rareza")) == rareza:
			out.append(r)
	return out


static func es_comun(tipo_pieza: String) -> bool:
	var p: PiezaDef = pieza(tipo_pieza)
	return p != null and p.es_comun()


# Para pruebas que cambian datos: vuelve a leer del disco.
static func olvidar() -> void:
	_cache.clear()


static func _cargar(carpeta: String) -> Dictionary:
	var out: Dictionary = {}
	var ficheros: PackedStringArray = DirAccess.get_files_at(carpeta)
	ficheros.sort()
	for f: String in ficheros:
		var nombre: String = f.trim_suffix(".remap")
		if not nombre.ends_with(".tres"):
			continue
		var r: Resource = load(carpeta.path_join(nombre))
		if r == null:
			push_error("Catalogo: no se pudo cargar %s" % nombre)
			continue
		var id: String = String(r.get("id"))
		if out.has(id):
			push_error("Catalogo: id repetido %s en %s" % [id, carpeta])
		out[id] = r
	return out
