class_name CombateGuardado
extends RefCounted

# =========================================================
#  UN COMBATE A MEDIAS, para el disco.
#
#  Un combate son unos pocos objetos sin nodos (Combate y lo que cuelga de
#  el, IARival y CuentasCombate) y las Piezas. Se recorren sus variables de
#  script, asi que una variable nueva en cualquiera de ellos se guarda sola:
#    - las Piezas van aparte, en una lista, y donde haya una se apunta su
#      numero (una pieza puede estar en el tablero, ser la presa de otra y
#      haber movido este turno, y tiene que seguir siendo la misma);
#    - los dados guardan su semilla y por donde van: lo que iba a salir, sale;
#    - las referencias entre los objetos no se guardan: las pone cargar(), que
#      los crea como siempre y luego les da sus valores.
#
#  Si cambia lo que significa un dato, sube VERSION: los combates de antes
#  se descartan y empiezan de cero.
# =========================================================

const VERSION := 1
const PIEZA := "@pieza"
const DADO := "@dado"


# 'cuentas' puede ser null.
static func guardar(c: Combate, ia: IARival, cuentas: CuentasCombate) -> Dictionary:
	var objetos: Dictionary = _objetos(c, ia, cuentas)
	var piezas: Array[Pieza] = []
	var d := {"version": VERSION, "ancho": c.tablero.ancho, "alto": c.tablero.alto,
		"dificultad": int(ia.dificultad), "misiones": c.misiones != null, "objetos": {}, "piezas": []}
	for nombre: String in objetos:
		d["objetos"][nombre] = _leer(objetos[nombre], objetos.values(), piezas)
	# la lista crece mientras se leen: una pieza puede llevar a otra
	var i: int = 0
	while i < piezas.size():
		d["piezas"].append(_leer(piezas[i], objetos.values(), piezas))
		i += 1
	return d


# {"combate", "ia", "cuentas"}, o {} si no hay nada que valga.
static func cargar(d: Dictionary) -> Dictionary:
	if int(d.get("version", 0)) != VERSION:
		return {}
	var c := Combate.new(TableroEstado.new(d["ancho"], d["alto"]))
	if d["misiones"]:
		c.misiones = Misiones.new(c)
	c.registro = Registro.new(c)
	var ia := IARival.new(d["dificultad"])
	ia.preparar(c)
	var cuentas := CuentasCombate.new()
	var piezas: Array[Pieza] = []
	for datos: Dictionary in d["piezas"]:
		piezas.append(Pieza.new(datos["tipo"], datos["bando"]))
	for i: int in piezas.size():
		_escribir(piezas[i], d["piezas"][i], piezas)
	var objetos: Dictionary = _objetos(c, ia, cuentas)
	for nombre: String in d["objetos"]:
		_escribir(objetos[nombre], d["objetos"][nombre], piezas)
	cuentas.escuchar(c)
	return {"combate": c, "ia": ia, "cuentas": cuentas}


static func _objetos(c: Combate, ia: IARival, cuentas: CuentasCombate) -> Dictionary:
	var out := {"combate": c, "tablero": c.tablero, "turno": c.turno, "tormenta": c.tormenta,
		"economia": c.economia, "tienda": c.tienda, "ia": ia, "tienda_rival": ia.tienda}
	if c.misiones != null:
		out["misiones"] = c.misiones
	if c.registro != null:
		out["registro"] = c.registro
	if cuentas != null:
		out["cuentas"] = cuentas
	return out


# ------------------------------------------------------------ de objeto a datos

static func _leer(o: Object, objetos: Array, piezas: Array[Pieza]) -> Dictionary:
	var out: Dictionary = {}
	for p: Dictionary in o.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v: Variant = o.get(p["name"])
			if not (v is Object and v in objetos):
				out[p["name"]] = _a_datos(v, piezas)
	return out


static func _a_datos(v: Variant, piezas: Array[Pieza]) -> Variant:
	if v is RandomNumberGenerator:
		return {DADO: [v.seed, v.state]}
	if v is Pieza:
		if not v in piezas:
			piezas.append(v)
		return {PIEZA: piezas.find(v)}
	if v is Array:
		# El disco no conserva el script de Array[Pieza], aun estando vacio.
		if v.get_typed_builtin() != TYPE_OBJECT and not _con_objetos(v):
			return v.duplicate(true)   # conserva el tipo de la lista
		return v.map(func(x: Variant) -> Variant: return _a_datos(x, piezas))
	if v is Dictionary:
		var out: Dictionary = {}
		for k: Variant in v:
			out[k] = _a_datos(v[k], piezas)
		return out
	assert(not v is Object, "esto no se sabe guardar: %s" % v)
	return v


static func _con_objetos(lista: Array) -> bool:
	return lista.any(func(x: Variant) -> bool: return x is Object or x is Dictionary or (x is Array and _con_objetos(x)))


# ------------------------------------------------------------ de datos a objeto

static func _escribir(o: Object, datos: Dictionary, piezas: Array[Pieza]) -> void:
	for k: String in datos:
		var v: Variant = _de_datos(datos[k], piezas)
		var hay: Variant = o.get(k)
		if hay is RandomNumberGenerator:
			hay.seed = v[0]
			hay.state = v[1]
		elif hay is Array:
			if v.is_empty():
				hay.clear()
			else:
				hay.assign(v)
		else:
			o.set(k, v)


static func _de_datos(v: Variant, piezas: Array[Pieza]) -> Variant:
	if v is Dictionary:
		if v.has(PIEZA):
			return piezas[v[PIEZA]]
		if v.has(DADO):
			return v[DADO]
		var out: Dictionary = {}
		for k: Variant in v:
			out[k] = _de_datos(v[k], piezas)
		return out
	if v is Array:
		if not _con_objetos(v):
			return v.duplicate(true)
		return v.map(func(x: Variant) -> Variant: return _de_datos(x, piezas))
	return v
