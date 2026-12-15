extends RefCounted

# Efectos visuales (fase 9c). Lo que se mira es que se crean y donde: que
# se vean bonitos lo dicen las capturas.

const ESCENA := preload("res://src/combate/combate.tscn")


func _arbol() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _montar(montaje: TableroEstado) -> CombateEscena:
	var esc: CombateEscena = ESCENA.instantiate()
	esc.rival_al_azar = false
	_arbol().root.add_child(esc)
	esc.nueva_partida(montaje)
	return esc


func _cuenta(capa: Node, nombre: String) -> int:
	var n: int = 0
	for h: Node in capa.get_children():
		var es: bool = (nombre == "Anillo" and h is Fx.Onda) or (nombre == "Destello" and h is Fx.Caja) or (nombre == "Estallido" and h is CPUParticles2D)
		if es and not h.is_queued_for_deletion():
			n += 1
	return n


func prueba_piezas_de_fx() -> String:
	var capa := Node2D.new()
	_arbol().root.add_child(capa)
	var e: CPUParticles2D = Fx.estallido(capa, Vector2(10, 10), Color.RED)
	var a: Node2D = Fx.anillo(capa, Vector2.ZERO, Color.WHITE)
	var d: Node2D = Fx.destello(capa, Rect2(0, 0, 64, 64), Color.WHITE)
	var motivo: String = "bien"
	if e.get_parent() != capa or not e.emitting or not e.one_shot:
		motivo = "el estallido no sale"
	elif a.get_parent() != capa or d.get_parent() != capa:
		motivo = "el anillo o el destello no salen"
	capa.free()
	return motivo


func prueba_temblor_vuelve_a_su_sitio() -> String:
	var n := Node2D.new()
	_arbol().root.add_child(n)
	n.position = Vector2(100, 50)
	Fx.temblor(n, 6.0)
	Fx.temblor(n, 6.0)   # dos seguidos: la base sigue siendo la de verdad
	var motivo: String = "bien"
	if not n.has_meta("pos_base") or n.get_meta("pos_base") != Vector2(100, 50):
		motivo = "no recuerda donde estaba"
	n.free()
	Fx.temblores = false
	var m := Node2D.new()
	_arbol().root.add_child(m)
	Fx.temblor(m, 6.0)
	if motivo == "bien" and m.has_meta("pos_base"):
		motivo = "tiembla con los temblores apagados"
	m.free()
	Fx.temblores = true
	return motivo


func prueba_desplegar_y_coronar_tienen_efecto() -> String:
	var esc := _montar(Montajes.inicio())
	var fx: Node2D = esc.tablero.capa_fx
	var motivo: String = "bien"
	esc.combate.economia.inventario[Bando.BLANCAS].append("reina")
	var sitio: Array[Vector2i] = Economia.casillas_despliegue(esc.combate.tablero, Bando.BLANCAS, "reina")
	esc.combate.desplegar(0, sitio[0])
	if _cuenta(fx, "Anillo") == 0:
		motivo = "desplegar no hace onda"
	elif Catalogo.pieza("reina").rareza in [Rareza.EPICA, Rareza.LEGENDARIA] and _cuenta(fx, "Estallido") == 0:
		motivo = "una pieza buena no saca chispas"
	esc.free()
	var t := TableroEstado.new(8, 8)
	t.colocar(Vector2i(3, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(0, 1), "peon", Bando.BLANCAS)
	t.colocar(Vector2i(7, 3), "rey", Bando.NEGRAS)
	esc = _montar(t)
	fx = esc.tablero.capa_fx
	esc.combate.jugar(Vector2i(0, 1), Vector2i(0, 0))
	if motivo == "bien" and _cuenta(fx, "Destello") == 0:
		motivo = "coronar no hace destello"
	esc.free()
	return motivo


func prueba_tormenta_y_jaque_tienen_efecto() -> String:
	var t := TableroEstado.new(8, 8)
	t.colocar(Vector2i(3, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(0, 7), "torre", Bando.BLANCAS)
	t.colocar(Vector2i(7, 1), "rey", Bando.NEGRAS)
	var esc := _montar(t)
	var fx: Node2D = esc.tablero.capa_fx
	var motivo: String = "bien"
	var casillas: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	esc.combate.tormenta.anillo_caido.emit(1, casillas)
	if _cuenta(fx, "Destello") < 2:
		motivo = "la tormenta no ilumina las casillas"
	else:
		esc.combate.jugar(Vector2i(0, 7), Vector2i(0, 1))   # jaque por la fila
		if _cuenta(fx, "Anillo") == 0:
			motivo = "el jaque no hace onda"
	esc.free()
	return motivo


func prueba_opcion_de_temblor() -> String:
	var p := PanelOpciones.new()
	_arbol().root.add_child(p)
	var c: Button = p.find_child("Temblor", true, false)
	var motivo: String = "bien"
	if c == null:
		motivo = "no esta la opcion"
	else:
		c.pressed.emit()
		if Fx.temblores:
			motivo = "apagarla no apaga los temblores"
	Fx.temblores = true
	p.free()
	return motivo


# Un rebote encima de otro empieza desde el tamano de verdad, y pararlo lo
# deja en ese tamano.
func prueba_rebote_sobre_rebote() -> String:
	var n := Node2D.new()
	_arbol().root.add_child(n)
	n.scale = Vector2(0.5, 0.5)
	Fx.rebote(n)
	n.scale = Vector2(0.56, 0.44)   # como a medio aplastar
	Fx.rebote(n)
	var base: Vector2 = n.get_meta("escala_base", Vector2.ZERO)
	n.scale = Vector2(0.56, 0.44)
	Fx.parar_rebote(n)
	var ok: bool = base == Vector2(0.5, 0.5) and n.scale == Vector2(0.5, 0.5) and not n.has_meta("rebote")
	n.free()
	return "bien" if ok else "el rebote vuelve a %s" % base
