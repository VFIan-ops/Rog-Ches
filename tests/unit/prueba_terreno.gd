extends RefCounted

# Los campos de cada combate: medidas y formas del tablero (Forma), los
# terrenos y sus reglas (Terreno), su sitio en la run y en la partida libre.

const B := Bando.BLANCAS
const N := Bando.NEGRAS
const ESCENA := preload("res://src/combate/combate.tscn")


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _combate(campo: Dictionary) -> Combate:
	var c := Combate.new(Montajes.campo(campo))
	c.tienda = Tienda.new(1)
	c.empezar()
	return c


# Todas las medidas y formas que se pueden jugar.
func _formas() -> Array:
	var out: Array = []
	for lado: int in Forma.LADOS:
		for f: String in Forma.NOMBRES:
			if Forma.valida(f, lado):
				out.append({"lado": lado, "forma": f})
	return out


# Las casillas por las que se puede andar estan todas unidas.
func _unido(t: TableroEstado) -> bool:
	var libres: Array[Vector2i] = []
	for y: int in t.alto:
		for x: int in t.ancho:
			if t.transitable(Vector2i(x, y)):
				libres.append(Vector2i(x, y))
	var visto: Dictionary = {libres[0]: true}
	var cola: Array[Vector2i] = [libres[0]]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_back()
		for d: Vector2i in Movimientos.OCHO:
			if t.transitable(c + d) and not visto.has(c + d):
				visto[c + d] = true
				cola.append(c + d)
	return visto.size() == libres.size()


# ------------------------------------------------------------ forma

func prueba_medidas_de_cada_forma() -> String:
	var casos := {
		["cuadrado", 6]: Vector2i(6, 6), ["octogono", 9]: Vector2i(9, 9),
		["estrecho", 10]: Vector2i(8, 10), ["ancho", 8]: Vector2i(8, 6),
		["estrecho", 7]: Vector2i(7, 7),   # no cabe: se queda cuadrado
	}
	for k: Array in casos:
		var m: Vector2i = Forma.medidas(k[0], k[1])
		if m != casos[k]:
			return "%s de %d mide %s" % [k[0], k[1], m]
	return "bien"


func prueba_el_octogono_pierde_las_esquinas() -> String:
	var t: TableroEstado = Montajes.campo({"lado": 8, "forma": "octogono"})
	if Forma.huecos("octogono", 7).size() != 4 or Forma.huecos("octogono", 8).size() != 12:
		return "huecos: %d en 7 y %d en 8" % [Forma.huecos("octogono", 7).size(), Forma.huecos("octogono", 8).size()]
	if t.dentro(Vector2i(0, 0)) or t.dentro(Vector2i(1, 0)) or t.transitable(Vector2i(7, 7)):
		return "las esquinas siguen en el tablero"
	if not t.dentro(Vector2i(2, 0)) or not t.copiar().huecos.has(Vector2i(0, 0)):
		return "la copia pierde los huecos o sobran huecos"
	return "bien"


func prueba_el_texto_del_tablero() -> String:
	var a: String = Forma.texto("estrecho", 10)
	var b: String = Forma.texto("octogono", 9)
	return "bien" if a == "8×10" and b.begins_with("9×9 ") else "salen '%s' y '%s'" % [a, b]


func prueba_el_sorteo_siempre_vale() -> String:
	var rng := _rng(7)
	var formas: Dictionary = {}
	for i: int in 300:
		var f: Dictionary = Forma.sortear(rng)
		if not Forma.valida(f["forma"], f["lado"]):
			return "sale %s" % f
		formas[f["forma"]] = true
	return "bien" if formas.size() == 4 else "en 300 tiradas solo salen %s" % formas.keys()


func prueba_los_reyes_en_el_centro_del_fondo() -> String:
	for f: Dictionary in _formas():
		var t: TableroEstado = Montajes.campo(f)
		var col: int = floori((t.ancho - 1) / 2.0)
		if t.rey_de(B) != Vector2i(col, t.alto - 1) or t.rey_de(N) != Vector2i(col, 0):
			return "en %s los reyes van en %s y %s" % [f, t.rey_de(B), t.rey_de(N)]
	return "bien"


