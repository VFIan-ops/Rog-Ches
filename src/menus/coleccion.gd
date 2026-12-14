class_name Coleccion
extends Control

# =========================================================
#  LA COLECCION: todo lo que hay en el juego, por pestanas (reyes, piezas,
#  cartas, gambits), y si lo tienes.
#
#  Cada cosa esta en uno de estos estados (Coleccion.estado):
#   - "tuyo": para siempre (rey desbloqueado o comprado con medallas),
#   - "run": en el equipo de la run en curso, pero no para siempre,
#   - "especial": una pieza que no sale en tienda (la dan las cartas),
#   - "bloqueado": aun no.
#  Lo bloqueado se ve apagado, pero se puede mirar: la ficha de la derecha
#  dice que hace y cuanto cuesta en la tienda de medallas.
#
#  Las piezas y las cartas van en la casilla de su rareza (CasillaRareza),
#  los gambits con su moneda y la ficha de una carta es su cara entera.
#
#  Se abre desde el menu principal; VOLVER o Esc vuelven.
#
#  ANTES DE CADA COMBATE de la run se abre PREPARANDO: abajo, tu
#  configuracion (favoritas, mazo y gambits) y EMPEZAR COMBATE en vez de
#  VOLVER. En la ficha de una pieza de tu equipo se marca como FAVORITA (la
#  estrella; tu tienda la ofrece mas) y en la de un gambit tuyo se equipa.
# =========================================================

const MENU := "res://src/menus/menu_principal.tscn"
const COMBATE := "res://src/combate/combate.tscn"
const PESTANAS := ["rey", "pieza", "carta", "gambit"]
const TITULO := {"rey": "REYES", "pieza": "PIEZAS", "carta": "CARTAS", "gambit": "GAMBITS"}
const COLUMNAS := 5

static var pestana: String = "rey"
# La abre la Encrucijada al elegir rival: se prepara el combate.
static var preparando: bool = false

var seleccion: String = ""
var _rejilla: GridContainer
var _ficha: VBoxContainer
var _cuenta: Label
var _botones_pestana: Dictionary = {}
var _configuracion: Label
var _accion: MarginContainer


func _ready() -> void:
	add_child(Ui.fondo())
	Sonido.musica("coleccion")
	if not Progreso.cargado:
		Progreso.cargar()
	if preparando and (EstadoRun.actual == null or EstadoRun.actual.rival.is_empty()):
		preparando = false
	var raiz := VBoxContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["left", "top"]:
		raiz.set("offset_" + lado, 20)
	for lado: String in ["right", "bottom"]:
		raiz.set("offset_" + lado, -20)
	raiz.add_theme_constant_override("separation", 10)
	add_child(raiz)

	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 10)
	raiz.add_child(cabeza)
	cabeza.add_child(Ui.texto("COLECCIÓN", 30, Ui.ORO))
	var sep := Control.new()
	sep.custom_minimum_size = Vector2(20, 0)
	cabeza.add_child(sep)
	for p: String in PESTANAS:
		var b := Ui.boton(TITULO[p], elegir_pestana.bind(p), "Pestana_" + p)
		b.custom_minimum_size = Vector2(130, 40)
		b.toggle_mode = true
		Ui.marco_dorado(b)
		cabeza.add_child(b)
		_botones_pestana[p] = b
	var hueco := Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabeza.add_child(hueco)
	_cuenta = Ui.texto("", 18, Ui.CREMA)
	_cuenta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabeza.add_child(_cuenta)

	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 14)
	raiz.add_child(cuerpo)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cuerpo.add_child(scroll)
	_rejilla = GridContainer.new()
	_rejilla.name = "Rejilla"
	_rejilla.columns = COLUMNAS
	_rejilla.add_theme_constant_override("h_separation", 8)
	_rejilla.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_rejilla)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 0)
	cuerpo.add_child(panel)
	# con scroll: una ficha larga no empuja el pie fuera de la pantalla. El
	# boton de favorita o de equipar, debajo y siempre a la vista.
	var columna := VBoxContainer.new()
	panel.add_child(columna)
	var desliza := ScrollContainer.new()
	desliza.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desliza.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(desliza)
	_accion = MarginContainer.new()
	for lado: String in ["left", "right", "bottom"]:
		_accion.add_theme_constant_override("margin_" + lado, 14)
	columna.add_child(_accion)
	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado: String in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 14)
	desliza.add_child(margen)
	_ficha = VBoxContainer.new()
	_ficha.name = "Ficha"
	_ficha.add_theme_constant_override("separation", 8)
	margen.add_child(_ficha)

	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(pie)
	if preparando:
		_configuracion = Ui.texto("", 18, Ui.CREMA)
		_configuracion.name = "Configuracion"
		_configuracion.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_configuracion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pie.add_child(_configuracion)
		var empezar := Ui.boton("EMPEZAR COMBATE", empezar_combate, "EmpezarCombate")
		empezar.custom_minimum_size = Vector2(260, 46)
		pie.add_child(empezar)
		_contar()
	else:
		pie.add_child(Ui.boton("VOLVER", volver, "Volver"))
	elegir_pestana(pestana)
	Guia.mostrar(self, "coleccion")


