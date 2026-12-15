extends RefCounted

# Cartas, tanda 1 (fase 6d1): el inventario, los sobres y cada efecto.

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _tablero() -> TableroEstado:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(4, 0), "rey", N)
	return t


func _combate(t: TableroEstado = null) -> Combate:
	var c := Combate.new(t if t != null else _tablero())
	c.azar.seed = 3
	c.tienda = Tienda.new(3)
	c.empezar()
	return c


# Da la carta, la usa y devuelve si se ha usado.
func _usar(c: Combate, id: String, objetivo: Vector2i = Vector2i(-1, -1)) -> bool:
	c.economia.guardar_carta(c.turno.bando, id)
	return c.usar_carta(c.economia.cartas[c.turno.bando].size() - 1, objetivo)


func _cuenta(t: TableroEstado, bando: String, tipo: String) -> int:
	var n: int = 0
	for casilla: Vector2i in t.casillas_de(bando):
		if t.pieza_en(casilla).tipo == tipo:
			n += 1
	return n


func prueba_todas_las_implementadas_existen() -> String:
	for id: String in Cartas.IMPLEMENTADAS:
		if Catalogo.carta(id) == null:
			return "no hay datos de %s" % id
	return "bien"


func prueba_los_sobres_solo_traen_cartas_que_funcionan() -> String:
	var dado := RandomNumberGenerator.new()
	dado.seed = 11
	for id: String in Catalogo.todos("sobres"):
		for i: int in 20:
			var cartas: Array[String] = Tienda.abrir(id, dado)
			if cartas.size() != Catalogo.sobre(id).num_cartas:
				return "el sobre %s trae %d cartas" % [id, cartas.size()]
			for carta: String in cartas:
				if not carta in Cartas.IMPLEMENTADAS:
					return "el sobre %s trae %s, que no funciona" % [id, carta]
	return "bien"


# Cuanto mejor lo que garantiza, mas caro.
func prueba_precio_de_los_sobres() -> String:
	var precios: Dictionary = {"starter_pack": 10, "stargazer": 35, "gold_pack": 40, "blessed_ascencion": 70, "crown_of_legends": 120}
	for id: String in precios:
		if Catalogo.sobre(id).precio != int(precios[id]):
			return "el sobre %s cuesta %d y no %d" % [id, Catalogo.sobre(id).precio, precios[id]]
	return "bien"


func prueba_garantia_del_sobre() -> String:
	var dado := RandomNumberGenerator.new()
	dado.seed = 5
	for i: int in 30:
		var primera: String = Tienda.abrir("blessed_ascencion", dado)[0]
		if Rareza.indice(Catalogo.carta(primera).rareza) < Rareza.indice(Rareza.EPICA):
			return "blessed trae %s de primera" % primera
	return "bien"


func prueba_comprar_sobre_llena_el_inventario_y_lo_que_sobra_va_a_la_bandeja() -> String:
	var c := _combate()
	var eco: Economia = c.economia
	eco.oro[B] = 100
	for i: int in Economia.HUECOS_CARTAS - 1:
		eco.guardar_carta(B, "tesoro_real")
	c.tienda.sobres[0] = "stargazer"   # 3 cartas, solo cabe 1
	var cartas: Array[String] = c.comprar_sobre(0)
	if cartas.size() != 3 or eco.cartas[B].size() != Economia.HUECOS_CARTAS:
		return "cartas %d, inventario %d" % [cartas.size(), eco.cartas[B].size()]
	if eco.bandeja[B] != [cartas[1], cartas[2]]:
		return "bandeja %s" % [eco.bandeja[B]]
	# con la bandeja llena no se abre otro
	c.tienda.sobres[1] = "starter_pack"
	if not c.comprar_sobre(1).is_empty():
		return "abre otro con la bandeja llena"
	# se vende todo de golpe y ya se puede
	var oro: int = int(eco.oro[B])
	var valor: int = eco.valor_bandeja(B)
	eco.vender_bandeja(B)
	if int(eco.oro[B]) != oro + valor or not eco.bandeja[B].is_empty():
		return "vender la bandeja da %d, no %d" % [int(eco.oro[B]) - oro, valor]
	return "bien" if not c.comprar_sobre(1).is_empty() else "vacia, no deja comprar"


func prueba_de_la_bandeja_se_guarda_con_sitio() -> String:
	var c := _combate()
	var eco: Economia = c.economia
	for i: int in Economia.HUECOS_CARTAS:
		eco.guardar_carta(B, "tesoro_real")
	eco.guardar_o_apartar(B, "cura")
	if eco.sacar_de_bandeja(B, 0):
		return "sale sin sitio"
	eco.vender_carta(B, 0)
	return "bien" if eco.sacar_de_bandeja(B, 0) and eco.cartas[B].has("cura") and eco.bandeja[B].is_empty() else "no sale con sitio"


