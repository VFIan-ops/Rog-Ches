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
#  Tras ganar sale antes el PREMIO: en un draft eliges tantos como
#  diga y COGER; un directo o un cofre se coge entero. Abajo, tu equipo:
#  piezas, cuantas cartas hay en tu mazo y tus gambits (pulsa uno para
#  ponerlo o quitarlo; se llevan tantos como huecos).
#
#  La TIENDA DE MEDALLAS sale aqui mismo: desde la eleccion de rey
#  (entre runs) y justo despues de vencer a un jefe. Ver Progreso.
#
#  Todo se monta en codigo: la escena es solo este Control.
# =========================================================

const COMBATE := "res://src/combate/combate.tscn"
const MENU := "res://src/menus/menu_principal.tscn"
const ORO := Ui.ORO
const CREMA := Ui.CREMA
const APAGADO := Ui.APAGADO
const NOMBRE_DIFICULTAD := {
	IARival.Dificultad.FACIL: "FÁCIL", IARival.Dificultad.NORMAL: "NORMAL", IARival.Dificultad.DIFICIL: "DIFÍCIL",
}

const TIPO := {"carta": ["CARTA", "CARTAS"], "pieza": ["PIEZA", "PIEZAS"], "gambit": ["GAMBIT", "GAMBITS"]}
const ADJ := {
	"comun": ["COMÚN", "COMUNES"], "rara": ["RARA", "RARAS"],
	"epica": ["ÉPICA", "ÉPICAS"], "legendaria": ["LEGENDARIA", "LEGENDARIAS"],
}
const COFRE := {"comun": "COFRE COMÚN", "rara": "COFRE RARO", "epica": "COFRE ÉPICO", "legendaria": "COFRE LEGENDARIO"}

static var rey_elegido: String = "estandar"
# El menu principal la abre directamente en la tienda de medallas.
static var abrir_en_tienda: bool = false
var _confirmando_abandono: bool = false

var _caja: VBoxContainer
var _elegidos: Array[int] = []   # en un draft, los que has marcado
var _coger: Button
var viendo_tienda: bool = false


func _ready() -> void:
	add_child(Ui.fondo())
	_caja = VBoxContainer.new()
	_caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caja.offset_left = 24
	_caja.offset_right = -24
	_caja.offset_top = 20
	_caja.offset_bottom = -20
	_caja.add_theme_constant_override("separation", 8)
	add_child(_caja)
	if not Progreso.cargado:
		Progreso.cargar()
	viendo_tienda = abrir_en_tienda
	abrir_en_tienda = false
	refrescar()


# Esc: de la tienda a la Encrucijada, y de ahi al menu.
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		if viendo_tienda:
			cerrar_tienda()
		else:
			ir_al_menu()


func ir_al_menu() -> void:
	Ui.ir_a(self, MENU)


# Cada cambio de pantalla deja el progreso guardado en disco.
func refrescar() -> void:
	Progreso.guardar()
	# Casi siempre se refresca desde un boton de la propia pantalla: liberarlo
	# con free() a mitad de su senal 'pressed' puede tumbar el juego. Se saca
	# del arbol ya (para que no se vea ni se encuentre) y se libera al acabar
	# el fotograma.
	for n: Node in _caja.get_children():
		_caja.remove_child(n)
		n.queue_free()
	var run: EstadoRun = EstadoRun.actual
	Sonido.musica(musica_de(run, viendo_tienda))
	if viendo_tienda:
		_pantalla_tienda(run)
		Guia.mostrar(self, "tienda")
	elif run == null or not run.activa:
		_pantalla_inicio(run)
		Guia.mostrar(self, "encrucijada")
	elif not run.premio.is_empty():
		_pantalla_premio(run)
		Guia.mostrar(self, "premio")
	else:
		_pantalla_run(run)
		Guia.mostrar(self, "encrucijada")


# ------------------------------------------------------------ sin run

# La musica: la tienda tiene la suya, y cuando toca jefe suena otra.
static func musica_de(run: EstadoRun, tienda: bool) -> String:
	if tienda:
		return "tienda"
	if run != null and run.activa and run.premio.is_empty() and run.toca_jefe():
		return "encrucijada_jefe"
	return "encrucijada"


