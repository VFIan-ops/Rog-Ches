class_name Encrucijada
extends Control

# =========================================================
#  LA ENCRUCIJADA: la pantalla de la run.
#
#  Sin run: eliges rey (de los desbloqueados) y empiezas, o te vas a la
#  partida libre. Con run: arriba tu rey, el jefe que te espera y cuanto
#  falta; en medio, los rivales que se ofrecen (3, o el jefe solo cuando le
#  toca) con su amenaza, como juega, sus piezas favoritas y sus gambits.
#  "LUCHAR" lleva al combate con ese rival.
#
#  Todo se monta en codigo: la escena es solo este Control.
# =========================================================

const COMBATE := "res://src/combate/combate.tscn"
const ORO := Color(1, 0.85, 0.3)
const CREMA := Color(1, 0.95, 0.8)
const APAGADO := Color(0.45, 0.35, 0.38)
const NOMBRE_DIFICULTAD := {
	IARival.Dificultad.FACIL: "FÁCIL", IARival.Dificultad.NORMAL: "NORMAL", IARival.Dificultad.DIFICIL: "DIFÍCIL",
}

static var rey_elegido: String = "estandar"

var _caja: VBoxContainer


func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.231, 0.102, 0.122)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	_caja = VBoxContainer.new()
	_caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caja.offset_left = 24
	_caja.offset_right = -24
	_caja.offset_top = 20
	_caja.offset_bottom = -20
	_caja.add_theme_constant_override("separation", 14)
	add_child(_caja)
	refrescar()


func refrescar() -> void:
	for n: Node in _caja.get_children():
		n.free()
	var run: EstadoRun = EstadoRun.actual
	if run == null or not run.activa:
		_pantalla_inicio(run)
	else:
		_pantalla_run(run)


# ------------------------------------------------------------ sin run

func _pantalla_inicio(ultima: EstadoRun) -> void:
	_caja.add_child(_texto("ROGCHESS", 48, ORO, true))
	if ultima != null:
		var fin: String
		if ultima.ganada:
			fin = tr("¡RUN COMPLETADA! HAS VENCIDO A TODOS LOS JEFES")
		else:
			fin = tr("RUN TERMINADA: %d VICTORIAS") % ultima.victorias
		_caja.add_child(_texto(fin, 22, CREMA, true))
	_caja.add_child(_texto("ELIGE TU REY", 24, ORO, true))
	var fila := HFlowContainer.new()
	fila.alignment = FlowContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("h_separation", 10)
	fila.add_theme_constant_override("v_separation", 10)
	_caja.add_child(fila)
	if not rey_elegido in EstadoRun.reyes_desbloqueados:
		rey_elegido = "estandar"
	for id: String in EstadoRun.reyes_desbloqueados:
		var def: ReyDef = Catalogo.rey(id)
		var b := Button.new()
		b.name = "Rey_" + id
		b.text = tr(def.nombre).to_upper()
		b.icon = _textura_rey(id, Bando.BLANCAS)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(150, 110)
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.button_pressed = id == rey_elegido
		b.tooltip_text = "%s\n%s" % [tr(def.movimiento_txt), tr(def.pasiva_txt)]
		b.pressed.connect(_elegir_rey.bind(id))
		fila.add_child(b)
	var bloqueados: int = Catalogo.todos("reyes").size() - EstadoRun.reyes_desbloqueados.size()
	if bloqueados > 0:
		_caja.add_child(_texto(tr("VENCE A UN JEFE PARA DESBLOQUEAR SU REY (%d BLOQUEADOS)") % bloqueados, 16, APAGADO, true))
	_caja.add_child(_hueco())
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 20)
	_caja.add_child(botones)
	botones.add_child(_boton("EMPEZAR RUN", empezar_run, "Empezar"))
	botones.add_child(_boton("PARTIDA LIBRE", _partida_libre, "Libre"))


func _elegir_rey(id: String) -> void:
	rey_elegido = id
	refrescar()


func empezar_run() -> void:
	EstadoRun.actual = EstadoRun.nueva(rey_elegido)
	refrescar()


# Solo sale sin run activa, asi que el combate arranca en modo libre.
func _partida_libre() -> void:
	get_tree().change_scene_to_file(COMBATE)


# ------------------------------------------------------------ con run