func prueba_la_tormenta_no_cuenta_los_huecos() -> String:
	var t: TableroEstado = Montajes.campo({"lado": 8, "forma": "octogono"})
	for c: Vector2i in Tormenta.casillas_del_anillo(t, 0):
		if not t.dentro(c):
			return "el primer anillo incluye el hueco %s" % c
	return "bien"


# ------------------------------------------------------------ terreno

func prueba_todas_las_colocaciones_sirven() -> String:
	for id: String in TerrenoMapas.MAPAS:
		for f: Dictionary in _formas():
			var sirven: Array[int] = Terreno.variantes_para(id, f["forma"], f["lado"])
			if sirven.size() < floori(Terreno.variantes(id) / 2.0):
				return "en %s %s solo sirven %d colocaciones" % [id, f, sirven.size()]
			for v: int in sirven:
				var campo: Dictionary = f.merged({"terreno": id, "variante": v})
				var t: TableroEstado = Montajes.campo(campo)
				for c: Vector2i in t.terreno:
					var gemela := Vector2i(t.ancho - 1 - c.x, t.alto - 1 - c.y)
					if t.terreno.get(gemela, "") != t.terreno[c]:
						return "%s no es simetrico en %s" % [campo, c]
					if c.y == 0 or c.y == t.alto - 1:
						return "%s pone terreno en la fila de un rey (%s)" % [campo, c]
				if not _unido(t):
					return "%s deja el tablero partido" % campo
				if t.terreno.is_empty() and t.zona_volcan.is_empty() and t.niebla.is_empty():
					return "%s no pone nada" % campo
				for c: Vector2i in t.portales:
					var g: Vector2i = t.portales[c]
					if g != Vector2i(t.ancho - 1 - c.x, t.alto - 1 - c.y) or t.portales.get(g) != c:
						return "%s: el portal %s no va a su gemelo" % [campo, c]
	return "bien"


func prueba_la_niebla_cerrada_lo_tapa_todo() -> String:
	for f: Dictionary in _formas():
		var t: TableroEstado = Montajes.campo(f.merged({"terreno": "niebla", "variante": 0}))
		var n: int = 0
		for y: int in t.alto:
			for x: int in t.ancho:
				if t.dentro(Vector2i(x, y)):
					n += 1
		if t.niebla.size() != n:
			return "en %s tapa %d de %d" % [f, t.niebla.size(), n]
	return "bien"


func prueba_la_llanura_no_pone_nada() -> String:
	var t: TableroEstado = Montajes.campo({"terreno": Terreno.LLANURA, "variante": 3})
	return "bien" if t.terreno.is_empty() else "la llanura pone %s" % t.terreno


func prueba_el_sorteo_de_terreno() -> String:
	var rng := _rng(3)
	var vistos: Dictionary = {}
	for i: int in 400:
		var s: Dictionary = Terreno.sortear(rng)
		if not Terreno.NOMBRES.has(s["terreno"]) or int(s["variante"]) < 0 \
				or (s["terreno"] != Terreno.LLANURA and int(s["variante"]) >= Terreno.variantes(s["terreno"])):
			return "sale %s" % s
		vistos[s["terreno"]] = true
	return "bien" if vistos.size() == Terreno.NOMBRES.size() else "en 400 tiradas solo salen %s" % vistos.keys()


func prueba_el_muro_corta_el_paso() -> String:
	var t: TableroEstado = Montajes.inicio()
	t.colocar(Vector2i(0, 5), "torre", B)
	t.terreno[Vector2i(0, 3)] = "muro"
	var j: Array[Vector2i] = Movimientos.pseudo(t, Vector2i(0, 5))
	if Vector2i(0, 4) not in j:
		return "la torre no llega hasta el muro"
	if Vector2i(0, 3) in j or Vector2i(0, 2) in j:
		return "la torre pisa o atraviesa el muro"
	return "bien"