func _pantalla_inicio(ultima: EstadoRun) -> void:
	_caja.add_child(Ui.texto("NUEVA RUN", 40, ORO, true))
	_caja.add_child(Ui.texto(tr("MEDALLAS: %d") % Progreso.medallas, 20, ORO, true))
	if ultima != null:
		var fin: String
		if ultima.ganada:
			fin = tr("¡RUN COMPLETADA! HAS VENCIDO A TODOS LOS JEFES")
		else:
			fin = tr("RUN TERMINADA: %d VICTORIAS") % ultima.victorias
		if ultima.medallas > 0:
			fin += "  -  " + txt_medallas(ultima.medallas, true)
		_caja.add_child(Ui.texto(fin, 22, CREMA, true))
	_caja.add_child(Ui.texto("ELIGE TU REY", 24, ORO, true))
	var fila := HFlowContainer.new()
	fila.alignment = FlowContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("h_separation", 10)
	fila.add_theme_constant_override("v_separation", 10)
	_caja.add_child(fila)
	if not rey_elegido in Progreso.reyes_desbloqueados:
		rey_elegido = "estandar"
	for id: String in _reyes_en_orden():
		if not id in Progreso.reyes_desbloqueados:
			continue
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
	var bloqueados: int = Catalogo.todos("reyes").size() - Progreso.reyes_desbloqueados.size()
	if bloqueados > 0:
		_caja.add_child(Ui.texto(tr("VENCE A UN JEFE O COMPRA SU REY CON MEDALLAS (%d BLOQUEADOS)") % bloqueados, 16, APAGADO, true))
	_caja.add_child(Ui.hueco())
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 20)
	_caja.add_child(botones)
	botones.add_child(Ui.boton("EMPEZAR RUN", empezar_run, "Empezar"))
	botones.add_child(Ui.boton("TIENDA DE MEDALLAS", abrir_tienda, "Tienda"))
	botones.add_child(Ui.boton("MENÚ", ir_al_menu, "Menu"))


func _elegir_rey(id: String) -> void:
	rey_elegido = id
	refrescar()


func empezar_run() -> void:
	EstadoRun.actual = EstadoRun.nueva(rey_elegido)
	refrescar()


# ------------------------------------------------------------ con run

func _pantalla_run(run: EstadoRun) -> void:
	var rey: ReyDef = Catalogo.rey(run.rey)
	var jefe: ReyDef = Catalogo.rey(run.jefe)
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 30)
	cabeza.alignment = BoxContainer.ALIGNMENT_CENTER
	_caja.add_child(cabeza)
	cabeza.add_child(Ui.texto(tr("TU REY: %s") % tr(rey.nombre).to_upper(), 20, CREMA))
	cabeza.add_child(Ui.texto(tr("JEFE %d: %s") % [run.nivel_jefe, tr(jefe.nombre).to_upper()], 20, ORO))
	cabeza.add_child(Ui.texto(tr("VICTORIAS: %d") % run.victorias, 20, CREMA))
	cabeza.add_child(Ui.texto(tr("MEDALLAS: %d") % Progreso.medallas, 20, ORO))
	var paso: String
	if run.toca_jefe():
		paso = tr("¡TOCA EL JEFE!")
	else:
		paso = tr("COMBATE %d DE %d ANTES DEL JEFE") % [run.combates + 1, run.combates_por_jefe()]
	_caja.add_child(Ui.texto(paso, 26, ORO, true))
	if not run.ultimo.is_empty() and String(run.ultimo["jefe"]) != "":
		var nombre: String = tr(Catalogo.rey(String(run.ultimo["jefe"])).nombre).to_upper()
		var aviso: String = tr("HAS VENCIDO A %s") % nombre
		if String(run.ultimo["desbloqueado"]) != "":
			aviso += ". " + tr("REY DESBLOQUEADO")
		if int(run.ultimo.get("medallas", 0)) > 0:
			aviso += ". " + txt_medallas(int(run.ultimo["medallas"]), true)
		_caja.add_child(Ui.texto(aviso, 18, CREMA, true))
	var fila := HBoxContainer.new()
	fila.name = "Rivales"
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 18)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_caja.add_child(fila)
	if not run.rival.is_empty():
		# cerraste a mitad de un combate: se vuelve a jugar contra el mismo
		var aviso := VBoxContainer.new()
		aviso.alignment = BoxContainer.ALIGNMENT_CENTER
		aviso.add_theme_constant_override("separation", 16)
		fila.add_child(aviso)
		aviso.add_child(Ui.texto(tr("TIENES UN COMBATE A MEDIAS CONTRA %s") % tr(String(run.rival["nombre"])).to_upper(), 22, CREMA, true))
		aviso.add_child(Ui.texto("EMPIEZA DE NUEVO, CONTRA EL MISMO RIVAL", 16, APAGADO, true))
		aviso.add_child(Ui.boton("VOLVER AL COMBATE", _volver_al_combate, "VolverCombate"))
	else:
		var ops: Array = run.opciones()
		for i: int in ops.size():
			fila.add_child(_ficha(ops[i], i))
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 8)
	_caja.add_child(pie)
	_montar_equipo(pie, run)
	# la tienda de medallas se abre al vencer a un jefe
	if not run.ultimo.is_empty() and String(run.ultimo["jefe"]) != "":
		var tb := Ui.boton("TIENDA DE MEDALLAS", abrir_tienda, "Tienda")
		tb.size_flags_vertical = Control.SIZE_SHRINK_END
		pie.add_child(tb)
	var menu := Ui.boton("MENÚ", ir_al_menu, "Menu")
	menu.custom_minimum_size = Vector2(110, 46)
	menu.size_flags_vertical = Control.SIZE_SHRINK_END
	pie.add_child(menu)
	var aband := Ui.boton("¿SEGURO? PULSA OTRA VEZ" if _confirmando_abandono else "ABANDONAR RUN", abandonar, "Abandonar")
	if _confirmando_abandono:
		aband.add_theme_color_override("font_color", Color(1, 0.5, 0.45))
	aband.size_flags_vertical = Control.SIZE_SHRINK_END
	pie.add_child(aband)


