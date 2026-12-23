extends RefCounted

# Arrastrar las piezas del inventario y del tablero (ArrastrePieza).

const B := Bando.BLANCAS
const N := Bando.NEGRAS

var esc: CombateEscena
var arrastre: ArrastrePieza


func _montar() -> void:
	esc = (load("res://src/combate/combate.tscn") as PackedScene).instantiate()
	esc.rival_al_azar = false
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	var t := TableroEstado.new()
	t.colocar(Vector2i(3, 7), "rey", B)
	t.colocar(Vector2i(0, 7), "torre", B)
	t.colocar(Vector2i(4, 0), "rey", N)
	esc.nueva_partida(t)
	esc.combate.economia.guardar(B, "caballo")
	esc.inventario.abrir()
	arrastre = esc.hud.get_node("Arrastre")


func _acabar(motivo: String) -> String:
	esc.free()
	return motivo


func _centro(c: Vector2i) -> Vector2:
	return esc.tablero.get_global_transform_with_canvas() * (esc.tablero.origen(c) + Vector2.ONE * 30.0)


func _raton(boton: bool, donde: Vector2) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = boton
	ev.position = donde
	return ev


# Aprieta en una pieza del tablero o del inventario y lleva el raton alli.
func _arrastrar(desde: Vector2, hasta: Vector2, hueco: int = -1) -> void:
	arrastre._input(_raton(true, desde))
	if hueco >= 0:
		esc.inventario.huecos_de("piezas")[hueco].button_down.emit()
	else:
		esc.tablero._unhandled_input(_raton(true, desde))
	arrastre.mover(desde + (hasta - desde) * 0.5)
	arrastre.mover(hasta)


func _hueco(i: int) -> Vector2:
	return esc.inventario.huecos_de("piezas")[i].get_global_rect().get_center()


func prueba_del_inventario_a_su_casilla() -> String:
	_montar()
	_arrastrar(_hueco(0), _centro(Vector2i(3, 6)), 0)
	if not arrastre.arrastrando:
		return _acabar("no la coge")
	arrastre.soltar(_centro(Vector2i(3, 6)))
	var p: Pieza = esc.combate.tablero.pieza_en(Vector2i(3, 6))
	return _acabar("bien" if p != null and p.tipo == "caballo" and not arrastre.arrastrando else "no se despliega")


func prueba_soltarla_lejos_no_la_gasta() -> String:
	_montar()
	_arrastrar(_hueco(0), _centro(Vector2i(7, 2)), 0)
	arrastre.soltar(_centro(Vector2i(7, 2)))
	var bien: bool = esc.combate.economia.items(B) == ["caballo"] and esc.inventario.seleccion == -1 \
		and esc.combate.tablero.casillas_de(B).size() == 2
	return _acabar("bien" if bien else "se gasta o se queda elegida")


func prueba_soltarla_en_vender_la_vende() -> String:
	_montar()
	var oro: int = esc.combate.economia.oro[B]
	var vender: Vector2 = esc.inventario.boton_vender().get_global_rect().get_center()
	_arrastrar(_hueco(0), vender, 0)
	arrastre.soltar(vender)
	return _acabar("bien" if esc.combate.economia.items(B).is_empty() and int(esc.combate.economia.oro[B]) > oro else "no se vende")


func prueba_una_del_tablero_a_su_jugada() -> String:
	_montar()
	_arrastrar(_centro(Vector2i(0, 7)), _centro(Vector2i(0, 3)))
	arrastre.soltar(_centro(Vector2i(0, 3)))
	var p: Pieza = esc.combate.tablero.pieza_en(Vector2i(0, 3))
	return _acabar("bien" if p != null and p.tipo == "torre" else "no se mueve")


func prueba_donde_no_puede_vuelve() -> String:
	_montar()
	_arrastrar(_centro(Vector2i(0, 7)), _centro(Vector2i(4, 4)))
	arrastre.soltar(_centro(Vector2i(4, 4)))
	var bien: bool = esc.combate.tablero.pieza_en(Vector2i(0, 7)) != null and esc.tablero.seleccion == TableroVista.SIN_CASILLA \
		and esc.combate.turno.normales == 1
	return _acabar("bien" if bien else "se mueve, se queda elegida o gasta el movimiento")


