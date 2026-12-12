extends RefCounted

# Habilidades de las piezas (fase 6b). Reyes lejos: blanco en (0, 7) y
# negro en (7, 0), salvo que la prueba diga otra cosa.

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _tablero() -> TableroEstado:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(7, 0), "rey", N)
	return t


func _tipo(t: TableroEstado, c: Vector2i) -> String:
	var p: Pieza = t.pieza_en(c)
	return p.tipo if p != null else ""


func prueba_arana_envenena_al_que_entra() -> String:
	var t := _tablero()
	t.colocar(Vector2i(4, 2), "arana", N)
	t.colocar(Vector2i(2, 6), "torre", B)
	var c := Combate.new(t)
	c.jugar(Vector2i(2, 6), Vector2i(2, 4))    # (2,4): 2 en diagonal de la arana
	var p: Pieza = t.pieza_en(Vector2i(2, 4))
	return "bien" if p.veneno == Habilidades.VENENO_RONDAS else "veneno %d" % p.veneno


func prueba_arana_envenena_al_que_cruza() -> String:
	var t := _tablero()
	t.colocar(Vector2i(5, 2), "arana", N)
	t.colocar(Vector2i(4, 6), "torre", B)
	t.colocar(Vector2i(1, 4), "caballo", B)
	var c := Combate.new(t)
	c.jugar(Vector2i(4, 6), Vector2i(4, 4))    # (4,4) esta a 2 en recto: fuera de su zona
	if t.pieza_en(Vector2i(4, 4)).veneno != 0:
		return "envenena fuera de su zona"
	c.terminar_turno()                          # el turno ya era de las negras
	c.jugar(Vector2i(4, 4), Vector2i(4, 1))    # se desliza por (4,3), que si amenaza
	return "bien" if t.pieza_en(Vector2i(4, 1)).veneno > 0 else "cruzar la zona no envenena"


func prueba_el_veneno_mata() -> String:
	var t := _tablero()
	var p: Pieza = t.colocar(Vector2i(3, 3), "torre", N)
	p.veneno = 2
	var c := Combate.new(t)
	c.empezar()
	for i: int in 2:
		c.terminar_turno()
		c.terminar_turno()
	return "bien" if t.pieza_en(Vector2i(3, 3)) == null else "sigue viva con veneno %d" % p.veneno


func prueba_el_rey_no_se_envenena() -> String:
	# (el rey nunca puede pisar la zona de la arana: esta amenazada)
	var rey := Pieza.new("rey", B)
	if Habilidades.envenenar(rey, 5) or Habilidades.sangrar(rey):
		return "el rey se ha envenenado"
	return "bien" if rey.veneno == 0 else "veneno %d" % rey.veneno


func prueba_emperador_congela_un_turno() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 6), "emperador", B)
	var lejos: Pieza = t.colocar(Vector2i(6, 2), "alfil", N)
	var torre: Pieza = t.colocar(Vector2i(4, 4), "torre", N)
	var c := Combate.new(t)
	c.jugar(Vector2i(2, 6), Vector2i(3, 5))    # junto a la torre
	if torre.congelada == 0 or lejos.congelada != 0:
		return "congela %d (torre) y %d (alfil lejos)" % [torre.congelada, lejos.congelada]
	if c.turno.bando != N or not c.jugadas(Vector2i(4, 4)).is_empty():
		return "la torre congelada se puede mover"
	c.terminar_turno()                          # acaba su turno: se deshiela
	c.terminar_turno()
	return "bien" if not c.jugadas(Vector2i(4, 4)).is_empty() else "sigue congelada un turno despues"


func prueba_bastion_empuja_y_tira_del_tablero() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 2), "torre_bastion", B)
	t.colocar(Vector2i(2, 0), "caballo", N)     # junto al destino (3,1)? no: (2,0) es vecina de (3,1)
	t.colocar(Vector2i(4, 1), "alfil", N)       # vecina: va a (5,1)
	t.colocar(Vector2i(3, 0), "peon", N)        # vecina por arriba: se cae
	var c := Combate.new(t)
	c.jugar(Vector2i(3, 2), Vector2i(3, 1))
	if _tipo(t, Vector2i(5, 1)) != "alfil":
		return "el alfil no ha sido empujado a (5,1)"
	if t.pieza_en(Vector2i(3, 0)) != null:
		return "el peon de arriba no se ha caido"
	return "bien" if t.pieza_en(Vector2i(2, 0)) == null and _tipo(t, Vector2i(1, -1)) == "" else "el caballo de la esquina"


