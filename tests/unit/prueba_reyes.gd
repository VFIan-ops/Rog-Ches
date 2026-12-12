extends RefCounted

# Los 15 reyes (fase 6c): movimiento, ataque y pasiva de cada uno.

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _tablero(rey_b: Vector2i = Vector2i(0, 7), rey_n: Vector2i = Vector2i(7, 0)) -> TableroEstado:
	var t := TableroEstado.new()
	t.colocar(rey_b, "rey", B)
	t.colocar(rey_n, "rey", N)
	return t


func _con(t: TableroEstado, rey_b: String, rey_n: String = "estandar") -> Combate:
	var c := Combate.new(t)
	c.azar.seed = 7
	c.poner_rey(B, rey_b)
	c.poner_rey(N, rey_n)
	return c


# Pasa turnos hasta que vuelva a empezar el de las blancas n veces.
func _rondas(c: Combate, n: int) -> void:
	for i: int in n:
		c.terminar_turno()
		c.terminar_turno()


func prueba_estan_los_15_con_su_sprite() -> String:
	var ids: Array = Catalogo.todos("reyes").keys()
	if ids.size() != 15:
		return "hay %d reyes" % ids.size()
	for id: String in ids:
		if id == "estandar":
			continue
		for b: String in [B, N]:
			if not ResourceLoader.exists("res://assets/arte/piezas/reyes/%s_%s.png" % [id, b]):
				return "falta el sprite de %s (%s)" % [id, b]
	return "bien"


func prueba_movimiento_de_cada_clase() -> String:
	var esperado := {
		"estandar": 8, "enjambre": 12, "monarca": 16, "caballeria": 8,
		"baluarte": 12, "heresiarca": 12, "emperador": 8,
	}
	for id: String in esperado:
		var t := _tablero(Vector2i(3, 4), Vector2i(7, 0))
		_con(t, id)
		var n: int = Movimientos.pseudo(t, Vector2i(3, 4)).size()
		if n != int(esperado[id]):
			return "el rey %s tiene %d casillas, no %d" % [id, n, esperado[id]]
	return "bien"


func prueba_el_rey_enjambre_no_salta() -> String:
	var t := _tablero(Vector2i(3, 4), Vector2i(7, 0))
	t.colocar(Vector2i(4, 3), "peon", B)
	_con(t, "enjambre")
	var m: Array[Vector2i] = Movimientos.pseudo(t, Vector2i(3, 4))
	return "bien" if not Vector2i(5, 2) in m and Vector2i(1, 2) in m else "salta por encima: %s" % [m]


func prueba_el_rey_da_jaque_con_su_movimiento() -> String:
	# rey del Baluarte: 3 en recto. Da jaque a 3 y no a 4.
	var t := _tablero(Vector2i(0, 7), Vector2i(0, 4))
	_con(t, "baluarte")
	if not Movimientos.en_jaque(t, N):
		return "el rey del baluarte no da jaque a 3"
	var t2 := _tablero(Vector2i(0, 7), Vector2i(0, 3))
	_con(t2, "baluarte")
	return "bien" if not Movimientos.en_jaque(t2, N) else "da jaque a 4"


func prueba_hereje_alfil_atraviesa() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 5), "alfil", B)
	t.colocar(Vector2i(3, 4), "peon", B)
	t.colocar(Vector2i(4, 3), "torre", N)
	_con(t, "heresiarca")
	var m: Array[Vector2i] = Movimientos.pseudo(t, Vector2i(2, 5))
	if not (Vector2i(4, 3) in m and Vector2i(5, 2) in m) or Vector2i(3, 4) in m:
		return "el alfil no atraviesa bien: %s" % [m]
	var t2 := _tablero()
	t2.colocar(Vector2i(2, 5), "alfil", B)
	t2.colocar(Vector2i(3, 4), "peon", B)
	_con(t2, "estandar")
	return "bien" if not Vector2i(4, 3) in Movimientos.pseudo(t2, Vector2i(2, 5)) else "atraviesa sin el hereje"


func prueba_fortaleza_el_rey_empuja() -> String:
	var t := _tablero(Vector2i(3, 6), Vector2i(7, 0))
	var v: Pieza = t.colocar(Vector2i(4, 4), "torre", N)
	var c := _con(t, "fortaleza")
	c.jugar(Vector2i(3, 6), Vector2i(3, 5))
	return "bien" if t.pieza_en(Vector2i(5, 3)) == v else "no ha empujado la torre"


func prueba_emperador_el_rey_congela() -> String:
	var t := _tablero(Vector2i(3, 6), Vector2i(7, 0))
	var v: Pieza = t.colocar(Vector2i(6, 3), "torre", N)
	var c := _con(t, "emperador")
	if not c.jugar(Vector2i(3, 6), Vector2i(4, 5)):
		return "no anda en diagonal"
	if v.congelada != 0:
		return "congela de lejos"
	c.terminar_turno()   # pasan las negras (el turno blanco ya paso solo)
	c.jugar(Vector2i(4, 5), Vector2i(5, 4))   # ahora la torre le queda al lado
	return "bien" if v.congelada > 0 else "no congela al lado"


