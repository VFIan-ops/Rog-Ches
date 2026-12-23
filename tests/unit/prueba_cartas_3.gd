extends RefCounted

# Cartas, tanda 3 (fase 6d3): las de dos objetivos, los objetos (totem,
# fuente), bombas, Mal de Ojo y las reglas que duran.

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
	c.economia.ingreso[B] = 0
	c.economia.ingreso[N] = 0
	return c


func _usar(c: Combate, id: String, objetivo: Vector2i = Vector2i(-1, -1), objetivo2: Vector2i = Vector2i(-1, -1)) -> bool:
	c.economia.guardar_carta(c.turno.bando, id)
	return c.usar_carta(c.economia.cartas[c.turno.bando].size() - 1, objetivo, objetivo2)


func _vuelta(c: Combate) -> void:
	c.terminar_turno()
	if c.turno.bando == N:
		c.terminar_turno()


func prueba_todas_las_cartas_funcionan() -> String:
	for id: String in Catalogo.todos("cartas"):
		if not id in Cartas.IMPLEMENTADAS:
			return "falta %s" % id
	return "bien"


func prueba_duelo_muere_una() -> String:
	for semilla: int in 6:
		var t := _tablero()
		t.colocar(Vector2i(2, 5), "torre", B)
		t.colocar(Vector2i(3, 4), "alfil", N)
		var c := _combate(t)
		c.azar.seed = semilla
		if not _usar(c, "duelo", Vector2i(2, 5), Vector2i(3, 4)):
			return "no se usa"
		var vivas: int = int(t.hay_pieza(Vector2i(2, 5))) + int(t.hay_pieza(Vector2i(3, 4)))
		if vivas != 1:
			return "semilla %d: quedan %d" % [semilla, vivas]
	return "bien"


func prueba_duelo_sin_rival_al_lado_no_se_usa() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 5), "torre", B)
	t.colocar(Vector2i(2, 2), "alfil", N)
	var c := _combate(t)
	c.economia.guardar_carta(B, "duelo")
	return "bien" if c.puede_usar_carta(0) != "" else "se puede usar sin nadie al lado"


func prueba_intercambio_pide_igual_o_mas_rareza() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "peon", B)       # comun
	t.colocar(Vector2i(7, 6), "reina", B)
	t.colocar(Vector2i(2, 2), "torre", N)
	var c := _combate(t)
	c.economia.guardar_carta(B, "intercambio_forzado")
	var segundas: Array[Vector2i] = c.objetivos_carta2(0, Vector2i(2, 2))
	if Vector2i(0, 6) in segundas or not Vector2i(7, 6) in segundas:
		return "segundas %s" % [segundas]
	c.usar_carta(0, Vector2i(2, 2), Vector2i(7, 6))
	return "bien" if t.pieza_en(Vector2i(2, 2)).tipo == "reina" and t.pieza_en(Vector2i(7, 6)).bando == N else "no cambian"


func prueba_sacrificio() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(2, 2), "torre", N)
	t.colocar(Vector2i(5, 2), "reina", N)      # mas rara: no vale
	var c := _combate(t)
	c.economia.guardar_carta(B, "sacrificio_estrategico")
	if Vector2i(5, 2) in c.objetivos_carta2(0, Vector2i(0, 6)):
		return "deja sacrificar por una mas rara"
	c.usar_carta(0, Vector2i(0, 6), Vector2i(2, 2))
	return "bien" if not t.hay_pieza(Vector2i(0, 6)) and not t.hay_pieza(Vector2i(2, 2)) else "no mueren las dos"