# Tu equipo: piezas, cartas del mazo y gambits (pulsar = poner o quitar).
func _montar_equipo(fila: Container, run: EstadoRun) -> void:
	fila.add_child(Ui.texto("TU EQUIPO", 16, ORO))
	var ps: Array[String] = run.piezas.duplicate()
	ps.sort_custom(func(a: String, b: String) -> bool: return Rivales.rango(a) < Rivales.rango(b))
	for p: String in ps:
		var ic := Ui.icono(load("res://assets/arte/piezas/%s_blancas.png" % p) as Texture2D, 34)
		ic.tooltip_text = tr(Catalogo.pieza(p).nombre)
		ic.mouse_filter = Control.MOUSE_FILTER_PASS
		fila.add_child(ic)
	var cartas := Ui.texto(tr("CARTAS: %d") % run.mazo.size(), 16, CREMA)
	cartas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(cartas)
	# los gambits en una fila que salta de linea: con muchos no se sale
	var gf := HFlowContainer.new()
	gf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gf.add_theme_constant_override("h_separation", 6)
	gf.add_theme_constant_override("v_separation", 4)
	fila.add_child(gf)
	fila = gf
	var gt := Ui.texto(tr("GAMBITS %d/%d") % [run.equipados.size(), run.huecos_gambit()], 16, ORO)
	gt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(gt)
	if run.gambits.is_empty():
		var nada := Ui.texto("NINGUNO", 16, APAGADO)
		nada.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fila.add_child(nada)
	for g: String in run.gambits:
		var gd: GambitDef = Catalogo.gambit(g)
		var b := Button.new()
		b.name = "Gambit_" + g
		b.text = gd.nombre.to_upper()
		b.toggle_mode = true
		b.button_pressed = g in run.equipados
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = tr(gd.descripcion)
		b.add_theme_font_size_override("font_size", 14)
		Ui.marco_dorado(b)
		b.pressed.connect(_equipar.bind(g))
		fila.add_child(b)


func _equipar(id: String) -> void:
	EstadoRun.actual.equipar(id)
	refrescar()


# ------------------------------------------------------------ el premio

func _pantalla_premio(run: EstadoRun) -> void:
	var pr: Dictionary = run.premio
	var draft: bool = String(pr["modo"]) == "draft"
	_elegidos.clear()
	_caja.add_child(Ui.texto("¡VICTORIA!", 40, ORO, true))
	var sub: String
	if draft:
		sub = tr("ELIGE %d") % int(pr["elegir"])
	elif String(pr["modo"]) == "cofre":
		sub = tr("%s: TE LLEVAS TODO") % tr(COFRE[String(pr["rareza"])])
	else:
		sub = tr("TE LLEVAS")
	if int(run.ultimo.get("medallas", 0)) > 0:
		sub += "  -  " + txt_medallas(int(run.ultimo["medallas"]), true)
	_caja.add_child(Ui.texto(sub, 24, CREMA, true))
	var fila := HFlowContainer.new()
	fila.name = "Premio"
	fila.alignment = FlowContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("h_separation", 12)
	fila.add_theme_constant_override("v_separation", 12)
	_caja.add_child(fila)
	var items: Array = pr["items"]
	for i: int in items.size():
		fila.add_child(_objeto(items[i], i, draft))
	_caja.add_child(Ui.hueco())
	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	_caja.add_child(pie)
	_coger = Ui.boton("COGER", coger, "Coger")
	_coger.disabled = draft
	pie.add_child(_coger)


