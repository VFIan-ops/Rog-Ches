extends RefCounted

# Cartas, tanda 2 (fase 6d2): efectos que duran turnos, tienda, cementerio,
# turnos perdidos y el rival usando cartas.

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


func _usar(c: Combate, id: String, objetivo: Vector2i = Vector2i(-1, -1)) -> bool:
	c.economia.guardar_carta(c.turno.bando, id)
	return c.usar_carta(c.economia.cartas[c.turno.bando].size() - 1, objetivo)


# Pasa hasta el siguiente turno de las blancas.
func _vuelta(c: Combate) -> void:
	c.terminar_turno()
	if c.turno.bando == N:
		c.terminar_turno()


func prueba_regateador_rebaja_tu_proximo_turno() -> String:
	var c := _combate()
	if not _usar(c, "buen_regateador"):
		return "no se usa"
	if c.tienda.descuento != 0.0:
		return "rebaja ya este turno"
	_vuelta(c)
	if not is_equal_approx(c.tienda.descuento, 0.25):
		return "el siguiente turno el descuento es %s" % c.tienda.descuento
	_vuelta(c)
	return "bien" if c.tienda.descuento == 0.0 else "la rebaja no se acaba"


func prueba_regateador_magistral_ya() -> String:
	var c := _combate()
	_usar(c, "regateador_magistral")
	return "bien" if is_equal_approx(c.tienda.descuento, 0.5) else "descuento %s" % c.tienda.descuento


func prueba_broche_se_acumula() -> String:
	var c := _combate()
	c.tienda.huecos[0] = "torre"
	var base: int = c.tienda.precio(0)
	_usar(c, "broche_del_constructor")
	_usar(c, "broche_del_constructor")
	var esperado: int = maxi(1, base - Cartas.BROCHE_REBAJA * 2)
	return "bien" if c.tienda.precio(0) == esperado else "precio %d, no %d" % [c.tienda.precio(0), esperado]


func prueba_tributo_presta_y_cobra() -> String:
	var c := _combate()
	c.economia.oro[B] = 10
	_usar(c, "tributo_forzoso")
	if int(c.economia.oro[B]) != 10 + Cartas.TRIBUTO_PRESTAMO:
		return "prestamo: oro %d" % c.economia.oro[B]
	_vuelta(c)
	_vuelta(c)
	var esperado: int = 10 + Cartas.TRIBUTO_PRESTAMO - Cartas.TRIBUTO_DEVOLUCION
	return "bien" if int(c.economia.oro[B]) == esperado else "oro %d, no %d" % [c.economia.oro[B], esperado]


func prueba_mercader_regala_una_legendaria() -> String:
	var c := _combate()
	c.economia.oro[B] = 0
	_usar(c, "mercader_de_sombras")
	var id: String = c.tienda.huecos[0]
	if Catalogo.pieza(id).rareza != Rareza.LEGENDARIA or c.tienda.precio(0) != 0:
		return "hueco %s a %d" % [id, c.tienda.precio(0)]
	_vuelta(c)
	if c.tienda.huecos[0] != id:
		return "el regalo desaparece al tirar"
	return "bien" if c.tienda.comprar(0, c.economia, B) else "no se puede coger gratis"


func prueba_pieza_clave_da_oro() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	var c := _combate(t)
	c.economia.oro[B] = 0
	_usar(c, "pieza_clave", Vector2i(0, 6))
	_vuelta(c)
	return "bien" if int(c.economia.oro[B]) == Cartas.PIEZA_CLAVE_ORO else "oro %d" % c.economia.oro[B]


func prueba_carronero_cobra_por_el_veneno() -> String:
	var t := _tablero()
	var v: Pieza = t.colocar(Vector2i(0, 1), "torre", N)
	v.veneno = 1
	var c := _combate(t)
	c.economia.oro[B] = 0
	_usar(c, "carronero")
	_vuelta(c)
	if t.pieza_en(Vector2i(0, 1)) != null:
		return "el veneno no la mata"
	return "bien" if int(c.economia.oro[B]) == Cartas.CARRONERO_ORO else "oro %d" % c.economia.oro[B]


func prueba_cazarrecompensas_paga_la_captura() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 7), "torre", B)
	t.colocar(Vector2i(0, 2), "caballo", N)
	var c := _combate(t)
	c.economia.oro[B] = 0
	_usar(c, "cazarrecompensas")
	if not t.pieza_en(Vector2i(0, 2)).recompensa:
		return "no marca la pieza"
	c.jugar(Vector2i(0, 7), Vector2i(0, 2))
	var precio: int = Catalogo.pieza("caballo").precio
	return "bien" if int(c.economia.oro[B]) == precio else "oro %d, no %d" % [c.economia.oro[B], precio]


func prueba_peon_rapido_avanza_dos() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 6), "peon", B)
	var c := _combate(t)
	_usar(c, "peon_rapido")
	return "bien" if Vector2i(1, 4) in Movimientos.legales(t, Vector2i(1, 6)) else "no puede avanzar dos"


