extends RefCounted

# Movimiento de las piezas especiales (fase 6a). Tablero vacio de 8x8 con
# los dos reyes lejos, salvo que la prueba diga otra cosa.

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _tablero() -> TableroEstado:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(7, 0), "rey", N)
	return t


func _iguales(a: Array[Vector2i], b: Array) -> bool:
	if a.size() != b.size():
		return false
	for c: Vector2i in b:
		if not c in a:
			return false
	return true


func _mal(que: String, movs: Array[Vector2i]) -> String:
	movs.sort()
	return "%s: %s" % [que, movs]


func prueba_todas_tienen_datos_y_sprite() -> String:
	for tipo: String in Movimientos.TIPOS:
		if tipo == "rey":
			continue
		if Catalogo.pieza(tipo) == null:
			return "%s no esta en datos/piezas" % tipo
		for b: String in [B, N]:
			if not ResourceLoader.exists("res://assets/arte/piezas/%s_%s.png" % [tipo, b]):
				return "falta el sprite de %s %s" % [tipo, b]
	return "bien"


func prueba_todas_se_mueven() -> String:
	# En el centro de un tablero vacio todas tienen alguna jugada (menos el
	# grillete, que solo anda por su cadena: prueba_habilidades).
	for tipo: String in Movimientos.TIPOS:
		if tipo == "rey" or tipo == "grillete":
			continue
		var t := _tablero()
		t.colocar(Vector2i(3, 4), tipo, B)
		if Movimientos.legales(t, Vector2i(3, 4)).is_empty():
			return "%s no tiene ninguna jugada" % tipo
	return "bien"


func prueba_asesino() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "asesino", B)
	t.colocar(Vector2i(3, 3), "torre", N)    # delante: se come
	t.colocar(Vector2i(3, 5), "torre", N)    # detras: se come
	t.colocar(Vector2i(4, 3), "torre", N)    # en diagonal: NO se come
	var m: Array[Vector2i] = Movimientos.legales(t, Vector2i(3, 4))
	var ok: bool = _iguales(m, [Vector2i(3, 3), Vector2i(3, 5), Vector2i(2, 3), Vector2i(2, 5), Vector2i(4, 5)])
	if not ok:
		return _mal("asesino", m)
	t.quitar(Vector2i(3, 3))
	return "bien" if Movimientos.ataca(t, Vector2i(3, 4), Vector2i(3, 3)) else "el asesino no amenaza la casilla de delante vacia"


func prueba_peon_chino_come_saltando() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "peon_chino", B)
	t.colocar(Vector2i(4, 3), "caballo", N)
	t.colocar(Vector2i(2, 3), "caballo", N)
	t.colocar(Vector2i(1, 2), "torre", N)    # tapa el aterrizaje de la izquierda
	var c := Combate.new(t)
	var m: Array[Vector2i] = c.jugadas(Vector2i(3, 4))
	if not Vector2i(5, 2) in m or Vector2i(1, 2) in m or Vector2i(4, 3) in m:
		return _mal("peon chino", m)
	c.jugar(Vector2i(3, 4), Vector2i(5, 2))
	if t.pieza_en(Vector2i(4, 3)) != null:
		return "el caballo saltado sigue en el tablero"
	var p: Pieza = t.pieza_en(Vector2i(5, 2))
	return "bien" if p != null and p.tipo == "peon_chino" else "el peon chino no ha aterrizado"


func prueba_peon_chino_da_jaque() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 4), "rey", B)
	t.colocar(Vector2i(3, 3), "peon_chino", N)
	t.colocar(Vector2i(7, 0), "rey", N)
	if not Movimientos.en_jaque(t, B):
		return "no ve el jaque con el aterrizaje libre"
	t.colocar(Vector2i(5, 5), "peon", B)
	return "bien" if not Movimientos.en_jaque(t, B) else "da jaque con el aterrizaje tapado"