func prueba_lobos_hacen_sangrar() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 1), "lobo", B)
	t.colocar(Vector2i(6, 6), "lobo", B)
	t.colocar(Vector2i(3, 5), "lobo", B)
	var v: Pieza = t.colocar(Vector2i(4, 3), "caballo", N)
	var c := Combate.new(t)
	c.jugar(Vector2i(3, 5), Vector2i(3, 4))
	return "bien" if v.sangra and v.veneno == Habilidades.SANGRADO_RONDAS else "sangra %s, veneno %d" % [v.sangra, v.veneno]


func prueba_bruja_deja_un_peon() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "bruja", B)
	t.colocar(Vector2i(3, 3), "caballo", N)
	var c := Combate.new(t)
	c.jugar(Vector2i(3, 4), Vector2i(3, 3))
	var p: Pieza = t.pieza_en(Vector2i(3, 4))
	return "bien" if p != null and p.tipo == "peon" and p.bando == B else "no hay peon donde estaba la bruja"


func prueba_aprendiz_asciende() -> String:
	var t := _tablero()
	var baby: Pieza = t.colocar(Vector2i(3, 4), "baby_alfil", B)
	baby.capturas = 2
	t.colocar(Vector2i(4, 3), "caballo", N)
	var c := Combate.new(t)
	var avisada: Array = []
	c.cambiada.connect(func(cs: Vector2i, _p: Pieza) -> void: avisada.append(cs))
	c.jugar(Vector2i(3, 4), Vector2i(4, 3))
	if baby.tipo != "alfil":
		return "sigue siendo %s" % baby.tipo
	return "bien" if avisada == [Vector2i(4, 3)] else "no avisa del cambio"


func prueba_pegaso_gana_un_movimiento() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "pegaso", B)
	t.colocar(Vector2i(4, 2), "caballo", N)
	var c := Combate.new(t)
	c.jugar(Vector2i(3, 4), Vector2i(4, 2))
	return "bien" if c.turno.bando == B and c.turno.extras == 1 else "turno de %s con %d extras" % [c.turno.bando, c.turno.extras]


func prueba_cadena_del_peon_chino() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 6), "peon_chino", B)
	t.colocar(Vector2i(2, 5), "caballo", N)
	t.colocar(Vector2i(4, 3), "alfil", N)
	var c := Combate.new(t)
	c.jugar(Vector2i(1, 6), Vector2i(3, 4))
	if c.cadena != Vector2i(3, 4) or c.turno.bando != B:
		return "no sigue la cadena (cadena %s)" % c.cadena
	if not c.jugadas(Vector2i(0, 7)).is_empty():
		return "durante la cadena se mueve otra pieza"
	c.jugar(Vector2i(3, 4), Vector2i(5, 2))
	if t.pieza_en(Vector2i(4, 3)) != null:
		return "el segundo salto no come"
	return "bien" if c.cadena == Vector2i(-1, -1) else "la cadena no se cierra"


func prueba_asesino_ejecuta_a_una_tocada() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 4), "asesino", B)
	var sana: Pieza = t.colocar(Vector2i(4, 4), "torre", N)
	var tocada: Pieza = t.colocar(Vector2i(2, 4), "torre", N)
	tocada.veneno = 3
	var c := Combate.new(t)
	var acc: Dictionary = c.acciones(Vector2i(3, 4))
	if acc.has(Vector2i(4, 4)) or acc.get(Vector2i(2, 4), "") != Habilidades.EJECUTAR:
		return "acciones: %s" % acc
	c.hacer_accion(Vector2i(3, 4), Vector2i(2, 4))
	if t.pieza_en(Vector2i(2, 4)) != null or t.pieza_en(Vector2i(3, 4)) == null:
		return "no ha ejecutado sin moverse"
	return "bien" if not c.turno.infanteria_libre and sana != null else "no ha gastado su movimiento"