func prueba_el_rio_se_salta_con_el_caballo() -> String:
	var t: TableroEstado = Montajes.inicio()
	t.colocar(Vector2i(3, 5), "caballo", B)
	t.terreno[Vector2i(3, 4)] = "agua"
	t.terreno[Vector2i(4, 3)] = "agua"
	var j: Array[Vector2i] = Movimientos.pseudo(t, Vector2i(3, 5))
	if Vector2i(4, 3) in j:
		return "el caballo cae al agua"
	return "bien" if Vector2i(2, 3) in j else "el caballo no salta por encima del agua"


func prueba_el_pantano_envenena() -> String:
	var c: Combate = _combate({})
	c.tablero.colocar(Vector2i(0, 6), "torre", B)
	c.tablero.colocar(Vector2i(7, 6), "torre", B)
	c.tablero.terreno[Vector2i(0, 3)] = "pantano"
	c.tablero.terreno[Vector2i(3, 6)] = "pantano"
	c.jugar(Vector2i(0, 6), Vector2i(0, 3))
	var t: Pieza = c.tablero.pieza_en(Vector2i(0, 3))
	if t == null or t.veneno != Habilidades.VENENO_RONDAS:
		return "acabar en el pantano no envenena"
	return "bien"


func prueba_el_rey_no_se_envenena() -> String:
	var c: Combate = _combate({})
	var rey: Vector2i = c.tablero.rey_de(B)
	c.tablero.terreno[rey + Vector2i.UP] = "pantano"
	c.jugar(rey, rey + Vector2i.UP)
	return "bien" if c.tablero.pieza_en(rey + Vector2i.UP).veneno == 0 else "el rey se envenena en el pantano"


func prueba_el_templo_cura() -> String:
	var c: Combate = _combate({})
	c.tablero.colocar(Vector2i(0, 6), "torre", B)
	c.tablero.pieza_en(Vector2i(0, 6)).veneno = 3
	c.tablero.pieza_en(Vector2i(0, 6)).congelada = 0
	c.tablero.terreno[Vector2i(0, 4)] = "templo"
	c.jugar(Vector2i(0, 6), Vector2i(0, 4))
	return "bien" if c.tablero.pieza_en(Vector2i(0, 4)).veneno == 0 else "el templo no quita el veneno"


func prueba_la_plaza_de_oro_paga_al_empezar_el_turno() -> String:
	var c: Combate = _combate({})
	c.tablero.colocar(Vector2i(0, 4), "torre", B)
	c.tablero.colocar(Vector2i(1, 4), "peon", B)
	c.tablero.colocar(Vector2i(5, 3), "peon", N)
	for x: int in 8:
		c.tablero.terreno[Vector2i(x, 4)] = "oro"
		c.tablero.terreno[Vector2i(x, 3)] = "oro"
	var blancas: int = int(c.economia.oro[B])
	var negras: int = int(c.economia.oro[N])
	c.terminar_turno()   # empiezan las negras: cobran su peon
	if int(c.economia.oro[N]) - negras < Terreno.ORO_POR_PIEZA:
		return "las negras no cobran la plaza"
	var antes: int = int(c.economia.oro[B])
	c.terminar_turno()   # vuelven las blancas: el ingreso de la ronda mas dos piezas en la plaza
	var cobro: int = int(c.economia.oro[B]) - antes
	var c2: Combate = _combate({})
	var antes2: int = int(c2.economia.oro[B])
	c2.terminar_turno()
	c2.terminar_turno()
	var sin_plaza: int = int(c2.economia.oro[B]) - antes2
	if blancas != antes:
		return "las blancas cobran en el turno rival"
	return "bien" if cobro - sin_plaza == 2 * Terreno.ORO_POR_PIEZA else "la plaza da %d" % (cobro - sin_plaza)