# Sin apartar el raton sigue siendo un toque: queda elegida.
func prueba_un_toque_la_elige() -> String:
	_montar()
	var c := Vector2i(0, 7)
	arrastre._input(_raton(true, _centro(c)))
	esc.tablero._unhandled_input(_raton(true, _centro(c)))
	arrastre.mover(_centro(c) + Vector2(3, 2))
	arrastre._input(_raton(false, _centro(c) + Vector2(3, 2)))
	return _acabar("bien" if esc.tablero.seleccion == c else "un toque ya no la elige")


func prueba_en_el_turno_rival_no_se_coge() -> String:
	_montar()
	esc.tablero.bandos_humanos = [B] as Array[String]
	esc.combate.terminar_turno()
	_arrastrar(_centro(Vector2i(0, 7)), _centro(Vector2i(0, 3)))
	return _acabar("bien" if not arrastre.arrastrando else "la coge en el turno del rival")


func _mano() -> FxArrastre:
	return arrastre.get_node("Mano")


# Se balancea y crece en la mano, pero en su casilla queda como estaba.
func prueba_vuelve_derecha_y_a_su_tamano() -> String:
	_montar()
	var c := Vector2i(0, 7)
	var s: Sprite2D = esc.tablero.sprite_en(c)
	var escala: Vector2 = s.scale
	_arrastrar(_centro(c), _centro(Vector2i(4, 4)))
	for i: int in 12:
		_mano()._process(1.0 / 60.0)
	if s.rotation == 0.0 or s.position == esc.tablero.pos_pieza(c):
		return _acabar("no cuelga de la mano")
	arrastre.soltar(_centro(Vector2i(4, 4)))
	_mano()._acabar_vuelo()
	Fx.parar_rebote(s)
	var bien: bool = s.rotation == 0.0 and s.scale.is_equal_approx(escala) and s.position == esc.tablero.pos_pieza(c) and s.z_index == 0
	return _acabar("bien" if bien else "se queda torcida, grande o fuera de su sitio")


func prueba_coger_otra_vez_a_mitad_de_la_vuelta() -> String:
	_montar()
	var c := Vector2i(0, 7)
	var s: Sprite2D = esc.tablero.sprite_en(c)
	var escala: Vector2 = s.scale
	for i: int in 2:
		_arrastrar(_centro(c), _centro(Vector2i(4, 4)))
		_mano()._process(1.0 / 60.0)
		arrastre.soltar(_centro(Vector2i(4, 4)))
	_mano()._acabar_vuelo()
	Fx.parar_rebote(s)
	return _acabar("bien" if s.scale.is_equal_approx(escala) and s.rotation == 0.0 else "se acumula: %s" % s.scale)


func prueba_la_desplegada_cae_desde_la_mano() -> String:
	_montar()
	_arrastrar(_hueco(0), _centro(Vector2i(3, 6)) + Vector2(20, -20), 0)
	var ranura: RanuraInventario = esc.inventario.huecos_de("piezas")[0].get_node("Ranura")
	if not ranura.en_mano:
		return _acabar("la ranura no ensena que va en la mano")
	var mano: Vector2 = _mano().desde_donde_cae()
	arrastre.soltar(_centro(Vector2i(3, 6)) + Vector2(20, -20))
	var s: Sprite2D = esc.tablero.sprite_en(Vector2i(3, 6))
	var bien: bool = s != null and s.position == mano and not ranura.en_mano and esc.tablero.cae_desde == TableroVista.SIN_CAIDA
	return _acabar("bien" if bien else "no cae desde la mano")


func prueba_si_acaba_el_turno_se_suelta() -> String:
	_montar()
	_arrastrar(_centro(Vector2i(0, 7)), _centro(Vector2i(0, 3)))
	esc.tablero.cancelar_seleccion()
	arrastre._process(0.0)
	return _acabar("bien" if not arrastre.arrastrando and not _mano().en_mano else "se queda en la mano")