func prueba_redireccion_no_deja_en_jaque() -> String:
	var t := _tablero()
	t.colocar(Vector2i(4, 6), "torre", B)      # tapa la torre rival
	t.colocar(Vector2i(0, 6), "alfil", B)
	t.colocar(Vector2i(4, 2), "torre", N)
	var c := _combate(t)
	c.economia.guardar_carta(B, "redireccion_rapida")
	# cambiar torre y alfil dejaria el rey a tiro... no: el alfil tambien tapa
	if not Vector2i(0, 6) in c.objetivos_carta2(0, Vector2i(4, 6)):
		return "no deja cambiar dos que tapan igual"
	t.colocar(Vector2i(1, 5), "caballo", B)
	c.usar_carta(0, Vector2i(4, 6), Vector2i(1, 5))
	return "bien" if t.pieza_en(Vector2i(4, 6)).tipo == "caballo" else "no cambian"


func prueba_ojo_del_vidente() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 2), "reina", N)
	var c := _combate(t)
	_usar(c, "ojo_del_vidente", Vector2i(2, 2), Vector2i(0, 0))
	if t.pieza_en(Vector2i(0, 0)) == null:
		return "no la mueve"
	c.economia.guardar_carta(B, "ojo_del_vidente")
	# no a donde le de jaque a tu rey
	return "bien" if not Vector2i(4, 5) in c.objetivos_carta2(0, Vector2i(0, 0)) else "la deja darte jaque"


func prueba_totem_protege_y_se_rompe() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 6), "torre", B)
	t.colocar(Vector2i(3, 2), "torre", N)
	var c := _combate(t)
	var casillas: Array[Vector2i] = Cartas.objetivos(c, B, "totem_protector")
	if not Vector2i(3, 7) in casillas:
		return "no se puede poner junto al rey"
	_usar(c, "totem_protector", Vector2i(3, 7))
	var totem: Pieza = t.pieza_en(Vector2i(3, 7))
	if totem == null or totem.tipo != "totem" or not Movimientos.legales(t, Vector2i(3, 7)).is_empty():
		return "el totem no esta o se mueve"
	c.terminar_turno()
	if Vector2i(3, 6) in c.jugadas(Vector2i(3, 2)):
		return "la torre protegida se puede comer"
	t.quitar(Vector2i(3, 6))
	if not Vector2i(3, 7) in c.jugadas(Vector2i(3, 2)):
		return "el totem no se puede romper"
	c.jugar(Vector2i(3, 2), Vector2i(3, 7))
	return "bien" if (c.cementerio[B] as Array).is_empty() else "el totem cuenta como baja"


func prueba_fuente_cura_y_no_se_rompe() -> String:
	var t := _tablero()
	var herida: Pieza = t.colocar(Vector2i(2, 6), "torre", B)
	herida.veneno = 4
	var c := _combate(t)
	if not _usar(c, "fuente_sagrada", Vector2i(3, 6)):
		return "no se pone"
	c.terminar_turno()
	t.colocar(Vector2i(3, 2), "torre", N)
	if Vector2i(3, 6) in c.jugadas(Vector2i(3, 2)):
		return "la fuente se puede comer"
	c.terminar_turno()
	return "bien" if herida.veneno == 0 else "no cura: veneno %d" % herida.veneno


func prueba_bomba_explota_a_los_tres_turnos() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 6), "caballo", B)
	t.colocar(Vector2i(3, 5), "torre", N)
	var c := _combate(t)
	_usar(c, "bomba_de_relojeria", Vector2i(3, 6))
	_vuelta(c)
	_vuelta(c)
	if not t.hay_pieza(Vector2i(3, 6)):
		return "explota antes"
	_vuelta(c)
	var ok: bool = not t.hay_pieza(Vector2i(3, 6)) and not t.hay_pieza(Vector2i(3, 5)) and t.hay_pieza(Vector2i(4, 7))
	return "bien" if ok else "explota mal"


func prueba_mal_de_ojo_a_veces_falla() -> String:
	var t := _tablero()
	var v: Pieza = t.colocar(Vector2i(0, 1), "torre", N)
	var c := _combate(t)
	_usar(c, "mal_de_ojo", Vector2i(0, 1))
	var fallos: int = 0
	for i: int in 30:
		c.terminar_turno()
		v.maldita = 3
		var desde: Vector2i = t.casilla_de(v)
		var hasta: Vector2i = Vector2i(desde.x, 1 if desde.y == 2 else 2)
		c.jugar(desde, hasta)
		if t.casilla_de(v) == desde:
			fallos += 1
		if c.turno.bando == N:
			c.terminar_turno()
	return "bien" if fallos > 3 and fallos < 20 else "falla %d de 30" % fallos