func prueba_verdugo_golpea_un_turno_si_y_otro_no() -> String:
	var t := _tablero(Vector2i(3, 6), Vector2i(7, 0))
	t.colocar(Vector2i(4, 5), "torre", N)
	t.colocar(Vector2i(2, 5), "alfil", N)
	var c := _con(t, "verdugo")
	c.empezar()
	var acc: Dictionary = c.acciones(Vector2i(3, 6))
	if acc.get(Vector2i(4, 5), "") != Reyes.GOLPE:
		return "no puede golpear: %s" % [acc]
	c.hacer_accion(Vector2i(3, 6), Vector2i(4, 5))
	if t.pieza_en(Vector2i(4, 5)) != null or t.pieza_en(Vector2i(3, 6)) == null:
		return "el golpe no ha matado o el rey se ha movido"
	if c.turno.bando == B:
		c.terminar_turno()
	c.terminar_turno()   # vuelve a las blancas: aun no
	if not c.acciones(Vector2i(3, 6)).is_empty():
		return "golpea dos turnos seguidos"
	_rondas(c, 1)
	return "bien" if not c.acciones(Vector2i(3, 6)).is_empty() else "no vuelve a golpear"


func prueba_vidente_dispara_a_dos() -> String:
	var t := _tablero(Vector2i(3, 6), Vector2i(7, 0))
	t.colocar(Vector2i(3, 5), "peon", B)
	t.colocar(Vector2i(3, 4), "torre", N)      # a 2 en recto, por encima del peon
	t.colocar(Vector2i(4, 5), "alfil", N)      # al lado: no
	var c := _con(t, "vidente")
	c.empezar()
	var acc: Dictionary = c.acciones(Vector2i(3, 6))
	if acc.get(Vector2i(3, 4), "") != Reyes.DISPARO or acc.has(Vector2i(4, 5)):
		return "objetivos del disparo: %s" % [acc]
	c.hacer_accion(Vector2i(3, 6), Vector2i(3, 4))
	return "bien" if t.pieza_en(Vector2i(3, 4)) == null else "el disparo no mata"


func prueba_jinete_rey_captura_y_repite() -> String:
	var t := _tablero(Vector2i(3, 6), Vector2i(7, 0))
	t.colocar(Vector2i(4, 5), "alfil", N)
	t.colocar(Vector2i(0, 5), "torre", B)
	var c := _con(t, "jinete")
	c.jugar(Vector2i(3, 6), Vector2i(4, 5))
	return "bien" if c.turno.bando == B and c.turno.extras == 1 else "no gana el extra (%s, %d)" % [c.turno.bando, c.turno.extras]


func prueba_avaro_cobra_interes() -> String:
	var t := _tablero()
	var c := _con(t, "avaro")
	c.economia.oro[B] = 35
	c.empezar()   # el primer turno no cobra ni interes ni ingreso
	if int(c.economia.oro[B]) != 35:
		return "cobra el primer turno: %d" % c.economia.oro[B]
	_rondas(c, 1)
	var esperado: int = 35 + 3 + int(c.economia.ingreso[B])
	return "bien" if int(c.economia.oro[B]) == esperado else "oro %d, no %d" % [c.economia.oro[B], esperado]


func prueba_horda_despliega_tres() -> String:
	var c := _con(_tablero(), "horda")
	var c2 := _con(_tablero(), "estandar")
	return "bien" if c.economia.limite_despliegues[B] == 3 and c2.economia.limite_despliegues[B] == 2 else "limites %s / %s" % [c.economia.limite_despliegues, c2.economia.limite_despliegues]


func prueba_alquimista_evoluciona_cada_5() -> String:
	var t := _tablero()
	var peon: Pieza = t.colocar(Vector2i(3, 6), "peon", B)
	var torre: Pieza = t.colocar(Vector2i(5, 7), "torre", B)
	var c := _con(t, "alquimista")
	c.empezar()
	_rondas(c, 3)
	if peon.tipo != "peon":
		return "evoluciona antes de tiempo"
	_rondas(c, 1)    # quinto turno de las blancas
	if torre.tipo != "torre":
		return "ha evolucionado la torre, no la de menos valor"
	return "bien" if peon.tipo in ["caballo", "torre_ornamentada", "baby_alfil"] else "el peon es %s" % peon.tipo