func prueba_campo_encantado_corta_las_diagonales() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 2), "alfil", N)
	var c := _combate(t)
	_usar(c, "campo_encantado")
	return "bien" if Movimientos.legales(t, Vector2i(2, 2)).is_empty() else "el alfil rival sigue moviendo"


func prueba_regla_flexible_un_paso_a_cualquier_lado() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 5), "torre", B)
	var c := _combate(t)
	_usar(c, "regla_flexible")
	if not Vector2i(2, 4) in c.jugadas(Vector2i(1, 5)):
		return "la torre no da el paso en diagonal"
	c.terminar_turno()
	return "bien" if not Vector2i(2, 4) in Movimientos.legales(t, Vector2i(1, 5)) else "dura mas de un turno"


func prueba_infiltracion_atraviesa() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 6), "alfil", B)
	t.colocar(Vector2i(2, 5), "peon", B)
	var c := _combate(t)
	_usar(c, "infiltracion_del_alfil")
	return "bien" if Vector2i(3, 4) in Movimientos.legales(t, Vector2i(1, 6)) else "el alfil no atraviesa"


func prueba_asalto_mueve_otra_pieza() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(7, 6), "torre", B)
	var c := _combate(t)
	_usar(c, "asalto_coordinado")
	c.jugar(Vector2i(0, 6), Vector2i(0, 5))
	if c.turno.bando != B:
		return "el turno pasa tras la primera"
	if not c.jugadas(Vector2i(0, 5)).is_empty():
		return "la misma torre repite"
	return "bien" if c.jugar(Vector2i(7, 6), Vector2i(7, 5)) else "la otra no puede mover"


func prueba_lobo_alfa_corre_dos() -> String:
	var t := _tablero()
	t.colocar(Vector2i(1, 6), "lobo", B)
	var c := _combate(t)
	_usar(c, "lobo_alfa", Vector2i(1, 6))
	return "bien" if Vector2i(1, 4) in Movimientos.legales(t, Vector2i(1, 6)) else "el lobo no corre"


func prueba_torre_inamovible() -> String:
	var t := _tablero()
	var p: Pieza = t.colocar(Vector2i(0, 6), "torre", B)
	var c := _combate(t)
	_usar(c, "torre_inamovible", Vector2i(0, 6))
	return "bien" if p.protegida else "no queda protegida"


func prueba_tregua_nadie_captura() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(0, 2), "torre", N)
	var c := _combate(t)
	_usar(c, "tregua")
	if Vector2i(0, 2) in c.jugadas(Vector2i(0, 6)):
		return "las blancas capturan"
	c.terminar_turno()
	if Vector2i(0, 6) in c.jugadas(Vector2i(0, 2)):
		return "las negras capturan"
	c.terminar_turno()
	return "bien" if Vector2i(0, 2) in c.jugadas(Vector2i(0, 6)) else "la tregua no se acaba"


func prueba_cura_mas_cura_alrededor() -> String:
	var t := _tablero()
	var a: Pieza = t.colocar(Vector2i(1, 6), "torre", B)
	var b: Pieza = t.colocar(Vector2i(3, 5), "alfil", B)
	var lejos: Pieza = t.colocar(Vector2i(7, 2), "caballo", B)
	a.veneno = 2
	b.congelada = 2
	lejos.veneno = 2
	var c := _combate(t)
	_usar(c, "cura_mas", Vector2i(1, 6))
	return "bien" if a.veneno == 0 and b.congelada == 0 and lejos.veneno == 2 else "cura mal"


func prueba_cura_mas_mas_da_inmunidad() -> String:
	var t := _tablero()
	var a: Pieza = t.colocar(Vector2i(1, 6), "torre", B)
	a.veneno = 2
	var c := _combate(t)
	_usar(c, "cura_mas_mas")
	if a.veneno != 0 or not a.inmune:
		return "no cura o no da inmunidad"
	Habilidades.envenenar(a, 3)
	if a.veneno != 0:
		return "inmune pero se envenena"
	_vuelta(c)
	_vuelta(c)
	return "bien" if not a.inmune else "la inmunidad no se acaba"


func prueba_silencio_de_guerra() -> String:
	var c := _combate()
	_usar(c, "silencio_de_guerra")
	c.terminar_turno()
	c.economia.guardar_carta(N, "tesoro_real")
	if c.puede_usar_carta(0) == "":
		return "el rival puede usar cartas"
	c.terminar_turno()
	c.terminar_turno()
	if c.puede_usar_carta(0) == "":
		return "dura menos de dos turnos"
	c.terminar_turno()
	c.terminar_turno()
	return "bien" if c.puede_usar_carta(0) == "" else "no se acaba"


func prueba_lazaro_devuelve_la_ultima_caida() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	var c := _combate(t)
	if c.puede_usar_carta(-1) == "":
		return "indice raro"
	c.economia.guardar_carta(B, "lazaro")
	if c.puede_usar_carta(0) == "":
		return "se usa sin muertos"
	t.capturar(Vector2i(0, 6))
	if c.cementerio[B] != ["torre"]:
		return "cementerio %s" % [c.cementerio[B]]
	c.usar_carta(0)
	return "bien" if (c.cementerio[B] as Array).is_empty() and t.casillas_de(B).size() == 2 else "no vuelve"