func prueba_limite_de_dos_por_turno() -> String:
	var c := _combate()
	if not (_usar(c, "moneda_antigua") and _usar(c, "moneda_antigua")):
		return "no se usan las dos primeras"
	if _usar(c, "moneda_antigua"):
		return "se usa una tercera"
	return "bien" if c.economia.cartas[B].size() == 1 else "la tercera no se ha quedado"


func prueba_vender_carta() -> String:
	var c := _combate()
	c.economia.guardar_carta(B, "super_turno")   # legendaria: 50
	var oro: int = int(c.economia.oro[B])
	c.economia.vender_carta(B, 0)
	return "bien" if int(c.economia.oro[B]) == oro + 50 and c.economia.cartas[B].is_empty() else "venta mal"


func prueba_oro() -> String:
	var c := _combate()
	var oro: int = int(c.economia.oro[B])
	_usar(c, "tesoro_real")
	if int(c.economia.oro[B]) != oro + 30:
		return "tesoro real da %d" % (int(c.economia.oro[B]) - oro)
	oro = int(c.economia.oro[B])
	_usar(c, "moneda_antigua")
	var n: int = int(c.economia.oro[B]) - oro
	return "bien" if n >= 7 and n <= 14 else "moneda antigua da %d" % n


func prueba_super_turno_y_cara_o_cruz() -> String:
	var c := _combate()
	_usar(c, "super_turno")
	if c.turno.extras != 2:
		return "super turno da %d extras" % c.turno.extras
	# cara o cruz: hasta que salga cruz, que acaba el turno
	for i: int in 20:
		var c2 := _combate()
		c2.azar.seed = i
		_usar(c2, "cara_o_cruz")
		if c2.turno.bando == N:
			return "bien"
		if c2.turno.extras != 2:
			return "cara da %d extras" % c2.turno.extras
	return "nunca sale cruz"


func prueba_hermandad_y_peloton() -> String:
	var c := _combate()
	_usar(c, "hermandad")
	if _cuenta(c.tablero, B, "asesino") != 2:
		return "hermandad pone %d asesinos" % _cuenta(c.tablero, B, "asesino")
	_usar(c, "peloton_peon")
	var fila: int = 0
	for casilla: Vector2i in c.tablero.casillas_de(B):
		if c.tablero.pieza_en(casilla).tipo == "peon":
			fila += 1 if casilla.y == 6 else 0
	if fila != 3:
		return "el peloton pone %d peones en la fila de salida" % fila
	for casilla: Vector2i in c.tablero.casillas_de(B):
		if not c.tablero.pieza_en(casilla).es_rey() and not c.jugadas(casilla).is_empty():
			return "lo que aparece se mueve ese turno"
	return "bien"


func prueba_refuerzos_de_elite_son_raras_o_mejores() -> String:
	var c := _combate()
	_usar(c, "refuerzos_de_elite")
	var n: int = 0
	for casilla: Vector2i in c.tablero.casillas_de(B):
		var p: Pieza = c.tablero.pieza_en(casilla)
		if p.es_rey():
			continue
		n += 1
		if Catalogo.pieza(p.tipo).rareza == Rareza.COMUN:
			return "sale una comun: %s" % p.tipo
	return "bien" if n == 2 else "salen %d" % n


func prueba_cura() -> String:
	var t := _tablero()
	var p: Pieza = t.colocar(Vector2i(2, 6), "torre", B)
	p.veneno = 3
	p.congelada = 2
	var c := _combate(t)
	if not Cartas.objetivos(c, B, "cura").has(Vector2i(2, 6)):
		return "la torre no sale como objetivo"
	_usar(c, "cura", Vector2i(2, 6))
	return "bien" if p.veneno == 0 and p.congelada == 0 else "sigue con veneno %d hielo %d" % [p.veneno, p.congelada]


func prueba_carta_con_objetivo_malo_no_se_gasta() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 6), "torre", B)
	var c := _combate(t)
	if _usar(c, "cura", Vector2i(2, 6)):
		return "cura una pieza sana"
	return "bien" if c.economia.cartas[B].size() == 1 and c.cartas_usadas == 0 else "se ha gastado"


func prueba_trampa_y_congelacion() -> String:
	var t := _tablero()
	var a: Pieza = t.colocar(Vector2i(2, 2), "torre", N)
	var b: Pieza = t.colocar(Vector2i(6, 2), "alfil", N)
	var c := _combate(t)
	_usar(c, "casilla_trampa", Vector2i(2, 2))
	_usar(c, "congelacion_absoluta", Vector2i(6, 2))
	if a.veneno != Cartas.TRAMPA_RONDAS or b.congelada != 1:
		return "veneno %d hielo %d" % [a.veneno, b.congelada]
	c.terminar_turno()
	return "bien" if c.jugadas(Vector2i(6, 2)).is_empty() else "la congelada se mueve en su turno"