func _pantalla_run(run: EstadoRun) -> void:
	var rey: ReyDef = Catalogo.rey(run.rey)
	var jefe: ReyDef = Catalogo.rey(run.jefe)
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 30)
	cabeza.alignment = BoxContainer.ALIGNMENT_CENTER
	_caja.add_child(cabeza)
	cabeza.add_child(_texto(tr("TU REY: %s") % tr(rey.nombre).to_upper(), 20, CREMA))
	cabeza.add_child(_texto(tr("JEFE %d: %s") % [run.nivel_jefe, tr(jefe.nombre).to_upper()], 20, ORO))
	cabeza.add_child(_texto(tr("VICTORIAS: %d") % run.victorias, 20, CREMA))
	var paso: String
	if run.toca_jefe():
		paso = tr("¡TOCA EL JEFE!")
	else:
		paso = tr("COMBATE %d DE %d ANTES DEL JEFE") % [run.combates + 1, run.combates_por_jefe()]
	_caja.add_child(_texto(paso, 26, ORO, true))
	if not run.ultimo.is_empty() and String(run.ultimo["jefe"]) != "":
		var nombre: String = tr(Catalogo.rey(String(run.ultimo["jefe"])).nombre).to_upper()
		var aviso: String = tr("HAS VENCIDO A %s") % nombre
		if String(run.ultimo["desbloqueado"]) != "":
			aviso += ". " + tr("REY DESBLOQUEADO")
		_caja.add_child(_texto(aviso, 18, CREMA, true))
	var fila := HBoxContainer.new()
	fila.name = "Rivales"
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 18)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_caja.add_child(fila)
	var ops: Array = run.opciones()
	for i: int in ops.size():
		fila.add_child(_ficha(ops[i], i))
	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	_caja.add_child(pie)
	pie.add_child(_boton("ABANDONAR RUN", abandonar, "Abandonar"))


# La ficha de un rival: nombre, amenaza, dificultad, favoritas y gambits.
func _ficha(r: Dictionary, i: int) -> Control:
	var jefe: bool = bool(r["es_jefe"])
	var panel := PanelContainer.new()
	panel.name = "Ficha%d" % i
	panel.custom_minimum_size = Vector2(420 if jefe else 330, 0)
	var margen := MarginContainer.new()
	for lado: String in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 14)
	panel.add_child(margen)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margen.add_child(col)
	col.add_child(_texto(tr(String(r["nombre"])).to_upper(), 26, ORO, true))
	if jefe:
		var rey: ReyDef = Catalogo.rey(String(r["rey"]))
		var arriba := HBoxContainer.new()
		arriba.alignment = BoxContainer.ALIGNMENT_CENTER
		arriba.add_theme_constant_override("separation", 10)
		col.add_child(arriba)
		arriba.add_child(_icono(_textura_rey(rey.id, Bando.NEGRAS), 64))
		var pas := _texto(tr(rey.pasiva_txt), 14, CREMA)
		pas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pas.custom_minimum_size = Vector2(300, 0)
		arriba.add_child(pas)
	col.add_child(_amenaza(int(r["amenaza"]), jefe))
	col.add_child(_texto(tr("JUEGA EN %s") % tr(NOMBRE_DIFICULTAD[int(r["dificultad"])]), 16, CREMA, true))
	col.add_child(_texto("PIEZAS FAVORITAS", 15, ORO, true))
	var favs := HBoxContainer.new()
	favs.alignment = BoxContainer.ALIGNMENT_CENTER
	favs.add_theme_constant_override("separation", 6)
	col.add_child(favs)
	for p: String in r["favoritas"]:
		var ic := _icono(load("res://assets/arte/piezas/%s_negras.png" % p) as Texture2D, 44)
		ic.tooltip_text = tr(Catalogo.pieza(p).nombre)
		ic.mouse_filter = Control.MOUSE_FILTER_PASS
		favs.add_child(ic)
	col.add_child(_texto("GAMBITS", 15, ORO, true))
	if (r["gambits"] as Array).is_empty():
		col.add_child(_texto("NINGUNO", 15, APAGADO, true))
	for g: String in r["gambits"]:
		var gd: GambitDef = Catalogo.gambit(g)
		var l := _texto(gd.nombre.to_upper(), 16, CREMA, true)
		l.tooltip_text = tr(gd.descripcion)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		col.add_child(l)
	col.add_child(_hueco())
	var b := _boton("LUCHAR CONTRA EL JEFE" if jefe else "LUCHAR", luchar.bind(i), "Luchar")
	col.add_child(b)
	return panel


# Tres cuadros: llenos los de su amenaza.
func _amenaza(n: int, jefe: bool) -> Control:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 6)
	fila.add_child(_texto("AMENAZA", 16, CREMA))
	for k: int in 3:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(16, 16)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.color = (Color(0.85, 0.2, 0.2) if jefe else ORO) if k < n else Color(0.3, 0.2, 0.22)
		fila.add_child(c)
	return fila


func luchar(i: int) -> void:
	var run: EstadoRun = EstadoRun.actual
	if run != null and run.elegir(i):
		get_tree().change_scene_to_file(COMBATE)


func abandonar() -> void:
	if EstadoRun.actual != null:
		EstadoRun.actual.perder()
	refrescar()


# ------------------------------------------------------------ piezas sueltas

func _texto(t: String, tam: int, color: Color, centrado: bool = false) -> Label:
	var l := Label.new()
	l.text = tr(t)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if centrado:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _boton(t: String, al_pulsar: Callable, nombre: String) -> Button:
	var b := Button.new()
	b.name = nombre
	b.text = tr(t)
	b.custom_minimum_size = Vector2(200, 46)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(al_pulsar)
	return b


func _icono(tex: Texture2D, lado: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = Vector2(lado, lado)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return r


func _hueco() -> Control:
	var h := Control.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func _textura_rey(id: String, bando: String) -> Texture2D:
	var ruta: String = "res://assets/arte/piezas/rey_%s.png" % bando
	if id != "estandar":
		ruta = "res://assets/arte/piezas/reyes/%s_%s.png" % [id, bando]
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta) else null
