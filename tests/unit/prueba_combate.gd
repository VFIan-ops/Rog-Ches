extends RefCounted

const B := Bando.BLANCAS
const N := Bando.NEGRAS


# Reyes en las esquinas de abajo-izquierda y arriba-derecha de un 8x8.
static func _base() -> TableroEstado:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(7, 0), "rey", N)
	return t


func prueba_no_se_mueve_en_turno_ajeno() -> String:
	var t := _base()
	t.colocar(Vector2i(5, 5), "torre", N)
	var c := Combate.new(t)
	return "bien" if not c.jugar(Vector2i(5, 5), Vector2i(5, 4)) else "las negras han movido en turno de blancas"


func prueba_jugada_normal_pasa_el_turno() -> String:
	var t := _base()
	t.colocar(Vector2i(3, 4), "torre", B)
	var c := Combate.new(t)
	c.jugar(Vector2i(3, 4), Vector2i(3, 3))
	return "bien" if c.turno.bando == N else "el turno no ha pasado"


func prueba_infanteria_aparte_del_normal() -> String:
	var t := _base()
	t.colocar(Vector2i(3, 4), "torre", B)
	t.colocar(Vector2i(5, 6), "peon", B)
	var c := Combate.new(t)
	if not c.jugar(Vector2i(5, 6), Vector2i(5, 5)):
		return "el peon no puede usar la infanteria"
	if c.turno.bando != B:
		return "el turno ha pasado tras la infanteria con el normal sin gastar"
	if not c.jugar(Vector2i(3, 4), Vector2i(3, 3)):
		return "la torre no puede usar el normal"
	return "bien" if c.turno.bando == N else "el turno no ha pasado al gastarlo todo"


func prueba_el_turno_espera_a_la_infanteria() -> String:
	var t := _base()
	t.colocar(Vector2i(3, 4), "torre", B)
	t.colocar(Vector2i(5, 6), "peon", B)
	var c := Combate.new(t)
	c.jugar(Vector2i(3, 4), Vector2i(3, 3))
	if c.turno.bando != B:
		return "no espera a la infanteria quedando un peon que puede moverse"
	if not c.jugadas(Vector2i(3, 3)).is_empty():
		return "la torre puede volver a mover"
	return "bien"


func prueba_peon_no_usa_el_normal() -> String:
	var t := _base()
	t.colocar(Vector2i(3, 4), "torre", B)
	t.colocar(Vector2i(5, 6), "peon", B)
	t.colocar(Vector2i(6, 6), "peon", B)
	var c := Combate.new(t)
	c.jugar(Vector2i(5, 6), Vector2i(5, 5))
	if c.jugar(Vector2i(6, 6), Vector2i(6, 5)):
		return "un segundo peon ha gastado el movimiento normal"
	return "bien"


func prueba_con_solo_comunes_el_normal_se_tira() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(7, 0), "rey", N)
	t.colocar(Vector2i(1, 6), "torre", N)   # deja al rey blanco sin casillas
	t.colocar(Vector2i(1, 5), "torre", N)
	t.colocar(Vector2i(4, 5), "peon", B)
	var c := Combate.new(t)
	if not Movimientos.legales(t, Vector2i(0, 7)).is_empty():
		return "montaje mal: el rey blanco tiene jugadas"
	c.jugar(Vector2i(4, 5), Vector2i(4, 4))
	return "bien" if c.turno.bando == N else "el turno se queda esperando un normal imposible"


func prueba_dar_jaque_cierra_el_turno() -> String:
	var t := _base()
	t.colocar(Vector2i(3, 4), "torre", B)
	t.colocar(Vector2i(5, 6), "peon", B)
	var c := Combate.new(t)
	c.turno.dar_extras(2)
	c.jugar(Vector2i(3, 4), Vector2i(7, 4))   # jaque en la columna 7
	return "bien" if c.turno.bando == N else "el jaque no ha cerrado el turno"


func prueba_mate_del_pasillo() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(6, 0), "rey", N)
	t.colocar(Vector2i(5, 1), "peon", N)
	t.colocar(Vector2i(6, 1), "peon", N)
	t.colocar(Vector2i(7, 1), "peon", N)
	t.colocar(Vector2i(0, 4), "torre", B)
	var c := Combate.new(t)
	c.jugar(Vector2i(0, 4), Vector2i(0, 0))
	if not c.acabado:
		return "no ha visto el mate"
	return "bien" if c.ganador == B and c.motivo == Combate.MOTIVO_MATE else "ganador %s por %s" % [c.ganador, c.motivo]