# Un objeto del premio: icono (si es pieza), nombre en el color de su
# rareza y que es. La descripcion, al pasar el raton.
func _objeto(it: Dictionary, i: int, draft: bool) -> Button:
	var tipo: String = String(it["tipo"])
	var id: String = String(it["id"])
	var b := Button.new()
	b.name = "Objeto%d" % i
	b.custom_minimum_size = Vector2(190, 200)
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = draft
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	var rareza: String = ""
	var nombre: String = ""
	var desc: String = ""
	match tipo:
		"pieza":
			var pd: PiezaDef = Catalogo.pieza(id)
			rareza = pd.rareza
			nombre = tr(pd.nombre)
			desc = tr(pd.descripcion)
			b.icon = load("res://assets/arte/piezas/%s_blancas.png" % id) as Texture2D
		"carta":
			var cd: CartaDef = Catalogo.carta(id)
			rareza = cd.rareza
			nombre = tr(cd.nombre)
			desc = tr(cd.texto)
		"gambit":
			var gd: GambitDef = Catalogo.gambit(id)
			nombre = gd.nombre
			desc = tr(gd.descripcion)
	b.text = "%s\n%s" % [nombre.to_upper(), tr(cosa(tipo, rareza, false))]
	b.tooltip_text = desc
	b.add_theme_color_override("font_color", Rareza.COLOR.get(rareza, CREMA))
	b.add_theme_color_override("font_pressed_color", Rareza.COLOR.get(rareza, CREMA))
	if draft:
		b.toggled.connect(_marcar.bind(i))
		Ui.marco_dorado(b)
	return b


func _marcar(si: bool, i: int) -> void:
	if si and not i in _elegidos:
		_elegidos.append(i)
	elif not si:
		_elegidos.erase(i)
	var n: int = int(EstadoRun.actual.premio["elegir"])
	_coger.disabled = _elegidos.size() != n


func coger() -> void:
	var run: EstadoRun = EstadoRun.actual
	if run != null and run.cobrar(_elegidos.duplicate()):
		Sonido.efecto("premio")
		refrescar()


# "CARTAS RARAS", "PIEZA ÉPICA", "GAMBITS"... como clave de traduccion entera
# (en ingles el adjetivo va delante).
static func cosa(tipo: String, rareza: String, plural: bool) -> String:
	var k: int = 1 if plural else 0
	var t: String = String(TIPO.get(tipo, ["", ""])[k])
	if tipo == "gambit" or rareza == "":
		return t
	return "%s %s" % [t, ADJ[rareza][k]]


# Lo que promete el premio de un rival, en una linea.
static func describir_premio(rec: Dictionary) -> String:
	var txt: String = _premio_principal(rec)
	if int(rec.get("medallas", 0)) > 0:
		txt += "\n" + txt_medallas(int(rec["medallas"]), true)
	return txt


static func _premio_principal(rec: Dictionary) -> String:
	if not rec.has("modo"):
		return TranslationServer.translate("SU REY")
	match String(rec["modo"]):
		"draft":
			return TranslationServer.translate("ELIGE %d DE %d") % [int(rec["elegir"]), int(rec["opciones"])] + " " + TranslationServer.translate(cosa(String(rec["tipo"]), String(rec["rareza"]), true))
		"directo":
			var n: int = int(rec["cuantas"])
			return "%d %s" % [n, TranslationServer.translate(cosa(String(rec["tipo"]), String(rec["rareza"]), n > 1))]
		"cofre":
			return TranslationServer.translate(COFRE[String(rec["rareza"])])
	return ""