func prueba_marcha_de_los_caidos() -> String:
	var t := _tablero()
	var c := _combate(t)
	c.cementerio[B] = ["peon", "caballo", "alfil"]
	_usar(c, "la_marcha_de_los_caidos")
	return "bien" if t.casillas_de(B).size() == 4 and (c.cementerio[B] as Array).is_empty() else "vuelven %d" % (t.casillas_de(B).size() - 1)


func prueba_reservas_infinitas() -> String:
	var t := _tablero()
	var c := _combate(t)
	_usar(c, "reservas_infinitas")
	_vuelta(c)
	_vuelta(c)
	return "bien" if t.casillas_de(B).size() == 3 else "piezas %d" % t.casillas_de(B).size()


func prueba_pacto_oscuro_pierde_el_turno() -> String:
	var t := _tablero()
	var c := _combate(t)
	_usar(c, "pacto_oscuro")
	var nueva: Vector2i = t.casillas_de(B)[0] if t.pieza_en(t.casillas_de(B)[0]).tipo != "rey" else t.casillas_de(B)[1]
	if Catalogo.pieza(t.pieza_en(nueva).tipo).rareza != Rareza.LEGENDARIA:
		return "no sale una legendaria"
	c.terminar_turno()   # negras
	c.terminar_turno()   # blancas se lo saltan: vuelven las negras
	return "bien" if c.turno.bando == N and int(c.turnos_perdidos[B]) == 0 else "turno de %s" % c.turno.bando


func prueba_fallo_critico() -> String:
	# Con cualquier semilla pasa una de las dos cosas.
	for semilla: int in 6:
		var t := _tablero()
		t.colocar(Vector2i(0, 6), "torre", B)
		var c := _combate(t)
		c.azar.seed = semilla
		_usar(c, "fallo_critico")
		var pierde: bool = int(c.turnos_perdidos[N]) == 1
		var explota: bool = t.pieza_en(Vector2i(0, 6)) == null
		if pierde == explota:
			return "semilla %d: pierde %s, explota %s" % [semilla, pierde, explota]
	return "bien"


func prueba_ventisca_congela_una_fila() -> String:
	var t := _tablero()
	var a: Pieza = t.colocar(Vector2i(0, 2), "torre", N)
	var b: Pieza = t.colocar(Vector2i(6, 2), "alfil", N)
	var otra: Pieza = t.colocar(Vector2i(6, 3), "alfil", N)
	var c := _combate(t)
	_usar(c, "ventisca", Vector2i(0, 2))
	return "bien" if a.congelada > 0 and b.congelada > 0 and otra.congelada == 0 else "congela mal"


func prueba_mejora_de_torre_bastion_aplasta() -> String:
	var t := _tablero()
	t.colocar(Vector2i(2, 4), "torre_bastion", B)
	t.colocar(Vector2i(2, 3), "caballo", N)
	t.colocar(Vector2i(2, 2), "torre", N)   # tapa el empujon
	var c := _combate(t)
	_usar(c, "mejora_de_torre_bastion")
	Habilidades.empujar_alrededor(c, Vector2i(2, 4), B)
	return "bien" if t.pieza_en(Vector2i(2, 3)) == null else "el caballo sigue"


func prueba_herencia_maldita() -> String:
	var c := _combate()
	c.economia.oro[B] = 0
	_usar(c, "herencia_maldita")
	var con: int = int(c.economia.oro[B])
	if con < 40 or con > 80:
		return "herencia %d" % con
	_vuelta(c)
	var ahora: int = int(c.economia.oro[B])
	return "bien" if ahora == con * 2 or ahora == 0 else "oro %d tras la moneda" % ahora


func prueba_el_rival_usa_y_compra_cartas() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	var v: Pieza = t.colocar(Vector2i(0, 1), "torre", N)
	v.veneno = 3
	var c := _combate(t)
	var ia := IARival.new(IARival.Dificultad.DIFICIL, 4)
	ia.preparar(c)
	if c.tienda_de(N) != ia.tienda:
		return "la tienda del rival no es la suya"
	c.terminar_turno()
	c.economia.guardar_carta(N, "cura")
	c.economia.guardar_carta(N, "herencia_maldita")   # de azar: no la usa
	if ia.usar_cartas(c) != 1:
		return "no usa la cura"
	if v.veneno != 0 or c.economia.cartas[N] != ["herencia_maldita"]:
		return "veneno %d, cartas %s" % [v.veneno, c.economia.cartas[N]]
	c.economia.oro[N] = 200
	ia.rng.seed = 1
	var compradas: int = 0
	for i: int in 10:
		ia.tienda.tirar(c.turno.numero)
		if not ia.comprar_sobre(c).is_empty():
			compradas += 1
	return "bien" if compradas > 0 else "nunca compra sobres"