func prueba_ascenso_en_campana() -> String:
	var t := _tablero()
	var peon: Pieza = t.colocar(Vector2i(2, 5), "peon", B)
	t.colocar(Vector2i(3, 4), "alfil", N)
	var c := _combate(t)
	_usar(c, "ascenso_en_campana")
	c.jugar(Vector2i(2, 5), Vector2i(3, 4))
	return "bien" if peon.tipo == "alfil" and not c.activo(B, "ascenso_en_campana") else "el peon es %s" % peon.tipo


func prueba_fortificacion_real() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 2), "torre", N)
	var c := _combate(t)
	_usar(c, "fortificacion_real")
	c.terminar_turno()
	return "bien" if not Vector2i(0, 7) in c.jugadas(Vector2i(0, 2)) else "el rival puede dar jaque"


func prueba_impulso_tactico_sin_capturar() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(7, 6), "torre", B)
	t.colocar(Vector2i(7, 2), "caballo", N)
	var c := _combate(t)
	_usar(c, "impulso_tactico")
	c.jugar(Vector2i(0, 6), Vector2i(0, 5))
	var js: Array[Vector2i] = c.jugadas(Vector2i(7, 6))
	return "bien" if not js.is_empty() and not Vector2i(7, 2) in js else "jugadas %s" % [js]


func prueba_pocion_de_velocidad() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 6), "peon", B)
	var c := _combate(t)
	_usar(c, "pocion_de_velocidad")
	return "bien" if Vector2i(1, 4) in c.jugadas(Vector2i(1, 6)) else "el peon no corre"


func prueba_prioridad_alterada() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(0, 1), "torre", N)
	t.colocar(Vector2i(7, 1), "torre", N)
	var c := _combate(t)
	c.terminar_turno()
	c.jugar(Vector2i(0, 1), Vector2i(1, 1))
	if c.turno.bando != B:
		c.terminar_turno()
	_usar(c, "prioridad_alterada")
	c.terminar_turno()
	if not c.jugadas(Vector2i(7, 1)).is_empty():
		return "mueve otra pieza"
	return "bien" if not c.jugadas(Vector2i(1, 1)).is_empty() else "la ultima tampoco"


func prueba_rebote_y_rosas() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 5), "torre", B)
	t.colocar(Vector2i(2, 2), "rosa_de_los_vientos", N)
	var c := _combate(t)
	c.poner_efecto(N, "rosas_con_espinas", 4)
	c.jugar(Vector2i(2, 5), Vector2i(2, 2))
	return "bien" if not t.hay_pieza(Vector2i(2, 2)) else "quien come a la rosa sigue vivo"


func prueba_ultima_defensa() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 2), "torre", N)
	t.colocar(Vector2i(5, 1), "alfil", N)
	var c := _combate(t)
	_usar(c, "ultima_defensa")
	c.terminar_turno()
	c.jugar(Vector2i(0, 2), Vector2i(0, 7))   # jaque
	return "bien" if not t.hay_pieza(Vector2i(0, 7)) and c.turno.bando == B else "sigue la torre o el turno"


func prueba_ultimo_aliento() -> String:
	var vuelve: int = 0
	var explota: int = 0
	for semilla: int in 8:
		var t := _tablero()
		t.colocar(Vector2i(2, 5), "caballo", B)
		t.colocar(Vector2i(2, 2), "torre", N)
		var c := _combate(t)
		c.azar.seed = semilla
		_usar(c, "ultimo_aliento")
		c.terminar_turno()
		c.jugar(Vector2i(2, 2), Vector2i(2, 5))
		if c.economia.items(B).has("caballo"):
			vuelve += 1
		elif not t.hay_pieza(Vector2i(2, 5)):
			explota += 1
		else:
			return "ni vuelve ni explota"
	return "bien" if vuelve > 0 and explota > 0 else "vuelve %d, explota %d" % [vuelve, explota]