func prueba_la_ia_va_al_oro_y_huye_del_pantano() -> String:
	var t: TableroEstado = Montajes.inicio()
	t.colocar(Vector2i(3, 3), "torre", N)
	t.terreno[Vector2i(3, 4)] = "oro"
	t.terreno[Vector2i(4, 3)] = "pantano"
	var oro: float = Terreno.valor_ia(t, Vector2i(3, 3), Vector2i(3, 4), 5.0)
	var pantano: float = Terreno.valor_ia(t, Vector2i(3, 3), Vector2i(4, 3), 5.0)
	return "bien" if oro > 0.0 and pantano < 0.0 else "oro %.1f, pantano %.1f" % [oro, pantano]


func prueba_que_campo_hay_en_cada_casilla() -> String:
	var t: TableroEstado = Montajes.inicio()
	t.terreno[Vector2i(3, 3)] = "agua"
	t.terreno[Vector2i(0, 4)] = "templo"
	var casos := {Vector2i(3, 3): "rio", Vector2i(4, 3): "rio", Vector2i(0, 4): "templo", Vector2i(6, 6): ""}
	for c: Vector2i in casos:
		if Terreno.de_casilla(t, c) != casos[c]:
			return "en %s sale '%s'" % [c, Terreno.de_casilla(t, c)]
	return "bien"


func prueba_el_hielo_hace_resbalar() -> String:
	var c: Combate = _combate({})
	c.tablero.colocar(Vector2i(0, 6), "torre", B)
	for y: int in [2, 3, 4]:
		c.tablero.terreno[Vector2i(0, y)] = "hielo"
	c.jugar(Vector2i(0, 6), Vector2i(0, 4))
	if c.tablero.pieza_en(Vector2i(0, 1)) == null:
		return "la torre no resbala hasta salir del hielo"
	return "bien" if c.tablero.pieza_en(Vector2i(0, 4)) == null else "la torre se queda donde llego"


func prueba_el_hielo_para_contra_una_pieza() -> String:
	var c: Combate = _combate({})
	c.tablero.colocar(Vector2i(0, 6), "torre", B)
	c.tablero.colocar(Vector2i(0, 2), "peon", N)
	for y: int in [2, 3, 4]:
		c.tablero.terreno[Vector2i(0, y)] = "hielo"
	c.jugar(Vector2i(0, 6), Vector2i(0, 4))
	return "bien" if c.tablero.pieza_en(Vector2i(0, 3)) != null else "no para delante del peon"


func prueba_el_portal_lleva_al_gemelo() -> String:
	var c: Combate = _combate({})
	var t: TableroEstado = c.tablero
	t.colocar(Vector2i(1, 6), "caballo", B)
	for par: Array in [[Vector2i(2, 4), Vector2i(5, 3)]]:
		t.terreno[par[0]] = "portal"
		t.terreno[par[1]] = "portal"
		t.portales[par[0]] = par[1]
		t.portales[par[1]] = par[0]
	c.jugar(Vector2i(1, 6), Vector2i(2, 4))
	return "bien" if t.pieza_en(Vector2i(5, 3)) != null and t.pieza_en(Vector2i(2, 4)) == null else "el caballo no cruza el portal"


func prueba_la_linea_sigue_por_el_portal() -> String:
	var t: TableroEstado = Montajes.inicio()
	t.colocar(Vector2i(0, 5), "torre", B)
	t.terreno[Vector2i(2, 5)] = "portal"
	t.terreno[Vector2i(5, 2)] = "portal"
	t.portales[Vector2i(2, 5)] = Vector2i(5, 2)
	t.portales[Vector2i(5, 2)] = Vector2i(2, 5)
	var j: Array[Vector2i] = Movimientos.pseudo(t, Vector2i(0, 5))
	if not Vector2i(6, 2) in j or not Vector2i(7, 2) in j:
		return "la torre no sigue desde el gemelo: %s" % [j]
	return "bien" if not Vector2i(3, 5) in j else "la torre pasa de largo el portal"


