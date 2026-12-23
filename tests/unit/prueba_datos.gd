extends RefCounted


func prueba_el_catalogo_carga_todo() -> String:
	var esperado := {"piezas": 24, "cartas": 92, "gambits": 20, "reyes": 15, "sobres": 12}
	for tipo: String in esperado:
		var n: int = Catalogo.todos(tipo).size()
		if n != esperado[tipo]:
			return "%s: %d y se esperaban %d" % [tipo, n, esperado[tipo]]
	return "bien" if Catalogo.tienda() != null else "falta datos/tienda.tres"


func prueba_las_piezas_comunes() -> String:
	var ids: Array = Catalogo.de_rareza("piezas", Rareza.COMUN).map(func(p: PiezaDef) -> String: return p.id)
	ids.sort()
	var esperado: Array = ["abanderado", "asesino", "lobo", "peon", "peon_chino"]
	return "bien" if ids == esperado else "comunes: %s" % [ids]


func prueba_precios_de_piezas() -> String:
	if Catalogo.pieza("reina").precio != 105 or Catalogo.pieza("peon").precio != 6:
		return "reina %d, peon %d" % [Catalogo.pieza("reina").precio, Catalogo.pieza("peon").precio]
	if Catalogo.pieza("arconte").en_tienda:
		return "el arconte no deberia salir en la tienda"
	return "bien"


func prueba_cartas_completas() -> String:
	for id: String in Catalogo.todos("cartas"):
		var c: CartaDef = Catalogo.carta(id)
		if c.nombre == "" or c.texto == "" or c.duracion == "":
			return "%s esta incompleta" % id
		if Rareza.indice(c.rareza) < 0:
			return "%s tiene rareza rara: %s" % [id, c.rareza]
		if "%d" in c.duracion and c.turnos <= 0:
			return "%s dice '%s' pero no tiene turnos" % [id, c.duracion]
	return "bien"


func prueba_sinergias_apuntan_a_cartas_que_existen() -> String:
	for id: String in Catalogo.todos("reyes"):
		var r: ReyDef = Catalogo.rey(id)
		for carta: String in r.sinergia_cartas:
			if Catalogo.carta(carta) == null:
				return "%s mejora %s, que no existe" % [id, carta]
	return "bien"


func prueba_sobres() -> String:
	var s: SobreDef = Catalogo.sobre("starter_pack")
	if s == null or s.num_cartas != 2 or s.precio != 10:
		return "el sobre inicial no es de 2 cartas a 10"
	var total: float = 0.0
	for r: String in s.probabilidades:
		total += float(s.probabilidades[r])
	if not is_equal_approx(total, 100.0):
		return "las probabilidades del inicial suman %s" % total
	if Catalogo.sobre("crown_of_legends").garantia != Rareza.LEGENDARIA:
		return "Crown of Legends no garantiza legendaria"
	if not Catalogo.sobre("chaos_pack").tematico:
		return "Chaos no es tematico"
	return "bien"


func prueba_traduccion_inglesa() -> String:
	var antes: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var t: String = TranslationServer.translate("Tesoro Real")
	var n: String = TranslationServer.translate(Catalogo.pieza("peon").nombre)
	TranslationServer.set_locale(antes)
	if t != "Royal Treasure":
		return "Tesoro Real en ingles sale '%s'" % t
	return "bien" if n == "Pawn" else "Peon en ingles sale '%s'" % n


# En la web no hay fuentes del sistema: un simbolo que no este en la del juego
# sale como un cuadrado.
func prueba_la_fuente_tiene_todos_los_simbolos() -> String:
	var fuente: FontFile = (load("res://assets/fuentes/rogchess_jersey.ttf") as FontFile).duplicate()
	fuente.allow_system_fallback = false
	var cadenas := RegEx.create_from_string("\"([^\"\\n]*)\"")
	for ruta: String in _ficheros_con_texto("res://src") + _ficheros_con_texto("res://datos") + ["res://i18n/textos.csv"]:
		var texto: String = FileAccess.get_file_as_string(ruta)
		if ruta.ends_with(".gd"):
			texto = "".join(cadenas.search_all(texto).map(func(m: RegExMatch) -> String: return m.get_string(1)))
		for i: int in texto.length():
			var codigo: int = texto.unicode_at(i)
			if codigo >= 32 and not fuente.has_char(codigo):
				return "%s usa '%s' (U+%X), que no esta en la fuente" % [ruta, char(codigo), codigo]
	return "bien"


func _ficheros_con_texto(carpeta: String) -> Array:
	var out: Array = []
	for f: String in DirAccess.get_files_at(carpeta):
		if f.get_extension() in ["gd", "tres", "tscn"]:
			out.append(carpeta.path_join(f))
	for d: String in DirAccess.get_directories_at(carpeta):
		out.append_array(_ficheros_con_texto(carpeta.path_join(d)))
	return out