func prueba_abanderado_no_come_ni_amenaza() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "abanderado", B)
	t.colocar(Vector2i(3, 3), "torre", N)
	var m: Array[Vector2i] = Movimientos.legales(t, Vector2i(3, 4))
	if Vector2i(3, 3) in m or m.size() != 7:
		return _mal("abanderado", m)
	return "bien" if not Movimientos.ataca(t, Vector2i(3, 4), Vector2i(3, 3)) else "el abanderado amenaza"


func prueba_lobo_y_su_manada() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "lobo", B)
	var uno: int = Movimientos.legales(t, Vector2i(3, 4)).size()
	t.colocar(Vector2i(6, 6), "lobo", B)
	var dos: int = Movimientos.legales(t, Vector2i(3, 4)).size()
	t.colocar(Vector2i(6, 1), "lobo", B)
	t.colocar(Vector2i(1, 1), "lobo", B)
	var cuatro: int = Movimientos.legales(t, Vector2i(3, 4)).size()
	return "bien" if [uno, dos, cuatro] == [4, 8, 12] else "solo, 2 y 4 lobos: %s" % [[uno, dos, cuatro]]


func prueba_baby_alfil_llega_a_dos() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "baby_alfil", B)
	var m: Array[Vector2i] = Movimientos.legales(t, Vector2i(3, 4))
	return "bien" if m.size() == 8 and not Vector2i(0, 1) in m else _mal("baby alfil", m)


func prueba_torre_ornamentada() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "torre_ornamentada", B)
	var m: Array[Vector2i] = Movimientos.legales(t, Vector2i(3, 4))
	# delante hasta el fondo (4), atras 2, a cada lado 2
	return "bien" if m.size() == 10 and Vector2i(3, 0) in m and not Vector2i(3, 7) in m else _mal("torre ornamentada", m)


func prueba_pegaso_vuela_por_encima() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "pegaso", B)
	t.colocar(Vector2i(3, 3), "peon", B)
	var m: Array[Vector2i] = Movimientos.legales(t, Vector2i(3, 4))
	return "bien" if Vector2i(3, 2) in m and m.size() == 12 else _mal("pegaso", m)


func prueba_arana_salta_en_diagonal() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "arana", B)
	t.colocar(Vector2i(4, 3), "peon", B)
	var m: Array[Vector2i] = Movimientos.legales(t, Vector2i(3, 4))
	return "bien" if Vector2i(5, 2) in m and m.size() == 11 else _mal("arana", m)


func prueba_arconte_no_salta() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "arconte", B)
	# tapa los dos caminos de la L hacia (4, 2): (3,3)-(3,2) y (4,4)-(4,3)
	t.colocar(Vector2i(3, 3), "peon", B)
	t.colocar(Vector2i(4, 4), "peon", B)
	var m: Array[Vector2i] = Movimientos.legales(t, Vector2i(3, 4))
	if Vector2i(4, 2) in m:
		return "el arconte salta como un caballo"
	return "bien" if Vector2i(1, 3) in m else _mal("arconte (la L libre falta)", m)


func prueba_rosa_gira_a_las_vecinas() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "rosa_de_los_vientos", B)
	t.colocar(Vector2i(4, 4), "torre", B)
	var m: Array[Vector2i] = Movimientos.legales(t, Vector2i(4, 4))
	if Vector2i(4, 0) in m or not Vector2i(7, 1) in m:
		return _mal("torre junto a la rosa (tendria que ir en diagonal)", m)
	t.colocar(Vector2i(6, 2), "torre", N)
	return "bien" if Movimientos.ataca(t, Vector2i(6, 2), Vector2i(7, 1)) == false else "la torre lejos de la rosa se ha girado"