# Esc vuelve, salvo preparando: el rival ya esta elegido.
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE and not preparando:
		volver()


func volver() -> void:
	Ui.ir_a(self, MENU)


func empezar_combate() -> void:
	preparando = false
	Ui.ir_a(self, COMBATE)


# ------------------------------------------------------------ preparando

# La linea de abajo: favoritas, mazo y gambits que llevas.
func _contar() -> void:
	var run: EstadoRun = EstadoRun.actual
	_configuracion.text = "%s:  %s  ·  %s  ·  %s" % [tr("TU CONFIGURACIÓN"),
		tr("FAVORITAS %d/%d") % [run.favoritas.size(), EstadoRun.MAX_FAVORITAS],
		tr("MAZO %d") % run.mazo.size(),
		tr("GAMBITS %d/%d") % [run.equipados.size(), run.huecos_gambit()]]


# El boton de la ficha: marcar favorita (pieza) o equipar (gambit). Solo
# para lo que esta en tu equipo de la run.
func _boton_equipo(tipo: String, id: String) -> Button:
	var run: EstadoRun = EstadoRun.actual
	var b: Button
	if tipo == "pieza" and id in run.piezas:
		var es: bool = id in run.favoritas
		b = Ui.boton("QUITAR DE FAVORITAS" if es else "MARCAR COMO FAVORITA", _cambiar.bind(tipo, id), "Favorita")
		b.disabled = not es and run.favoritas.size() >= EstadoRun.MAX_FAVORITAS
	elif tipo == "gambit" and id in run.gambits:
		var lleva: bool = id in run.equipados
		b = Ui.boton("QUITAR" if lleva else "EQUIPAR", _cambiar.bind(tipo, id), "Equipar")
		b.disabled = not lleva and run.equipados.size() >= run.huecos_gambit()
	return b


func _cambiar(tipo: String, id: String) -> void:
	var run: EstadoRun = EstadoRun.actual
	var hecho: bool = run.marcar_favorita(id) if tipo == "pieza" else run.equipar(id)
	if not hecho:
		return
	Sonido.efecto("seleccionar")
	Progreso.guardar()
	elegir_pestana(pestana)
	mostrar(id)
	_contar()


func elegir_pestana(p: String) -> void:
	pestana = p
	for k: String in _botones_pestana:
		(_botones_pestana[k] as Button).set_pressed_no_signal(k == p)
	for n: Node in _rejilla.get_children():
		_rejilla.remove_child(n)
		n.queue_free()
	var ids: Array[String] = ids_de(p)
	var tengo: int = 0
	for id: String in ids:
		if estado(p, id) != "bloqueado":
			tengo += 1
		_rejilla.add_child(_casilla(p, id))
	_cuenta.text = tr("TIENES %d DE %d") % [tengo, ids.size()]
	mostrar(ids[0] if not ids.is_empty() else "")