# Con una rival en el gemelo se la come alli; con una propia, la linea acaba
# en el portal (no pasa de largo).
func prueba_el_gemelo_ocupado_corta_la_linea() -> String:
	var t: TableroEstado = Montajes.inicio()
	t.colocar(Vector2i(0, 5), "torre", B)
	t.terreno[Vector2i(2, 5)] = "portal"
	t.terreno[Vector2i(5, 3)] = "portal"
	t.portales[Vector2i(2, 5)] = Vector2i(5, 3)
	t.portales[Vector2i(5, 3)] = Vector2i(2, 5)
	t.colocar(Vector2i(5, 3), "caballo", N)
	var j: Array[Vector2i] = Movimientos.pseudo(t, Vector2i(0, 5))
	if not Vector2i(5, 3) in j or Vector2i(6, 3) in j or Vector2i(3, 5) in j:
		return "con una rival en el gemelo la torre va a %s" % [j]
	t.quitar(Vector2i(5, 3))
	t.colocar(Vector2i(5, 3), "caballo", B)
	j = Movimientos.pseudo(t, Vector2i(0, 5))
	return "bien" if Vector2i(2, 5) in j and not Vector2i(3, 5) in j and not Vector2i(5, 3) in j else "con una propia en el gemelo la torre va a %s" % [j]


# La vista sabe por que portal entra una jugada en linea (y que las demas
# no cruzan ninguno).
func prueba_se_sabe_que_portal_cruza_la_jugada() -> String:
	var t: TableroEstado = Montajes.inicio()
	t.colocar(Vector2i(0, 5), "torre", B)
	t.terreno[Vector2i(2, 5)] = "portal"
	t.terreno[Vector2i(5, 2)] = "portal"
	t.portales[Vector2i(2, 5)] = Vector2i(5, 2)
	t.portales[Vector2i(5, 2)] = Vector2i(2, 5)
	if Movimientos.portal_cruzado(t, Vector2i(0, 5), Vector2i(7, 2)) != Vector2i(2, 5):
		return "no ve que la torre entra por (2, 5)"
	if Movimientos.portal_cruzado(t, Vector2i(0, 5), Vector2i(2, 5)) != Vector2i(-1, -1):
		return "acabar en el portal no es cruzarlo"
	return "bien" if Movimientos.portal_cruzado(t, Vector2i(0, 5), Vector2i(0, 4)) == Vector2i(-1, -1) else "ve un portal en una jugada recta"


func prueba_el_volcan_avisa_y_arde() -> String:
	var c: Combate = _combate({})
	var t: TableroEstado = c.tablero
	t.zona_volcan = [[Vector2i(3, 3), Vector2i(4, 4)]]
	t.colocar(Vector2i(3, 3), "torre", N)
	t.colocar(Vector2i(4, 4), "torre", B)
	while t.calientes.is_empty() and c.turno.numero < 10:
		c.terminar_turno()
	if c.turno.numero != Terreno.VOLCAN_CADA or t.calientes.size() != 2:
		return "avisa en la ronda %d de %s" % [c.turno.numero, t.calientes]
	c.terminar_turno()
	if t.pieza_en(Vector2i(3, 3)) == null:
		return "arde antes de tiempo"
	c.terminar_turno()
	if t.pieza_en(Vector2i(3, 3)) != null or t.pieza_en(Vector2i(4, 4)) != null:
		return "no arde lo avisado"
	return "bien" if t.calientes.is_empty() else "las casillas siguen calientes"


func prueba_el_volcan_no_quema_reyes() -> String:
	var c: Combate = _combate({})
	var t: TableroEstado = c.tablero
	var rey: Vector2i = t.rey_de(N)
	t.calientes = [rey]
	t.zona_volcan = [[rey, rey]]
	c.terminar_turno()
	c.terminar_turno()
	return "bien" if t.rey_de(N) == rey else "el volcan quema al rey"