# La ficha de un rival: nombre, amenaza, dificultad, favoritas y gambits.
func _ficha(r: Dictionary, i: int) -> Control:
	var jefe: bool = bool(r["es_jefe"])
	var panel := PanelContainer.new()
	panel.name = "Ficha%d" % i
	panel.custom_minimum_size = Vector2(420 if jefe else 330, 0)
	var margen := MarginContainer.new()
	for lado: String in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 10)
	panel.add_child(margen)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	margen.add_child(col)
	col.add_child(Ui.texto(tr(String(r["nombre"])).to_upper(), 24, ORO, true))
	if jefe:
		var rey: ReyDef = Catalogo.rey(String(r["rey"]))
		var arriba := HBoxContainer.new()
		arriba.alignment = BoxContainer.ALIGNMENT_CENTER
		arriba.add_theme_constant_override("separation", 10)
		col.add_child(arriba)
		arriba.add_child(Ui.icono(_textura_rey(rey.id, Bando.NEGRAS), 64))
		var pas := Ui.texto(tr(rey.pasiva_txt), 14, CREMA)
		pas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pas.custom_minimum_size = Vector2(300, 0)
		arriba.add_child(pas)
	col.add_child(_amenaza(int(r["amenaza"]), jefe))
	col.add_child(Ui.texto(tr("JUEGA EN %s") % tr(NOMBRE_DIFICULTAD[int(r["dificultad"])]), 16, CREMA, true))
	col.add_child(Ui.texto("PIEZAS FAVORITAS", 15, ORO, true))
	var favs := HBoxContainer.new()
	favs.alignment = BoxContainer.ALIGNMENT_CENTER
	favs.add_theme_constant_override("separation", 6)
	col.add_child(favs)
	for p: String in r["favoritas"]:
		var ic := Ui.icono(load("res://assets/arte/piezas/%s_negras.png" % p) as Texture2D, 44)
		ic.tooltip_text = tr(Catalogo.pieza(p).nombre)
		ic.mouse_filter = Control.MOUSE_FILTER_PASS
		favs.add_child(ic)
	col.add_child(Ui.texto("GAMBITS", 15, ORO, true))
	if (r["gambits"] as Array).is_empty():
		col.add_child(Ui.texto("NINGUNO", 15, APAGADO, true))
	for g: String in r["gambits"]:
		var gd: GambitDef = Catalogo.gambit(g)
		var l := Ui.texto(gd.nombre.to_upper(), 16, CREMA, true)
		l.tooltip_text = tr(gd.descripcion)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		col.add_child(l)
	col.add_child(Ui.hueco())
	col.add_child(Ui.texto("PREMIO", 15, ORO, true))
	var premio := Ui.texto(describir_premio(r.get("recompensa", {})), 16, CREMA, true)
	premio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(premio)
	var b := Ui.boton("LUCHAR CONTRA EL JEFE" if jefe else "LUCHAR", luchar.bind(i), "Luchar")
	col.add_child(b)
	return panel


# Tres cuadros: llenos los de su amenaza.
func _amenaza(n: int, jefe: bool) -> Control:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 6)
	fila.add_child(Ui.texto("AMENAZA", 16, CREMA))
	for k: int in 3:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(16, 16)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.color = (Color(0.85, 0.2, 0.2) if jefe else ORO) if k < n else Color(0.3, 0.2, 0.22)
		fila.add_child(c)
	return fila


# ------------------------------------------------------------ tienda de medallas

func abrir_tienda() -> void:
	viendo_tienda = true
	refrescar()


func cerrar_tienda() -> void:
	viendo_tienda = false
	refrescar()


func _pantalla_tienda(run: EstadoRun) -> void:
	_caja.add_child(Ui.texto("TIENDA DE MEDALLAS", 36, ORO, true))
	_caja.add_child(Ui.texto(tr("MEDALLAS: %d") % Progreso.medallas, 24, CREMA, true))
	_caja.add_child(Ui.texto("LO QUE COMPRES ES TUYO PARA SIEMPRE: VA EN EL EQUIPO DE TODAS TUS RUNS", 16, APAGADO, true))
	var fila := HBoxContainer.new()
	fila.name = "Ofertas"
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 12)
	_caja.add_child(fila)
	var ofs: Array = Progreso.ver_ofertas()
	if ofs.is_empty():
		_caja.add_child(Ui.texto("YA LO TIENES TODO", 22, CREMA, true))
	for i: int in ofs.size():
		fila.add_child(_oferta(ofs[i], i, run))
	_caja.add_child(Ui.hueco())
	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_theme_constant_override("separation", 20)
	_caja.add_child(pie)
	var cambiar := Ui.boton(tr("CAMBIAR (%d)") % Progreso.PRECIO_CAMBIAR, _cambiar_ofertas, "Cambiar")
	cambiar.disabled = Progreso.medallas < Progreso.PRECIO_CAMBIAR
	pie.add_child(cambiar)
	pie.add_child(Ui.boton("VOLVER", cerrar_tienda, "Volver"))