# ------------------------------------------------------------ datos

# Todo lo de un tipo, por rareza (o nivel) y nombre.
static func ids_de(tipo: String) -> Array[String]:
	var carpeta: String = {"rey": "reyes", "pieza": "piezas", "carta": "cartas", "gambit": "gambits"}[tipo]
	var ids: Array[String] = []
	for id: String in Catalogo.todos(carpeta):
		if tipo == "carta" and not id in Cartas.IMPLEMENTADAS:
			continue
		if tipo == "gambit" and not id in Gambits.IMPLEMENTADOS:
			continue
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = _orden(tipo, a)
		var rb: int = _orden(tipo, b)
		return ra < rb if ra != rb else _nombre(tipo, a) < _nombre(tipo, b))
	return ids


static func _orden(tipo: String, id: String) -> int:
	match tipo:
		"rey":
			return Catalogo.rey(id).nivel
		"pieza":
			return Rareza.indice(Catalogo.pieza(id).rareza)
		"carta":
			return Rareza.indice(Catalogo.carta(id).rareza)
	return 0


static func _nombre(tipo: String, id: String) -> String:
	match tipo:
		"rey":
			return Catalogo.rey(id).nombre
		"pieza":
			return Catalogo.pieza(id).nombre
		"carta":
			return Catalogo.carta(id).nombre
		"gambit":
			return Catalogo.gambit(id).nombre
	return id


static func rareza_de(tipo: String, id: String) -> String:
	match tipo:
		"pieza":
			return Catalogo.pieza(id).rareza
		"carta":
			return Catalogo.carta(id).rareza
	return ""


static func estado(tipo: String, id: String) -> String:
	if tipo == "pieza" and not Catalogo.pieza(id).en_tienda:
		return "especial"
	if Progreso.tiene(tipo, id):
		return "tuyo"
	var run: EstadoRun = EstadoRun.actual
	if run != null and run.activa:
		var lista: Array = {"pieza": run.piezas, "carta": run.mazo, "gambit": run.gambits}.get(tipo, [])
		if id in lista:
			return "run"
	return "bloqueado"


static func textura(tipo: String, id: String) -> Texture2D:
	var ruta: String = ""
	match tipo:
		"rey":
			ruta = "res://assets/arte/piezas/rey_blancas.png" if id == "estandar" else "res://assets/arte/piezas/reyes/%s_blancas.png" % id
		"pieza":
			ruta = "res://assets/arte/piezas/%s_blancas.png" % id
		"carta":
			return Arte.carta(id)
		"gambit":
			return Arte.gambit(id)
	return load(ruta) as Texture2D if ruta != "" and ResourceLoader.exists(ruta) else null


# ------------------------------------------------------------ vista

func _casilla(tipo: String, id: String) -> Button:
	var b := Button.new()
	b.name = id
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(144, 100)
	Ui.marco_dorado(b)
	var bloqueado: bool = estado(tipo, id) == "bloqueado"
	# el dibujo arriba, centrado, y el nombre debajo
	var dibujo: Control
	match tipo:
		"pieza", "carta":
			var c := CasillaRareza.new()
			c.poner(rareza_de(tipo, id), textura(tipo, id), "lamina" if tipo == "carta" else "pieza")
			c.apagada = bloqueado
			dibujo = c
		_:
			var t := TextureRect.new()
			t.texture = textura(tipo, id)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			t.size = CasillaRareza.TAM
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if bloqueado:
				t.modulate = Color(0.5, 0.47, 0.5)
			dibujo = t
	dibujo.position = Vector2(roundf((144 - CasillaRareza.TAM.x) / 2.0), 6)
	b.add_child(dibujo)
	var run: EstadoRun = EstadoRun.actual
	if tipo == "pieza" and run != null and run.activa and id in run.favoritas:
		var estrella := TextureRect.new()
		estrella.name = "Estrella"
		estrella.texture = ArteRun.ESTRELLA
		estrella.position = dibujo.position + Vector2(CasillaRareza.TAM.x - 14, -2)
		estrella.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(estrella)
	var l := Ui.texto(tr(_nombre(tipo, id)).to_upper(), 13, Rareza.COLOR.get(rareza_de(tipo, id), Ui.CREMA), true)
	l.clip_text = true
	l.position = Vector2(6, 77)
	l.size = Vector2(132, 18)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bloqueado:
		l.modulate = Color(0.6, 0.55, 0.55)
	b.add_child(l)
	b.pressed.connect(mostrar.bind(id))
	return b