func prueba_la_niebla_tapa_lo_lejano() -> String:
	var t: TableroEstado = Montajes.campo({"terreno": "niebla", "variante": 0})
	t.colocar(Vector2i(3, 6), "torre", B)
	t.colocar(Vector2i(0, 2), "caballo", N)      # lejos
	t.colocar(Vector2i(4, 5), "peon", N)         # al lado de la torre
	t.colocar(Vector2i(3, 1), "alfil", N)        # la torre se lo puede comer
	var ve: Dictionary = Terreno.visibles(t, B)
	if ve.has(Vector2i(0, 2)):
		return "se ve el caballo lejano"
	if not ve.has(Vector2i(4, 5)) or not ve.has(Vector2i(3, 1)):
		return "no se ve lo de al lado o lo que puedes comer"
	var v: TableroEstado = Terreno.vista(t, B)
	return "bien" if not v.hay_pieza(Vector2i(0, 2)) and v.hay_pieza(t.rey_de(N)) else "la vista de la IA no quita lo tapado"


func prueba_la_niebla_esconde_las_rivales() -> String:
	var esc: Node = ESCENA.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var t: TableroEstado = Montajes.campo({"terreno": "niebla", "variante": 0})
	t.colocar(Vector2i(0, 2), "caballo", N)
	esc.call("nueva_partida", t)
	var tab: TableroVista = esc.get_node("Tablero")
	var ok: bool = tab.oculta(Vector2i(0, 2)) and not tab.sprite_en(Vector2i(0, 2)).visible \
		and tab.sprite_en(tab.combate.tablero.rey_de(B)).visible
	esc.free()
	return "bien" if ok else "la niebla no esconde el caballo rival"


# ------------------------------------------------------------ run y escena

func prueba_la_run_empieza_en_llanura_y_luego_sortea() -> String:
	var r := EstadoRun.nueva("estandar", 11)
	for o: Dictionary in r.opciones():
		if o.get("terreno") != Terreno.LLANURA or int(o.get("lado", 0)) != 8 or o.get("forma") != Forma.CUADRADO:
			return "el primer combate va en %s" % o
	var campos: Dictionary = {}
	for i: int in 40:
		r.victorias = EstadoRun.COMBATES_LLANOS
		r.ofertas = []
		for o: Dictionary in r.opciones():
			if not o.has("terreno") or not Forma.valida(String(o["forma"]), int(o["lado"])):
				return "un rival sale sin campo: %s" % o
			campos[o["terreno"]] = true
	return "bien" if campos.size() >= 4 else "despues solo salen %s" % campos.keys()


func prueba_los_tableros_grandes_caben_en_el_marco() -> String:
	var esc: Node = ESCENA.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	esc.call("nueva_partida", Montajes.campo({"lado": 10, "forma": "estrecho"}))
	var tab: TableroVista = esc.get_node("Tablero")
	var marco: MarcoTablero = esc.get("marco")
	var casillas := Rect2(tab.position, tab.tamano() * tab.scale)
	var ok: bool = Disposicion.TABLERO.encloses(casillas) and casillas.size.y == Disposicion.TABLERO.size.y \
		and marco.casillas == casillas
	esc.free()
	return "bien" if ok else "el tablero de 8x10 va en %s" % casillas


func prueba_la_partida_libre_elige_el_campo() -> String:
	var antes: Dictionary = CombateEscena.campo_libre.duplicate()
	var esc: Node = ESCENA.instantiate()
	esc.set("rival_al_azar", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var terreno: OptionButton = esc.get("elige_terreno")
	var tablero: OptionButton = esc.get("elige_tablero")
	var msg: String = "bien"
	if terreno == null or tablero == null:
		msg = "no salen los desplegables del campo"
	else:
		for i: int in terreno.item_count:
			if terreno.get_item_metadata(i) == "rio":
				terreno.select(i)
				terreno.item_selected.emit(i)
		for i: int in tablero.item_count:
			if tablero.get_item_metadata(i) == {"lado": 9, "forma": "octogono"}:
				tablero.select(i)
				tablero.item_selected.emit(i)
		var t: TableroEstado = (esc.get("combate") as Combate).tablero
		if t.ancho != 9 or t.huecos.is_empty() or not "agua" in t.terreno.values():
			msg = "la partida no cambia de campo (%dx%d, %s)" % [t.ancho, t.alto, t.terreno.values()]
	esc.free()
	CombateEscena.campo_libre = antes
	return msg