func prueba_la_ficha_ensena_la_pieza_girada() -> String:
	var recta: Array = FichaCombate.patron("torre")
	var girada: Array = FichaCombate.patron("torre", null, true)
	if not Vector2i(3, 0) in recta[0] or Vector2i(3, 0) in girada[0] or not Vector2i(0, 0) in girada[0]:
		return "la ficha de una torre girada no va en diagonal"
	var peon: Array = FichaCombate.patron("peon", null, true)
	return "bien" if peon[1] == [Vector2i(3, 2)] else "el peon girado no come de frente en la ficha"


func prueba_el_tablero_marca_lo_que_gira_la_rosa() -> String:
	var c := Combate.new(_tablero())
	var t: TableroEstado = c.tablero
	var torre: Pieza = t.colocar(Vector2i(4, 4), "torre", B)
	t.colocar(Vector2i(4, 5), "caballo", N)
	var vista := TableroVista.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(vista)
	vista.montar(c)
	vista.rosa._process(0.1)
	var antes: int = vista.rosa.giradas().size()
	t.colocar(Vector2i(3, 4), "rosa_de_los_vientos", N)
	vista.rosa._process(0.1)
	var giradas: Array = vista.rosa.giradas()
	vista.free()
	return "bien" if antes == 0 and giradas == [torre] else "marca %d antes y %d con la rosa (solo gira la torre)" % [antes, giradas.size()]


func prueba_alcance_de_fuente_y_totem() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 3), "fuente", B)
	t.colocar(Vector2i(5, 3), "totem", B)
	t.colocar(Vector2i(4, 3), "caballo", B)
	t.colocar(Vector2i(0, 0), "totem", N)
	var vista := TableroVista.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(vista)
	vista.montar(Combate.new(t))
	var zona := vista.rosa
	zona._process(0.1)
	var comun := Vector2i(4, 3)
	var correcto: bool = zona._fuentes[B].size() == 9 and zona._totems[B].size() == 9 \
			and zona._totems[N].size() == 4 and zona._fuentes[N].is_empty() \
			and zona._fuentes[B].has(comun) and zona._totems[B].has(comun)
	t.quitar(Vector2i(5, 3))
	t.bloquear(Vector2i(2, 2))
	t.terreno[Vector2i(2, 3)] = "muro"
	t.huecos[Vector2i(2, 4)] = true
	zona._process(0.1)
	var actualizado: bool = zona._totems[B].is_empty() and zona._fuentes[B].size() == 6 \
			and zona._fuentes[B].has(comun)
	vista.free()
	return "bien" if correcto and actualizado else "alcance incorrecto al solapar o retirar objetos"


func prueba_la_niebla_oculta_los_objetos_y_sus_auras() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 2), "totem", N)
	t.colocar(Vector2i(5, 2), "fuente", N)
	t.niebla[Vector2i(3, 2)] = true
	t.niebla[Vector2i(4, 2)] = true
	var vista := TableroVista.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(vista)
	vista.montar(Combate.new(t))
	vista.rosa._process(0.1)
	var oculto: bool = vista.rosa._totems[N].is_empty() and vista.rosa._fuentes[N].size() == 8 \
			and not vista.rosa._fuentes[N].has(Vector2i(4, 2))
	vista.free()
	return "bien" if oculto else "la zona de un objeto revela casillas tapadas"


func prueba_caballos_evolucionados() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "caballo_torre", B)
	var m: Array[Vector2i] = Movimientos.legales(t, Vector2i(3, 4))
	return "bien" if m.size() == 8 + 14 else _mal("caballo torre", m)


func prueba_la_tienda_ya_ofrece_especiales() -> String:
	for r: String in [Rareza.COMUN, Rareza.RARA, Rareza.EPICA, Rareza.LEGENDARIA]:
		var o: Array[String] = Tienda.ofertables(r)
		if "rey" in o:
			return "la tienda ofrece reyes"
	var comunes: Array[String] = Tienda.ofertables(Rareza.COMUN)
	return "bien" if "asesino" in comunes and "lobo" in comunes else "comunes: %s" % [comunes]