func mostrar(id: String) -> void:
	seleccion = id
	for n: Node in _rejilla.get_children():
		(n as Button).set_pressed_no_signal(n.name == id)
	for caja: Node in [_ficha, _accion]:
		for n: Node in caja.get_children():
			caja.remove_child(n)
			n.queue_free()
	if id == "":
		return
	var tipo: String = pestana
	var rareza: String = rareza_de(tipo, id)
	if tipo == "carta":
		# la cara entera ya dice nombre, rareza, duracion y que hace
		var cara := CaraCarta.new(0.5)
		cara.name = "Cara"
		cara.poner(id)
		cara.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_ficha.add_child(cara)
		_ficha.add_child(Ui.hueco())
		_ficha.add_child(_nota(tipo, id))
		return
	var tex: Texture2D = textura(tipo, id)
	if tex != null:
		var icono := Ui.icono(tex, 96)
		icono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_ficha.add_child(icono)
	var nombre := Ui.texto(tr(_nombre(tipo, id)).to_upper(), 24, Rareza.COLOR.get(rareza, Ui.ORO), true)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ficha.add_child(nombre)
	var que: String = Encrucijada.cosa(tipo, rareza, false) if tipo != "rey" else tr("REY DE NIVEL %d") % Catalogo.rey(id).nivel
	_ficha.add_child(Ui.texto(que, 15, Ui.APAGADO, true))
	var desc: String = ""
	match tipo:
		"rey":
			var r: ReyDef = Catalogo.rey(id)
			desc = "%s\n\n%s\n\n%s" % [tr(r.movimiento_txt), tr(r.pasiva_txt),
				tr("ORO: %d AL EMPEZAR, %d POR TURNO") % [r.oro_inicial, r.oro_turno]]
		"pieza":
			desc = tr(Catalogo.pieza(id).descripcion)
		"gambit":
			desc = tr(Catalogo.gambit(id).descripcion)
	var cuerpo := Ui.texto(desc, 15, Ui.CREMA)
	cuerpo.name = "Descripcion"
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.custom_minimum_size = Vector2(290, 0)
	_ficha.add_child(cuerpo)
	_ficha.add_child(Ui.hueco())
	_ficha.add_child(_nota(tipo, id))
	if preparando:
		var b := _boton_equipo(tipo, id)
		if b != null:
			_accion.add_child(b)


# Abajo de la ficha: si es tuyo, de la run, especial o como conseguirlo.
func _nota(tipo: String, id: String) -> Label:
	var est: String = estado(tipo, id)
	var nota: String
	match est:
		"tuyo":
			nota = tr("ES TUYO") if tipo == "rey" else tr("ES TUYO: VA EN TODAS TUS RUNS")
		"run":
			nota = tr("EN TU RUN ACTUAL")
		"especial":
			nota = tr("NO SALE EN LA TIENDA: LO DAN LAS CARTAS")
		_:
			nota = tr("BLOQUEADO") + "\n" + (tr("VENCE A ESTE REY COMO JEFE O CÓMPRALO POR %s") if tipo == "rey" else tr("CÓMPRALO EN LA TIENDA DE MEDALLAS POR %s")) % Encrucijada.txt_medallas(Progreso.precio(tipo, id), false)
	var l := Ui.texto(nota, 15, Ui.ORO if est != "bloqueado" else Ui.APAGADO, true)
	l.name = "Estado"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(290, 0)
	return l