func prueba_nigromancia() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 5), "bruja", B)
	t.colocar(Vector2i(2, 4), "torre", N)
	var c := _combate(t)
	c.cementerio[B] = ["alfil"]
	_usar(c, "nigromancia")
	c.jugar(Vector2i(2, 5), Vector2i(2, 4))
	# rey, bruja, el peon que invoca la bruja y el alfil que vuelve
	return "bien" if (c.cementerio[B] as Array).is_empty() and t.casillas_de(B).size() == 4 else "no revive"


func prueba_mercenarios() -> String:
	var t := _tablero()
	var c := _combate(t)
	c.economia.oro[B] = 2
	_usar(c, "mercenarios")
	if t.casillas_de(B).size() != 3 or int(c.economia.oro[B]) != 0:
		return "salen %d con oro %d" % [t.casillas_de(B).size() - 1, c.economia.oro[B]]
	for i: int in Cartas.MERCENARIO_TURNOS:
		_vuelta(c)
	return "bien" if t.casillas_de(B).size() == 1 else "no se van"


func prueba_mejora_de_pegaso_y_sentido_aracnido() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 6), "pegaso", B)
	t.colocar(Vector2i(6, 6), "arana", B)
	var c := _combate(t)
	if Vector2i(2, 3) in Movimientos.legales(t, Vector2i(1, 6)):
		return "el pegaso ya salta largo"
	_usar(c, "mejora_de_pegaso")
	_usar(c, "sentido_aracnido")
	if not Vector2i(2, 3) in Movimientos.legales(t, Vector2i(1, 6)):
		return "el pegaso no salta largo"
	return "bien" if Vector2i(6, 4) in Movimientos.legales(t, Vector2i(6, 6)) else "la arana no salta"


func prueba_ruleta_cambia_bandos() -> String:
	var t := _tablero()
	for x: int in 8:
		t.colocar(Vector2i(x, 2), "peon", N)
	var c := _combate(t)
	_usar(c, "ruleta_del_destino")
	var blancas: int = 0
	for x: int in 8:
		if t.pieza_en(Vector2i(x, 2)).bando == B:
			blancas += 1
	return "bien" if blancas > 0 and blancas < 8 and t.pieza_en(Vector2i(4, 0)).bando == N else "pasan %d" % blancas


func prueba_el_rival_usa_cartas_de_dos() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 1), "torre", N)
	t.colocar(Vector2i(2, 5), "peon", B)
	t.colocar(Vector2i(6, 5), "torre", B)
	var c := _combate(t)
	var ia := IARival.new(IARival.Dificultad.DIFICIL, 4)
	ia.preparar(c)
	c.terminar_turno()
	c.economia.guardar_carta(N, "sacrificio_estrategico")
	if ia.usar_cartas(c) != 1:
		return "no la usa"
	# su torre por la torre blanca (la que mas vale de las que puede)
	return "bien" if not t.hay_pieza(Vector2i(3, 1)) and not t.hay_pieza(Vector2i(6, 5)) and t.hay_pieza(Vector2i(2, 5)) else "sacrifica mal"


# La escena ensena la carta del rival antes de usarla: elegirla no la gasta.
func prueba_el_rival_elige_carta_sin_gastarla() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 1), "torre", N)
	t.colocar(Vector2i(2, 5), "peon", B)
	t.colocar(Vector2i(6, 5), "torre", B)
	var c := _combate(t)
	var ia := IARival.new(IARival.Dificultad.DIFICIL, 4)
	ia.preparar(c)
	c.terminar_turno()
	c.economia.guardar_carta(N, "sacrificio_estrategico")
	var e: Array = ia.elegir_carta(c)
	if e.size() != 3 or (c.economia.cartas[N] as Array).size() != 1:
		return "elige %s" % [e]
	return "bien" if c.usar_carta(e[0], e[1], e[2]) and (c.economia.cartas[N] as Array).is_empty() else "no se usa"


