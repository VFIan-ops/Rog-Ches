extends RefCounted

# El combate a medias (CombateGuardado): lo que se carga es lo que habia, y
# la partida sigue igual que si no se hubiera cerrado.

const B := Bando.BLANCAS
const N := Bando.NEGRAS
const COMBATE := preload("res://src/combate/combate.tscn")


# Una partida de la IA contra si misma hasta 'turnos', con todo en marcha.
func _partida(semilla: int, turnos: int) -> Array:
	var c := Combate.new(Montajes.campo({"lado": 8, "forma": "cuadrado", "terreno": "volcan", "variante": 1}))
	c.azar.seed = semilla
	for r: RandomNumberGenerator in [c.tienda.rng, c.tienda.rng_sobres, c.tienda.rng_eventos]:
		r.seed = semilla
	c.misiones = Misiones.new(c, semilla)
	var ia := IARival.new(IARival.Dificultad.NORMAL, semilla)
	ia.preparar(c)
	c.poner_rey(B, "fortaleza")
	c.poner_rey(N, "verdugo")
	c.poner_gambits(B, ["turbatio", "toxicum"])
	c.poner_gambits(N, ["gelu", "fulgur"])
	c.economia.oro[N] = 200
	var cuentas := CuentasCombate.new()
	cuentas.escuchar(c)
	c.empezar()
	_jugar(c, ia, turnos)
	return [c, ia, cuentas]


# Las blancas despliegan y mueven lo primero que pueden; las negras, la IA.
func _jugar(c: Combate, ia: IARival, turnos: int) -> void:
	for i: int in turnos:
		if c.acabado:
			return
		if c.turno.bando == N:
			ia.jugar_turno(c)
			continue
		c.economia.guardar(B, ["torre", "arana", "grillete", "caballo"][i % 4])
		var sitios: Array[Vector2i] = c.casillas_despliegue(0)
		if not sitios.is_empty():
			c.desplegar(0, sitios[0])
		for casilla: Vector2i in c.tablero.casillas_de(B):
			var jugadas: Array[Vector2i] = c.jugadas(casilla)
			if c.turno.bando == B and not jugadas.is_empty():
				c.jugar(casilla, jugadas[0])
		if c.turno.bando == B:
			c.terminar_turno()


func _igual(a: Array, b: Array) -> bool:
	return var_to_str(CombateGuardado.guardar(a[0], a[1], a[2])) == var_to_str(CombateGuardado.guardar(b[0], b[1], b[2]))


func _por_el_disco(d: Dictionary) -> Dictionary:
	return bytes_to_var(var_to_bytes(d))


func prueba_se_carga_lo_mismo_que_habia() -> String:
	for semilla: int in [3, 8, 21]:
		var p: Array = _partida(semilla, 14)
		var d: Dictionary = CombateGuardado.cargar(_por_el_disco(CombateGuardado.guardar(p[0], p[1], p[2])))
		if d.is_empty():
			return "no se carga"
		if not _igual(p, [d["combate"], d["ia"], d["cuentas"]]):
			return "con la semilla %d no es la misma partida" % semilla
	return "bien"


func prueba_la_partida_sigue_igual() -> String:
	var p: Array = _partida(5, 11)
	var d: Dictionary = CombateGuardado.cargar(_por_el_disco(CombateGuardado.guardar(p[0], p[1], p[2])))
	var q: Array = [d["combate"], d["ia"], d["cuentas"]]
	for paso: int in 8:
		_jugar(p[0], p[1], 1)
		_jugar(q[0], q[1], 1)
		if not _igual(p, q):
			return "se separan en el turno %d" % paso
	return "bien"


func prueba_la_presa_sigue_siendo_la_misma_pieza() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(7, 0), "rey", N)
	var grillete: Pieza = t.colocar(Vector2i(3, 3), "grillete", B)
	grillete.presa = t.colocar(Vector2i(3, 5), "torre", N)
	var c := Combate.new(t)
	c.movidas_turno.append(grillete)
	var d: Dictionary = CombateGuardado.cargar(_por_el_disco(CombateGuardado.guardar(c, IARival.new(), null)))
	var c2: Combate = d["combate"]
	var g2: Pieza = c2.tablero.pieza_en(Vector2i(3, 3))
	if g2.presa != c2.tablero.pieza_en(Vector2i(3, 5)):
		return "la presa es otra pieza"
	return "bien" if c2.movidas_turno == [g2] else "lo movido este turno es otra pieza"


func prueba_otra_version_empieza_de_cero() -> String:
	return "bien" if CombateGuardado.cargar({}).is_empty() and CombateGuardado.cargar({"version": -1}).is_empty() else "carga algo que no vale"


func prueba_la_escena_guarda_y_sigue() -> String:
	var r := EstadoRun.nueva("fortaleza", 31)
	EstadoRun.actual = r
	r.elegir(0)
	var raiz: Node = (Engine.get_main_loop() as SceneTree).root
	var esc: CombateEscena = COMBATE.instantiate()
	raiz.add_child(esc)
	esc.combate.economia.guardar(B, "torre")
	esc.combate.desplegar(0, esc.combate.casillas_despliegue(0)[0])
	esc._guardar_partida()
	var oro: int = esc.combate.economia.oro[B]
	esc.free()
	var motivo: String = "bien"
	if r.partida.is_empty():
		motivo = "no queda guardada"
	else:
		r = EstadoRun.desde_dict(_por_el_disco(r.a_dict()))
		EstadoRun.actual = r
		esc = COMBATE.instantiate()
		raiz.add_child(esc)
		if esc.combate.tablero.casillas_de(B).size() != 2 or int(esc.combate.economia.oro[B]) != oro:
			motivo = "al volver no esta lo que habia"
		elif esc.gambits_activos != null:
			motivo = "vuelve a presentar el combate"
		else:
			esc.call("_al_terminar", B, Combate.MOTIVO_MATE)
			if not r.partida.is_empty():
				motivo = "al acabar sigue habiendo un combate a medias"
		esc.free()
	EstadoRun.actual = null
	Progreso.borrar()
	return motivo
