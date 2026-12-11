extends RefCounted

# La IA del rival (IARival) sobre tableros pequenos hechos a mano. El azar
# de desempate es como mucho 2 puntos: las diferencias que se prueban son
# mucho mayores.

const B := Bando.BLANCAS
const N := Bando.NEGRAS


# Combate en el turno de las negras, con su normal y su infanteria.
func _turno_negras(t: TableroEstado) -> Combate:
	var c := Combate.new(t, Turno.new(1, N))
	return c


func _ia(d: IARival.Dificultad = IARival.Dificultad.NORMAL) -> IARival:
	return IARival.new(d, 7)


func prueba_come_la_pieza_que_cuelga() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 0), "rey", N)
	t.colocar(Vector2i(0, 0), "torre", N)
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(0, 5), "reina", B)
	var j: Array = _ia().elegir_jugada(_turno_negras(t))
	return "bien" if j == [Vector2i(0, 0), Vector2i(0, 5)] else "ha jugado %s" % [j]


func prueba_no_regala_la_reina() -> String:
	# La reina negra puede comer un peon defendido por otro: no debe.
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 0), "rey", N)
	t.colocar(Vector2i(3, 2), "reina", N)
	t.colocar(Vector2i(7, 7), "rey", B)
	t.colocar(Vector2i(3, 5), "peon", B)
	t.colocar(Vector2i(4, 6), "peon", B)
	for d: IARival.Dificultad in [IARival.Dificultad.NORMAL, IARival.Dificultad.DIFICIL]:
		var j: Array = _ia(d).elegir_jugada(_turno_negras(t))
		if j == [Vector2i(3, 2), Vector2i(3, 5)]:
			return "dificultad %d se come el peon defendido con la reina" % d
	return "bien"


func prueba_da_mate_si_puede() -> String:
	# Mate de torre en la fila de atras: rey blanco encerrado por sus peones.
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 0), "rey", N)
	t.colocar(Vector2i(0, 1), "torre", N)
	t.colocar(Vector2i(6, 7), "rey", B)
	t.colocar(Vector2i(5, 6), "peon", B)
	t.colocar(Vector2i(6, 6), "peon", B)
	t.colocar(Vector2i(7, 6), "peon", B)
	var j: Array = _ia().elegir_jugada(_turno_negras(t))
	return "bien" if j == [Vector2i(0, 1), Vector2i(0, 7)] else "no ha dado el mate: %s" % [j]


func prueba_dificil_ve_la_pieza_que_destapa() -> String:
	# El caballo negro tapa a la torre de un alfil blanco. Moverlo para comer
	# un peon deja la torre a tiro: en dificil no lo hace.
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 0), "rey", N)
	t.colocar(Vector2i(5, 2), "torre", N)
	t.colocar(Vector2i(4, 3), "caballo", N)
	t.colocar(Vector2i(2, 5), "alfil", B)
	t.colocar(Vector2i(3, 5), "peon", B)
	t.colocar(Vector2i(7, 7), "rey", B)
	var c := _turno_negras(t)
	var ia := _ia(IARival.Dificultad.DIFICIL)
	var malo: float = ia.puntuar(c, Vector2i(4, 3), Vector2i(3, 5))
	var bueno: float = ia.puntuar(c, Vector2i(5, 2), Vector2i(5, 3))
	return "bien" if bueno > malo else "prefiere destapar la torre (%.1f contra %.1f)" % [malo, bueno]


func prueba_compra_lo_mejor_que_puede_pagar() -> String:
	# Sin ejercito no ahorra: compra la mejor que le llega (el caballo, no la
	# reina ni el peon).
	var c := Combate.new(Montajes.inicio(), Turno.new(1, N))
	var ia := _ia()
	c.economia.oro[N] = 50
	ia.tienda.tirar(1)
	ia.tienda.huecos = ["peon", "caballo", "reina"]
	var id: String = ia._comprar_del_escaparate(c)
	if id != "caballo":
		return "ha comprado '%s'" % id
	return "bien" if c.economia.oro[N] == 20 and c.economia.items(N) == ["caballo"] else "oro %d" % c.economia.oro[N]


func prueba_despliega_mirando_al_frente() -> String:
	var c := Combate.new(Montajes.inicio(), Turno.new(1, N))
	c.economia.guardar(N, "caballo")
	var ia := _ia()
	var puestas: int = ia.desplegar(c)
	if puestas != 1:
		return "ha desplegado %d" % puestas
	var caballo: Array[Vector2i] = []
	for cs: Vector2i in c.tablero.casillas_de(N):
		if c.tablero.pieza_en(cs).tipo == "caballo":
			caballo.append(cs)
	return "bien" if caballo.size() == 1 and caballo[0].y == 1 else "el caballo esta en %s" % [caballo]


func prueba_no_ocupa_la_ultima_salida_del_rey() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 0), "rey", N)
	t.colocar(Vector2i(1, 0), "peon", N)
	t.colocar(Vector2i(0, 1), "peon", N)
	t.colocar(Vector2i(7, 7), "rey", B)
	var c := _turno_negras(t)
	c.economia.guardar(N, "torre")
	var puestas: int = _ia().desplegar(c)
	return "bien" if puestas == 0 else "ha tapado la ultima salida del rey"


func prueba_el_rey_huye_de_la_tormenta() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(3, 0), "rey", N)
	t.colocar(Vector2i(0, 3), "torre", N)
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(7, 4), "caballo", B)
	var c := _turno_negras(t)
	c.turno.numero = 30
	c.tormenta.activa = true
	var j: Array = _ia().elegir_jugada(c)
	if j.is_empty() or j[0] != Vector2i(3, 0):
		return "no mueve al rey: %s" % [j]
	return "bien" if Tormenta.anillo_de(t, j[1]) == 1 else "el rey no va hacia dentro: %s" % [j]


func prueba_partidas_enteras_contra_la_ia() -> String:
	# Las blancas tambien con IA (facil) para que la partida avance. Todas
	# tienen que acabar, y sin ilegalidades (Combate.jugar las rechaza).
	for semilla: int in 4:
		var c := Combate.new(Montajes.inicio())
		c.tienda = Tienda.new(semilla)
		var negras := IARival.new(IARival.Dificultad.DIFICIL, semilla)
		var blancas := IARival.new(IARival.Dificultad.FACIL, semilla + 100)
		blancas.bando = B
		negras.preparar(c)
		c.empezar()
		var pasos: int = 0
		while not c.acabado and pasos < 400:
			pasos += 1
			var ia: IARival = blancas if c.turno.bando == B else negras
			var antes: int = c.turno.numero
			var quien: String = c.turno.bando
			ia.jugar_turno(c)
			if not c.acabado and c.turno.bando == quien and c.turno.numero == antes:
				c.terminar_turno()
		if not c.acabado:
			return "la partida %d no acaba (ronda %d)" % [semilla, c.turno.numero]
	return "bien"