func _oferta(o: Dictionary, i: int, run: EstadoRun) -> Control:
	var tipo: String = String(o["tipo"])
	var id: String = String(o["id"])
	var panel := PanelContainer.new()
	panel.name = "Oferta%d" % i
	panel.custom_minimum_size = Vector2(196, 0)
	var margen := MarginContainer.new()
	for lado: String in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 10)
	panel.add_child(margen)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	margen.add_child(col)
	var rareza: String = ""
	var nombre: String = ""
	var desc: String = ""
	var tex: Texture2D = null
	match tipo:
		"pieza":
			var pd: PiezaDef = Catalogo.pieza(id)
			rareza = pd.rareza
			nombre = tr(pd.nombre)
			desc = tr(pd.descripcion)
			tex = load("res://assets/arte/piezas/%s_blancas.png" % id) as Texture2D
		"carta":
			var cd: CartaDef = Catalogo.carta(id)
			rareza = cd.rareza
			nombre = tr(cd.nombre)
			desc = tr(cd.texto)
		"gambit":
			var gd: GambitDef = Catalogo.gambit(id)
			nombre = gd.nombre
			desc = tr(gd.descripcion)
		"rey":
			var rd: ReyDef = Catalogo.rey(id)
			nombre = tr(rd.nombre)
			desc = "%s\n%s" % [tr(rd.movimiento_txt), tr(rd.pasiva_txt)]
			tex = _textura_rey(id, Bando.BLANCAS)
	col.add_child(Ui.texto(cosa(tipo, rareza, false) if tipo != "rey" else "REY", 14, APAGADO, true))
	var icono := Ui.icono(tex, 72)
	col.add_child(icono)
	var l := Ui.texto(nombre.to_upper(), 18, Rareza.COLOR.get(rareza, CREMA), true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(176, 0)
	l.tooltip_text = desc
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(l)
	panel.tooltip_text = desc
	col.add_child(Ui.hueco())
	col.add_child(Ui.texto(txt_medallas(int(o["precio"]), false), 18, ORO, true))
	var b := Ui.boton("COMPRADO" if bool(o["comprado"]) else "COMPRAR", comprar.bind(i), "Comprar")
	b.custom_minimum_size = Vector2(176, 40)
	b.disabled = bool(o["comprado"]) or Progreso.medallas < int(o["precio"])
	col.add_child(b)
	return panel


func comprar(i: int) -> void:
	if Progreso.comprar(i, EstadoRun.actual):
		Sonido.efecto("desbloquear")
		refrescar()


func _cambiar_ofertas() -> void:
	if Progreso.cambiar_ofertas():
		refrescar()


func luchar(i: int) -> void:
	var run: EstadoRun = EstadoRun.actual
	if run != null and run.elegir(i):
		# Con el rival ya en disco: si cierras a mitad del combate, al volver
		# se repite contra el mismo (no se puede huir de el cerrando).
		Progreso.guardar()
		Ui.ir_a(self, COMBATE)


func _volver_al_combate() -> void:
	Ui.ir_a(self, COMBATE)


# Dos pulsaciones: la primera solo pregunta.
func abandonar() -> void:
	if not _confirmando_abandono:
		_confirmando_abandono = true
		refrescar()
		return
	_confirmando_abandono = false
	if EstadoRun.actual != null:
		EstadoRun.actual.perder()
	refrescar()


# ------------------------------------------------------------ piezas sueltas

# "+1 MEDALLA", "3 MEDALLAS"...
static func txt_medallas(n: int, ganadas: bool) -> String:
	var clave: String = ("+%d MEDALLA" if ganadas else "%d MEDALLA") if n == 1 else ("+%d MEDALLAS" if ganadas else "%d MEDALLAS")
	return TranslationServer.translate(clave) % n


# Por nivel y nombre, como el selector de la partida libre.
static func _reyes_en_orden() -> Array[String]:
	var ids: Array[String] = []
	for id: String in Catalogo.todos("reyes"):
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ra: ReyDef = Catalogo.rey(a)
		var rb: ReyDef = Catalogo.rey(b)
		return ra.nivel < rb.nivel if ra.nivel != rb.nivel else ra.nombre < rb.nombre)
	return ids


static func _textura_rey(id: String, bando: String) -> Texture2D:
	var ruta: String = "res://assets/arte/piezas/rey_%s.png" % bando
	if id != "estandar":
		ruta = "res://assets/arte/piezas/reyes/%s_%s.png" % [id, bando]
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta) else null