func prueba_ahogado_no_es_tablas() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(7, 0), "rey", N)
	t.colocar(Vector2i(5, 1), "reina", B)   # ahoga al rey en la esquina
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(3, 5), "torre", B)
	var c := Combate.new(t)
	var avisos: Array[String] = []
	c.ahogado.connect(func(b: String) -> void: avisos.append(b))
	c.jugar(Vector2i(3, 5), Vector2i(3, 4))
	if c.acabado:
		return "ha terminado la partida (%s)" % c.motivo
	return "bien" if avisos == [N] else "avisos de ahogado: %s" % [avisos]


func prueba_tablas_si_nadie_puede_mover() -> String:
	var t := TableroEstado.new(3, 3)
	t.colocar(Vector2i(0, 0), "rey", B)
	t.colocar(Vector2i(2, 2), "rey", N)
	t.colocar(Vector2i(1, 1), "peon", N)   # amenaza (0,2)/(2,2) y bloquea
	t.bloquear(Vector2i(1, 0))
	t.bloquear(Vector2i(0, 1))
	t.bloquear(Vector2i(2, 1))
	t.bloquear(Vector2i(1, 2))
	t.bloquear(Vector2i(2, 0))
	t.bloquear(Vector2i(0, 2))
	var c := Combate.new(t)
	c.terminar_turno()   # blancas pasan; las negras tampoco pueden mover
	return "bien" if c.acabado and c.motivo == Combate.MOTIVO_TABLAS else "acabado=%s motivo=%s" % [c.acabado, c.motivo]


func prueba_tormenta_avisa_espera_y_traga_el_borde() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(3, 3), "rey", B)
	t.colocar(Vector2i(4, 4), "rey", N)
	t.colocar(Vector2i(0, 0), "torre", N)
	var c := Combate.new(t, Turno.new(29, Bando.NEGRAS))
	c.terminar_turno()   # empieza la ronda 30: solo aviso
	if not c.tormenta.activa or t.esta_bloqueada(Vector2i(0, 0)):
		return "la ronda 30 deberia avisar sin tragar nada"
	for i: int in 2:
		c.terminar_turno()
		c.terminar_turno()
	if t.esta_bloqueada(Vector2i(0, 0)):
		return "ha caido el anillo antes de tiempo"
	c.terminar_turno()
	c.terminar_turno()   # ronda 33: cae el borde
	if not t.esta_bloqueada(Vector2i(0, 0)) or t.hay_pieza(Vector2i(0, 0)):
		return "el borde no ha caido en la ronda 33"
	if t.esta_bloqueada(Vector2i(1, 1)):
		return "ha caido tambien el segundo anillo"
	return "bien"


func prueba_la_tormenta_se_lleva_al_rey() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(3, 3), "rey", B)
	t.colocar(Vector2i(7, 0), "rey", N)
	var c := Combate.new(t, Turno.new(29, Bando.NEGRAS))
	c.tormenta.rondas_por_anillo = 1
	c.terminar_turno()   # aviso
	c.terminar_turno()
	c.terminar_turno()   # cae el borde con el rey negro
	if not c.acabado:
		return "la partida sigue sin rey negro"
	return "bien" if c.ganador == B and c.motivo == Combate.MOTIVO_TORMENTA else "ganador %s por %s" % [c.ganador, c.motivo]


func prueba_el_peon_corona_en_reina() -> String:
	var t := _base()
	t.colocar(Vector2i(3, 1), "peon", B)
	var c := Combate.new(t)
	c.jugar(Vector2i(3, 1), Vector2i(3, 0))
	var p: Pieza = t.pieza_en(Vector2i(3, 0))
	return "bien" if p != null and p.tipo == "reina" else "el peon no ha coronado"


func prueba_el_peon_negro_corona_abajo() -> String:
	var t := _base()
	t.colocar(Vector2i(3, 6), "peon", N)
	var c := Combate.new(t, Turno.new(1, N))
	c.jugar(Vector2i(3, 6), Vector2i(3, 7))
	var p: Pieza = t.pieza_en(Vector2i(3, 7))
	return "bien" if p != null and p.tipo == "reina" else "el peon negro no ha coronado"