func prueba_marea_roja_y_contagio() -> String:
	var t := _tablero()
	var a: Pieza = t.colocar(Vector2i(2, 2), "torre", N)
	var b: Pieza = t.colocar(Vector2i(3, 2), "alfil", N)
	var lejos: Pieza = t.colocar(Vector2i(7, 4), "caballo", N)
	a.veneno = 4
	var c := _combate(t)
	_usar(c, "contagio")
	if b.veneno <= 0 or lejos.veneno != 0:
		return "contagio: vecino %d, lejos %d" % [b.veneno, lejos.veneno]
	_usar(c, "marea_roja")
	return "bien" if lejos.sangra and lejos.veneno > 0 else "marea roja no hace sangrar"


func prueba_caballos_de_carta() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 7), "caballo", B)
	t.colocar(Vector2i(6, 7), "caballo", B)
	var c := _combate(t)
	_usar(c, "caballo_guerrero", Vector2i(1, 7))
	_usar(c, "mejora_de_caballo", Vector2i(6, 7))
	if t.pieza_en(Vector2i(1, 7)).tipo != "caballo_guerrero":
		return "no es guerrero"
	return "bien" if t.pieza_en(Vector2i(6, 7)).tipo in Reyes.CABALLOS_EVOLUCIONADOS else "la mejora no evoluciona"


func prueba_caballo_guerrero_y_arquero_matan() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 5), "caballo_guerrero", B)
	t.colocar(Vector2i(3, 4), "torre", N)
	t.colocar(Vector2i(6, 5), "caballo_arquero", B)
	t.colocar(Vector2i(6, 3), "alfil", N)
	var c := _combate(t)
	if c.acciones(Vector2i(2, 5)).get(Vector2i(3, 4), "") != Reyes.GOLPE:
		return "el guerrero no golpea"
	if c.acciones(Vector2i(6, 5)).get(Vector2i(6, 3), "") != Reyes.DISPARO:
		return "el arquero no dispara"
	c.hacer_accion(Vector2i(2, 5), Vector2i(3, 4))
	return "bien" if t.pieza_en(Vector2i(3, 4)) == null and t.pieza_en(Vector2i(2, 5)) != null else "el golpe no mata"


func prueba_promocion_exclusiva() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 1), "peon", B)
	var c := _combate(t)
	_usar(c, "promocion_exclusiva")
	c.turno.infanteria_libre = true
	c.jugar(Vector2i(1, 1), Vector2i(1, 0))
	return "bien" if t.pieza_en(Vector2i(1, 0)).tipo == "arconte" else "corona en %s" % t.pieza_en(Vector2i(1, 0)).tipo


func prueba_retirada() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 6), "torre", B)
	var c := _combate(t)
	_usar(c, "retirada", Vector2i(2, 6))
	return "bien" if t.pieza_en(Vector2i(2, 6)) == null and c.economia.items(B) == ["torre"] else "no vuelve al inventario"


func prueba_tiron_de_cadena() -> String:
	var t := _tablero()
	var g: Pieza = t.colocar(Vector2i(2, 6), "grillete", B)
	g.presa = t.colocar(Vector2i(2, 2), "torre", N)
	var c := _combate(t)
	_usar(c, "tiron_de_cadena", Vector2i(2, 6))
	return "bien" if t.pieza_en(Vector2i(2, 2)) == null else "la presa sigue viva"


func prueba_marcha_forzada() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 5), "peon", B)
	t.colocar(Vector2i(2, 6), "peon", B)   # detras: avanza porque el de delante deja sitio
	t.colocar(Vector2i(5, 6), "peon", B)
	t.colocar(Vector2i(5, 5), "torre", N)  # tapado
	var c := _combate(t)
	_usar(c, "marcha_forzada")
	var ok: bool = t.pieza_en(Vector2i(2, 4)) != null and t.pieza_en(Vector2i(2, 5)) != null and t.pieza_en(Vector2i(5, 6)) != null
	return "bien" if ok else "los peones no avanzan bien"


func prueba_pulso_telurico() -> String:
	var t := _tablero()
	var v: Pieza = t.colocar(Vector2i(4, 1), "torre", N)
	var c := _combate(t)
	_usar(c, "pulso_telurico")
	return "bien" if t.pieza_en(Vector2i(4, 2)) == v else "no aparta la torre"


func prueba_carga_de_caballeria() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 7), "caballo", B)
	var c := _combate(t)
	_usar(c, "carga_de_caballeria")
	return "bien" if c.turno.extras_caballo == 1 else "extras de caballo %d" % c.turno.extras_caballo


func prueba_fortuna_abre_un_sobre() -> String:
	var c := _combate()
	_usar(c, "fortuna")
	return "bien" if c.economia.cartas[B].size() >= 2 else "solo hay %d cartas" % c.economia.cartas[B].size()


func prueba_evolucion() -> String:
	var t := _tablero()
	var p: Pieza = t.colocar(Vector2i(2, 6), "alfil", B)
	var c := _combate(t)
	_usar(c, "evolucion")
	return "bien" if p.tipo == "emperador" else "el alfil es %s" % p.tipo
