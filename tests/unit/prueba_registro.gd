extends RefCounted

# El registro de la partida (Registro) y su panel (PanelRegistro).

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _combate() -> Combate:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(4, 0), "rey", N)
	t.colocar(Vector2i(0, 7), "torre", B)
	t.colocar(Vector2i(0, 3), "peon", N)
	var c := Combate.new(t)
	c.azar.seed = 3
	c.tienda = Tienda.new(3)
	c.registro = Registro.new(c)
	c.empezar()
	return c


func _textos(c: Combate) -> Array:
	return c.registro.lineas.map(func(l: Dictionary) -> String: return l["texto"])


func prueba_apunta_jugadas_y_capturas() -> String:
	var c := _combate()
	c.jugar(Vector2i(0, 7), Vector2i(0, 3))
	var ultima: Dictionary = c.registro.lineas.back()
	if ultima["texto"] != "Torre A1 > A5: captura Peón" or ultima["de"] != B:
		return "apunta %s" % ultima
	return "bien"


func prueba_dice_de_que_cae_una_pieza() -> String:
	var c := _combate()
	c.tablero.capturar(Vector2i(0, 3), TableroEstado.CausaBaja.VENENO)
	c.tablero.explotar(Vector2i(0, 7))
	c.tablero.mover(Vector2i(4, 7), Vector2i(4, 6))
	var esperado: Array = ["Peón A5: veneno", "Torre A1: explosión", "Rey E1 > E2"]
	var hay: Array = _textos(c).slice(-3)
	return "bien" if hay == esperado else "apunta %s" % [hay]


func prueba_apunta_cartas_y_despliegues() -> String:
	var c := _combate()
	c.economia.guardar(B, "torre")
	c.desplegar(0, Vector2i(3, 7))
	c.economia.guardar_carta(B, "tesoro_real")
	c.usar_carta(0)
	for texto: String in ["Despliega Torre en D1", "Usa la carta Tesoro Real", "+30 de oro"]:
		if not texto in _textos(c):
			return "falta '%s' en %s" % [texto, _textos(c)]
	return "bien"


func prueba_la_niebla_no_se_cuenta() -> String:
	var c := _combate()
	for x: int in 8:
		for y: int in 3:
			c.tablero.niebla[Vector2i(x, y)] = true
	c.tablero.mover(Vector2i(4, 0), Vector2i(5, 0))
	c.tablero.mover(Vector2i(5, 0), Vector2i(6, 0))
	var nieblas: int = _textos(c).count(Registro.NIEBLA)
	return "bien" if nieblas == 1 and _textos(c).size() == nieblas else "apunta %s" % [_textos(c)]


func prueba_las_disfrazadas_no_tienen_nombre() -> String:
	var c := _combate()
	c.poner_gambits(N, ["hypnosis"])
	c.tablero.mover(Vector2i(0, 3), Vector2i(0, 4))
	return "bien" if _textos(c).back() == "Pieza A5 > A4" else "apunta %s" % _textos(c).back()


func prueba_no_crece_sin_fin() -> String:
	var c := _combate()
	for i: int in Registro.TOPE + 20:
		c.aviso.emit("AVISO %d" % i, B)
	if c.registro.lineas.size() != Registro.TOPE:
		return "guarda %d" % c.registro.lineas.size()
	return "bien" if _textos(c).back() == "Aviso %d" % (Registro.TOPE + 19) else "se quedan las antiguas"


func prueba_se_guarda_con_la_partida() -> String:
	var c := _combate()
	c.jugar(Vector2i(0, 7), Vector2i(0, 3))
	var ia := IARival.new(IARival.Dificultad.FACIL)
	ia.preparar(c)
	var d: Dictionary = bytes_to_var(var_to_bytes(CombateGuardado.guardar(c, ia, null)))
	var otro: Combate = CombateGuardado.cargar(d)["combate"]
	if _textos(otro) != _textos(c):
		return "vuelve %s" % [_textos(otro)]
	otro.tablero.mover(Vector2i(4, 7), Vector2i(4, 6))
	return "bien" if otro.registro.lineas.size() == c.registro.lineas.size() + 1 else "al volver ya no apunta"


func prueba_el_panel_cede_a_la_ficha() -> String:
	var esc: CombateEscena = (load("res://src/combate/combate.tscn") as PackedScene).instantiate()
	esc.rival_al_azar = false
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var panel: PanelRegistro = esc.hud.registro
	var motivo: String = "bien"
	esc.ficha.vacia()
	if panel.visible:
		motivo = "empieza abierto"
	esc.combate.aviso.emit("PRUEBA <1>", B)
	panel.alternar()
	if motivo == "bien" and not panel.visible:
		motivo = "su icono no lo abre"
	if motivo == "bien" and not "Prueba <1>" in panel.texto():
		motivo = "no pone lo apuntado"
	esc.ficha.pieza("torre")
	if motivo == "bien" and panel.visible:
		motivo = "tapa la ficha de lo que senala el raton"
	esc.ficha.vacia()
	if motivo == "bien" and not panel.visible:
		motivo = "no vuelve al apartar el raton"
	panel.alternar()
	if motivo == "bien" and panel.visible:
		motivo = "no se cierra"
	PanelRegistro.abierto = false
	esc.free()
	return motivo


# Escucha al tablero y a la vez lo guarda: no pueden retenerse el uno al otro.
func prueba_se_va_con_su_partida() -> String:
	var c := _combate()
	var tablero: WeakRef = weakref(c.tablero)
	var registro: WeakRef = weakref(c.registro)
	c = null
	return "bien" if tablero.get_ref() == null and registro.get_ref() == null else "se quedan en memoria"