func prueba_corneta_da_infanteria_este_turno() -> String:
	for gastada: bool in [false, true]:
		var t := TableroEstado.new()
		t.colocar(Vector2i(4, 7), "rey", Bando.BLANCAS)
		t.colocar(Vector2i(4, 0), "rey", Bando.NEGRAS)
		for x: int in 3:
			t.colocar(Vector2i(x, 6), "peon", Bando.BLANCAS)
		var c := Combate.new(t)
		c.empezar()
		var tocan: int = 2
		if gastada:
			c.jugar(Vector2i(0, 6), Vector2i(0, 5))
			tocan = 1
		c.economia.guardar_carta(Bando.BLANCAS, "toque_de_corneta")
		if not c.usar_carta(0):
			return "no se puede usar"
		var movidos: int = 0
		for x: int in 3:
			if c.turno.bando == Bando.BLANCAS and c.jugar(Vector2i(x, 5 if x == 0 and gastada else 6), Vector2i(x, 4 if x == 0 and gastada else 5)):
				movidos += 1
		if movidos != tocan:
			return "con la infanteria %s mueve %d comunes" % ["gastada" if gastada else "sin gastar", movidos]
	return "bien"


func prueba_corneta_vale_para_las_que_despliegas_despues() -> String:
	var c := Combate.new(Montajes.inicio())
	c.empezar()
	c.economia.guardar(Bando.BLANCAS, "abanderado")
	c.economia.guardar_carta(Bando.BLANCAS, "toque_de_corneta")
	c.usar_carta(0)
	var donde: Vector2i = c.casillas_despliegue(0)[0]
	c.desplegar(0, donde)
	return "bien" if Habilidades.por_que_quieta(c, c.tablero.pieza_en(donde)) == "" else "la recien desplegada no se mueve"


# Con la sinergia de Azar se ven las dos tiradas: la mala y la que vale.
func prueba_la_tirada_repetida_se_ensena() -> String:
	var dobles: int = 0
	for semilla: int in 40:
		var c := Combate.new(Montajes.inicio())
		c.azar.seed = semilla
		c.poner_rey(Bando.BLANCAS, "alquimista")
		c.empezar()
		c.tablero.colocar(Vector2i(0, 7), "torre", Bando.BLANCAS)
		var tiradas: Array[String] = []
		c.carta_sorteada.connect(func(_b: String, _id: String, _r: int, texto: String, _c: Vector2i) -> void: tiradas.append(texto))
		c.economia.guardar_carta(Bando.BLANCAS, "pocion_extrana")
		c.usar_carta(0, Vector2i(0, 7))
		if tiradas.size() == 2 and tiradas[0] == Cartas.SE_REPITE:
			dobles += 1
		elif tiradas.size() != 1:
			return "ensena %s" % [tiradas]
	return "bien" if dobles > 5 else "solo se repite %d de 40" % dobles


func prueba_el_intercambio_dice_por_que_no() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(4, 0), "rey", Bando.NEGRAS)
	t.colocar(Vector2i(0, 6), "peon", Bando.BLANCAS)
	t.colocar(Vector2i(7, 2), "reina", Bando.NEGRAS)
	t.colocar(Vector2i(6, 2), "peon", Bando.NEGRAS)
	var c := Combate.new(t)
	c.empezar()
	if Cartas.por_que_no_vale(c, Bando.BLANCAS, "intercambio_forzado", Vector2i(7, 2)) == "":
		return "no dice nada de la reina"
	return "bien" if Vector2i(6, 2) in Cartas.objetivos(c, Bando.BLANCAS, "intercambio_forzado") else "no deja con la de su rareza"