func prueba_grillete_encadena_y_se_come() -> String:
	var t := _tablero()
	t.colocar(Vector2i(3, 6), "grillete", B)
	var presa: Pieza = t.colocar(Vector2i(3, 2), "torre", N)
	var c := Combate.new(t)
	if c.acciones(Vector2i(3, 6)).get(Vector2i(3, 2), "") != Habilidades.ENCADENAR:
		return "no ofrece encadenar la torre"
	c.hacer_accion(Vector2i(3, 6), Vector2i(3, 2))
	if c.turno.bando != N:
		return "encadenar no gasta el normal"
	if not c.jugadas(Vector2i(3, 2)).is_empty():
		return "la presa se puede mover"
	c.terminar_turno()
	var m: Array[Vector2i] = c.jugadas(Vector2i(3, 6))
	if m != [Vector2i(3, 5), Vector2i(3, 4), Vector2i(3, 3)]:
		return "el grillete avanza a %s" % [m]
	c.jugar(Vector2i(3, 6), Vector2i(3, 3))
	c.terminar_turno()                          # pasa solo a las negras; vuelve
	if c.turno.bando != B:
		return "no es turno de las blancas"
	if not c.jugar(Vector2i(3, 3), Vector2i(3, 2)):
		return "no deja comer: %s" % [c.jugadas(Vector2i(3, 3))]
	return "bien" if t.pieza_en(Vector2i(3, 2)).tipo == "grillete" and t.casilla_de(presa) == Vector2i(-1, -1) else "no se la ha comido"


func prueba_la_cadena_se_rompe_si_la_tapan() -> String:
	var t := _tablero()
	var g: Pieza = t.colocar(Vector2i(3, 6), "grillete", B)
	t.colocar(Vector2i(3, 2), "torre", N)
	t.colocar(Vector2i(5, 6), "alfil", N)
	var c := Combate.new(t)
	c.hacer_accion(Vector2i(3, 6), Vector2i(3, 2))
	c.jugar(Vector2i(5, 6), Vector2i(3, 4))     # el alfil se mete en medio
	return "bien" if g.presa == null else "la cadena sigue"


func prueba_marionetista_mueve_una_rival() -> String:
	var t := _tablero()
	var m: Pieza = t.colocar(Vector2i(3, 5), "marionetista", B)
	t.colocar(Vector2i(3, 3), "torre", N)
	t.colocar(Vector2i(6, 3), "caballo", N)
	var c := Combate.new(t)
	if c.acciones(Vector2i(3, 5)).has(Vector2i(3, 3)):
		return "hilos sin cargar"
	m.hilos = Habilidades.HILOS_CARGA
	if c.acciones(Vector2i(3, 5)).get(Vector2i(3, 3), "") != Habilidades.HILOS:
		return "no ofrece la torre"
	if not Vector2i(6, 3) in c.destinos_hilos(Vector2i(3, 5), Vector2i(3, 3)):
		return "la torre no puede comerse a su caballo"
	c.usar_hilos(Vector2i(3, 5), Vector2i(3, 3), Vector2i(6, 3))
	if _tipo(t, Vector2i(6, 3)) != "torre" or m.hilos != 0:
		return "no la ha movido"
	return "bien" if c.turno.bando == N else "no ha gastado el normal"


func prueba_los_hilos_se_cargan_solos() -> String:
	var t := _tablero()
	var m: Pieza = t.colocar(Vector2i(3, 5), "marionetista", B)
	var c := Combate.new(t)
	c.empezar()
	for i: int in 2:
		c.terminar_turno()
		c.terminar_turno()
	return "bien" if m.hilos == 3 else "hilos %d tras 3 turnos" % m.hilos


func prueba_abanderado_deja_desplegar() -> String:
	var t := _tablero()
	t.colocar(Vector2i(4, 5), "abanderado", B)
	var sitios: Array[Vector2i] = Economia.casillas_despliegue(t, B, "caballo")
	return "bien" if Vector2i(5, 4) in sitios and Vector2i(1, 6) in sitios else "sitios: %s" % [sitios]