func prueba_caballero_carga_cada_3() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 7), "caballo", B)
	t.colocar(Vector2i(6, 7), "caballo_torre", B)
	t.colocar(Vector2i(3, 7), "alfil", B)
	var c := _con(t, "caballeria")
	c.empezar()
	_rondas(c, 1)
	if c.turno.extras_caballo != 0:
		return "carga antes de tiempo"
	_rondas(c, 1)
	if c.turno.extras_caballo != 2:
		return "extras de caballo %d, no 2" % c.turno.extras_caballo
	c.jugar(Vector2i(3, 7), Vector2i(4, 6))     # el alfil gasta el normal
	if c.turno.bando != B or not c.jugadas(Vector2i(3, 7)).is_empty() and t.pieza_en(Vector2i(3, 7)) != null:
		return "el turno se ha ido con caballos por mover"
	if not c.jugadas(Vector2i(4, 6)).is_empty():
		return "el alfil usa los extras de caballo"
	return "bien" if not c.jugadas(Vector2i(1, 7)).is_empty() else "el caballo no puede usar la carga"


func prueba_fortaleza_protege_y_no_repite() -> String:
	var t := _tablero()
	var a: Pieza = t.colocar(Vector2i(3, 6), "torre", B)
	var b: Pieza = t.colocar(Vector2i(5, 6), "alfil", B)
	t.colocar(Vector2i(3, 1), "torre", N)
	var c := _con(t, "fortaleza")
	c.empezar()
	var primera: Pieza = a if a.protegida else b
	if a.protegida == b.protegida:
		return "protegidas: %s y %s" % [a.protegida, b.protegida]
	c.terminar_turno()
	if primera == a and Vector2i(3, 6) in c.jugadas(Vector2i(3, 1)):
		return "la torre rival se come a la protegida"
	c.terminar_turno()
	return "bien" if primera.protegida == false and (a.protegida or b.protegida) else "repite la misma"


func prueba_baluarte_torre_de_guardia() -> String:
	var t := _tablero()
	var torre: Pieza = t.colocar(Vector2i(3, 6), "torre", B)
	t.colocar(Vector2i(6, 3), "torre", N)
	var c := _con(t, "baluarte")
	c.jugar(Vector2i(3, 6), Vector2i(3, 3))
	if not torre.protegida:
		return "la torre no queda de guardia"
	if Vector2i(3, 3) in c.jugadas(Vector2i(6, 3)):
		return "se la pueden comer"
	c.terminar_turno()
	return "bien" if not torre.protegida else "sigue protegida en su turno"


func prueba_enjambre_envenena_con_el_rey() -> String:
	var t := _tablero(Vector2i(0, 7), Vector2i(4, 2))
	t.colocar(Vector2i(2, 6), "torre", B)
	var c := _con(t, "estandar", "enjambre")
	c.jugar(Vector2i(2, 6), Vector2i(2, 4))    # 2 en diagonal del rey enjambre
	return "bien" if t.pieza_en(Vector2i(2, 4)).veneno > 0 else "el rey enjambre no envenena"


func prueba_jinete_despliega_caballo_evolucionado() -> String:
	var t := _tablero()
	var c := _con(t, "jinete")
	c.empezar()
	c.economia.guardar(B, "caballo")
	if not c.desplegar(0, Vector2i(1, 6)):
		return "no se despliega"
	var tipo: String = t.pieza_en(Vector2i(1, 6)).tipo
	return "bien" if tipo in Reyes.CABALLOS_EVOLUCIONADOS else "sale %s" % tipo


func prueba_nigromante_revive_cada_segunda() -> String:
	var t := _tablero()
	t.colocar(Vector2i(4, 4), "torre", B)
	t.colocar(Vector2i(5, 5), "alfil", B)
	var c := _con(t, "nigromante")
	t.capturar(Vector2i(4, 4))
	Reyes.resolver_pendientes(c)
	if _peones(t, B) != 0:
		return "revive a la primera"
	t.capturar(Vector2i(5, 5))
	Reyes.resolver_pendientes(c)
	return "bien" if _peones(t, B) == 1 else "peones %d" % _peones(t, B)


func _peones(t: TableroEstado, b: String) -> int:
	var n: int = 0
	for c: Vector2i in t.casillas_de(b):
		if t.pieza_en(c).tipo == "peon":
			n += 1
	return n


func prueba_verdugo_sed_de_sangre() -> String:
	var c := _con(_tablero(), "verdugo")
	for i: int in 3:
		Reyes.contar_captura(c, B)
	return "bien" if c.turno.extras == 1 else "extras %d" % c.turno.extras


func prueba_vidente_primer_reroll_gratis() -> String:
	var c := _con(_tablero(), "vidente")
	c.empezar()
	if c.tienda.precio_reroll() != 0:
		return "el primero cuesta %d" % c.tienda.precio_reroll()
	c.tienda.reroll(c.economia, B, 1)
	return "bien" if c.tienda.precio_reroll() == Catalogo.tienda().precio_reroll else "el segundo cuesta %d" % c.tienda.precio_reroll()
