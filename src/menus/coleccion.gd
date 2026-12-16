class_name Coleccion
extends Control

# =========================================================
#  LA COLECCION: todo lo que hay en el juego, por pestanas (reyes, piezas,
#  cartas, gambits), y si lo tienes.
#
#  Cada cosa esta en uno de estos estados (Coleccion.estado):
#   - "tuyo": para siempre (rey desbloqueado o comprado con medallas),
#   - "run": en el equipo de la run que consulta esta vista,
#   - "guardada": carta de ese equipo que está fuera del mazo,
#   - "bloqueado": aun no.
#  Lo bloqueado se ve apagado y con candado, pero se puede mirar.
#
#  A la izquierda, sobre el tapete, las casillas (CeldaColeccion): las
#  piezas en una fila por rareza y las cartas de una rareza cada vez. A la
#  derecha, la ficha de lo que tenga el raton encima (FichaColeccion) y,
#  debajo, lo que llevas en la run o, sin run, cuanto tienes de todo.
#
#  Desde el menú principal se muestra el catálogo con el progreso permanente.
#  Dentro de la run se ven su equipo y las opciones que aún puede conseguir.
#
#  ANTES DE CADA COMBATE de la run se abre PREPARANDO: EMPEZAR COMBATE en
#  vez de la flecha. Tambien se puede editar desde el camino entre combates.
#  Un clic en una pieza de tu equipo la hace FAVORITA
#  (la estrella, una por rareza; tu tienda la ofrece mas) y en un gambit
#  tuyo lo equipa. Las cartas de la run entran o salen del mazo (8 comunes,
#  6 raras, 4 epicas y 2 legendarias: 20 en total). Las piezas especiales no
#  salen: no se pueden preparar.
# =========================================================

signal cerrada

const MENU := "res://src/menus/menu_principal.tscn"
const COMBATE := "res://src/combate/combate.tscn"
const PESTANAS := ["rey", "pieza", "carta", "gambit"]
const TITULO := {"rey": "Reyes", "pieza": "Piezas", "carta": "Cartas", "gambit": "Gambits"}

# Donde va cada casilla: la primera, el paso a la siguiente y cuantas por
# fila. Las piezas, una fila por rareza con su cinta encima.
const SITIO := {
	"rey": [Vector2(62, 147), Vector2(132, 138), 5],
	"pieza": [Vector2(62, 131), Vector2(81, 125), 8],
	"carta": [Vector2(57, 144), Vector2(95, 115), 7],
	"gambit": [Vector2(64, 144), Vector2(130, 116), 5],
}
const CABECERA := Rect2(62, 104, 400, 32)
const CUENTA := Rect2(600, 104, 102, 32)

static var pestana: String = "rey"
static var rareza_cartas: String = Rareza.COMUN
# La abre la Encrucijada al elegir rival: se prepara el combate.
static var preparando: bool = false
var encima: bool = false     # abierta sobre otra pantalla (BotonColeccion): volver la cierra
var edita_equipo: bool = false
var run: EstadoRun
var _prepara: bool

var seleccion: String = ""
var _carta_fijada: bool = false
var _tapete: Control      # lo que cambia con la pestana, menos las casillas
var _rejilla: Control
var _ficha: FichaColeccion
var _configuracion: Control
var _botones_pestana: Dictionary = {}


func _ready() -> void:
	if not encima:
		Sonido.musica("coleccion")
	if not Progreso.cargado:
		Progreso.cargar()
	if preparando and not encima:
		run = EstadoRun.actual
		_prepara = run != null and run.activa and not run.rival.is_empty()
		if not _prepara:
			preparando = false
			run = null
	if run != null and not run.activa:
		run = null
	edita_equipo = run != null and (_prepara or edita_equipo)
	add_child(ArteColeccion.dibujo(ArteColeccion.FONDO, Rect2(0, 0, 1152, 640)))
	_montar_cabeza()
	_tapete = _capa("Tapete")
	_rejilla = _capa("Rejilla")
	_ficha = FichaColeccion.new()
	_ficha.name = "Ficha"
	_ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ficha)
	_configuracion = _capa("Configuracion")
	elegir_pestana(pestana)
	Guia.mostrar(self, "coleccion")


func _capa(nombre: String) -> Control:
	var c := Control.new()
	c.name = nombre
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


# Volver (o empezar el combate), el titulo y las cuatro pestanas.
func _montar_cabeza() -> void:
	var x_titulo: float = 129.0
	if _prepara:
		var empezar := Ui.boton("EMPEZAR COMBATE", empezar_combate, "EmpezarCombate")
		empezar.add_theme_font_size_override("font_size", 15)
		empezar.position = Vector2(44, 30)
		empezar.custom_minimum_size = Vector2(186, 48)
		add_child(empezar)
		x_titulo = 250.0
	else:
		var atras := Ui.boton("", volver, "Volver")
		atras.custom_minimum_size = Vector2(48, 48)
		atras.position = Vector2(48, 30)
		for e: String in ["normal", "hover", "pressed", "hover_pressed"]:
			atras.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		var flecha := ArteColeccion.icono(ArteColeccion.ATRAS, Rect2(0, 0, 48, 48))
		atras.add_child(flecha)
		atras.mouse_entered.connect(func() -> void: flecha.modulate = Ui.BRILLO)
		atras.mouse_exited.connect(func() -> void: flecha.modulate = Color.WHITE)
		add_child(atras)
	var titulo: String = "COLECCIÓN DE LA RUN" if run != null else "COLECCIÓN"
	if _prepara:
		titulo = "PREPARA TU MAZO"
	add_child(ArteColeccion.rotulo(titulo, Rect2(x_titulo, 29, 475, 48), 30, Color("fdf3e3")))
	for i: int in PESTANAS.size():
		var p: String = PESTANAS[i]
		var b := _boton_placa(TITULO[p], elegir_pestana.bind(p), "Pestana_" + p, Rect2(615 + i * 124, 34, 119, 39), 13)
		b.add_child(ArteColeccion.icono(ArteColeccion.ICONO[p], Rect2(9, 7, 25, 25)))
		var l: Label = b.get_node("Texto")
		l.custom_minimum_size.x = 80
		l.size.x = 80
		l.position.x = 34
		_botones_pestana[p] = b


# Un boton con la placa de madera de la coleccion, en su sitio.
func _boton_placa(texto: String, al_pulsar: Callable, nombre: String, caja: Rect2, tam: int, fondo := Color.TRANSPARENT) -> Button:
	var b := Ui.boton("", al_pulsar, nombre)
	b.custom_minimum_size = caja.size
	b.position = caja.position
	for e: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.add_child(ArteColeccion.placa(Rect2(Vector2.ZERO, caja.size)))
	if fondo.a > 0.0:
		var c := ColorRect.new()
		c.color = fondo
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.position = Vector2(5, 5)
		c.size = caja.size - Vector2(10, 10)
		b.add_child(c)
	var l := ArteColeccion.rotulo(texto, Rect2(Vector2.ZERO, caja.size), tam, ArteColeccion.CREMA, true)
	l.name = "Texto"
	b.add_child(l)
	b.mouse_entered.connect(func() -> void: b.modulate = b.modulate.lerp(Color.WHITE, 0.5))
	b.mouse_exited.connect(_encender_botones)
	add_child(b)
	return b


# Esc vuelve, salvo preparando: el rival ya esta elegido.
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE and not _prepara:
		get_viewport().set_input_as_handled()
		volver()


func volver() -> void:
	if encima:
		cerrada.emit()
		return
	Ui.ir_a(self, MENU)


func empezar_combate() -> void:
	if not _prepara:
		return
	if not run.mazo_completo():
		Sonido.efecto("error")
		_contar("Completa el mazo: 8 comunes, 6 raras, 4 épicas y 2 legendarias.")
		return
	_prepara = false
	preparando = false
	Ui.ir_a(self, COMBATE)


# ------------------------------------------------------------ el equipo

# Si se puede editar el equipo, un clic elige el rey, cambia una favorita
# o cambia las cartas y gambits equipados. Lo bloqueado solo suena.
func pulsar(id: String) -> void:
	if pestana == "carta":
		_carta_fijada = true
	mostrar(id)
	if estado(pestana, id, run) == "bloqueado":
		Sonido.efecto("error")
		return
	if not edita_equipo:
		return
	match pestana:
		"carta":
			_marcar_carta(id)
			return
		"rey":
			if not run.cambiar_rey(id):
				return
		"pieza", "gambit":
			var es_pieza: bool = pestana == "pieza"
			if not id in (run.piezas if es_pieza else run.gambits):
				Sonido.efecto("error")
				return
			if not (run.marcar_favorita(id) if es_pieza else run.equipar(id)):
				Sonido.efecto("error")
				_contar("Quita antes un gambit.")
				return
	Sonido.efecto("seleccionar")
	Progreso.guardar()
	elegir_pestana(pestana)
	mostrar(id)


# Prepara el mazo: una carta de la run entra o sale de el, sin pasar de su
# cupo por rareza (8/6/4/2).
func _marcar_carta(id: String) -> void:
	if not id in run.cartas:
		Sonido.efecto("error")
		_contar("Esa carta no es de tu mazo en esta run.")
		return
	if not run.marcar_carta(id):
		Sonido.efecto("error")
		_contar("El mazo ya está lleno en esa rareza: quita una antes.")
		return
	Sonido.efecto("seleccionar")
	Progreso.guardar()
	elegir_pestana("carta", id)


# Abajo a la derecha: lo que llevas en la run o, sin run, cuanto tienes.
func _contar(aviso: String = "") -> void:
	_vaciar(_configuracion)
	var con_run: bool = run != null
	var lineas: Array = []
	if con_run:
		lineas = [["Favoritos", "%d/%d" % [run.favoritas.size(), EstadoRun.MAX_FAVORITAS]],
			["Mazo cartas", "%d/%d" % [run.mazo.size(), EstadoRun.total_mazo()]],
			["Gambits", "%d/%d" % [run.equipados.size(), run.huecos_gambit()]]]
	else:
		for p: String in PESTANAS:
			var ids: Array[String] = ids_de(p)
			lineas.append([TITULO[p], "%d/%d" % [tengo(p, ids), ids.size()]])
	_configuracion.add_child(ArteColeccion.dibujo(ArteColeccion.CINTA, Rect2(824, 483, 218, 29)))
	_configuracion.add_child(ArteColeccion.rotulo("Tu configuración" if con_run else "Lo que tienes", Rect2(824, 483, 218, 29), 14, ArteColeccion.ORO, true))
	for i: int in lineas.size():
		var y: float = 513.0 + i * (21.0 if con_run else 20.0)
		_configuracion.add_child(ArteColeccion.rotulo(lineas[i][0], Rect2(779, y, 240, 22), 14))
		var cuenta := ArteColeccion.rotulo(lineas[i][1], Rect2(1022, y, 64, 22), 14, ArteColeccion.ORO)
		cuenta.name = String(lineas[i][0]).validate_node_name()
		cuenta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_configuracion.add_child(cuenta)
	if not con_run:
		return
	var color: Color = ArteColeccion.AVISO
	if aviso == "":
		color = ArteCombate.VERDE
		if edita_equipo:
			aviso = {"rey": "Pulsa un rey desbloqueado para elegirlo.",
				"pieza": "Favorita: una por rareza. Pulsa una pieza tuya.",
				"carta": "Pulsa una carta tuya para meterla o sacarla del mazo.",
				"gambit": "Pulsa un gambit tuyo para llevarlo."}.get(pestana, "")
	_configuracion.add_child(ArteColeccion.rotulo(aviso, Rect2(779, 581, 310, 24), 11, color))


# ------------------------------------------------------------ las casillas

func elegir_pestana(p: String, carta_fijada: String = "") -> void:
	pestana = p
	_carta_fijada = p == "carta" and carta_fijada != ""
	_encender_botones()
	_vaciar(_tapete)
	_vaciar(_rejilla)
	var ids: Array[String] = ids_de(p, run)
	if p == "pieza":
		_filas_de_piezas(ids)
	else:
		if p == "carta":
			_botones_rareza()
			ids = ids.filter(func(id: String) -> bool: return rareza_de("carta", id) == rareza_cartas)
		else:
			_tapete.add_child(ArteColeccion.rotulo(TITULO[p], CABECERA, 20, ArteColeccion.ORO))
		var cuantas: String = "%d/%d" % [tengo(p, ids, run), ids.size()]
		if p == "carta" and run != null:
			cuantas = "%d/%d" % [run.cartas_en_mazo(rareza_cartas), EstadoRun.limite_rareza(rareza_cartas)]
		var cuenta := ArteColeccion.rotulo(cuantas, CUENTA, 16, ArteColeccion.ORO if p != "carta" else Rareza.COLOR[rareza_cartas])
		cuenta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_tapete.add_child(cuenta)
		var por_fila: int = SITIO[p][2]
		for i: int in ids.size():
			_poner_celda(ids[i], Vector2(i % por_fila, floori(float(i) / por_fila)))
	if ids.is_empty():
		_tapete.add_child(ArteColeccion.rotulo("Aún no tienes nada aquí", Rect2(62, 153, 500, 35), 16))
	_contar()
	var primera: String = (_rejilla.get_child(0) as CeldaColeccion).id if _rejilla.get_child_count() > 0 else ""
	mostrar(carta_fijada if _carta_fijada else primera)


func elegir_rareza(r: String) -> void:
	rareza_cartas = r
	elegir_pestana("carta")


func _filas_de_piezas(ids: Array[String]) -> void:
	for fila: int in Rareza.ORDEN.size():
		var r: String = Rareza.ORDEN[fila]
		var y: float = float(SITIO["pieza"][0].y) - 28.0 + fila * float(SITIO["pieza"][1].y)
		_tapete.add_child(ArteColeccion.cinta_rareza(r, Rect2(62, y, 136, 25)))
		var de_fila: Array[String] = ids.filter(func(id: String) -> bool: return rareza_de("pieza", id) == r)
		for i: int in de_fila.size():
			_poner_celda(de_fila[i], Vector2(i, fila))


func _botones_rareza() -> void:
	for i: int in Rareza.ORDEN.size():
		var r: String = Rareza.ORDEN[i]
		var elegida: bool = r == rareza_cartas
		var b := _boton_placa(tr(Rareza.NOMBRE[r]).to_upper(), elegir_rareza.bind(r), "Rareza_" + r,
			Rect2(60 + i * 135, 105, 127, 29), 12, (ArteColeccion.FONDO_RAREZA[r] as Color).lightened(0.12 if elegida else 0.0))
		(b.get_node("Texto") as Label).add_theme_color_override("font_color", Rareza.COLOR[r] if elegida else Color("8a8172"))
		b.reparent(_tapete, false)


func _poner_celda(id: String, hueco: Vector2) -> void:
	var celda := CeldaColeccion.new(pestana, id, estado(pestana, id, run), run.rey if run != null else "")
	celda.position = (SITIO[pestana][0] as Vector2) + hueco * (SITIO[pestana][1] as Vector2)
	if run != null:
		if pestana == "rey" and id == run.rey:
			celda.marcar("Corona", ArteColeccion.CORONA)
		elif pestana == "pieza" and id in run.favoritas:
			celda.marcar("Estrella", ArteRun.ESTRELLA)
		elif pestana == "carta":
			if id in run.mazo:
				celda.marcar("Visto", ArteColeccion.MARCADO)
		elif pestana == "gambit" and id in run.equipados:
			celda.marcar("Visto", ArteColeccion.MARCADO)
	celda.mouse_entered.connect(_al_pasarse.bind(id))
	celda.mouse_entered.connect(Sonido.efecto.bind("encima", "", 0.35))
	celda.pressed.connect(pulsar.bind(id))
	_rejilla.add_child(celda)


func _al_pasarse(id: String) -> void:
	if not _carta_fijada and seleccion != id:
		mostrar(id)


func mostrar(id: String) -> void:
	seleccion = id
	for n: Node in _rejilla.get_children():
		(n as CeldaColeccion).senalar((n as CeldaColeccion).id == id)
	_ficha.poner(pestana, id, run)


# La pestana elegida, encendida; las demas, apagadas.
func _encender_botones() -> void:
	for p: String in _botones_pestana:
		(_botones_pestana[p] as Button).modulate = Color.WHITE if p == pestana else Color(0.55, 0.55, 0.55)


func _vaciar(capa: Control) -> void:
	for n: Node in capa.get_children():
		capa.remove_child(n)
		n.queue_free()


# ------------------------------------------------------------ datos

# El catálogo por rareza (o nivel) y nombre; en la run solo piezas de tienda.
static func ids_de(tipo: String, equipo: EstadoRun = null) -> Array[String]:
	var carpeta: String = {"rey": "reyes", "pieza": "piezas", "carta": "cartas", "gambit": "gambits"}[tipo]
	var ids: Array[String] = []
	for id: String in Catalogo.todos(carpeta):
		if equipo != null and tipo == "pieza" and not Catalogo.pieza(id).en_tienda:
			continue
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


static func _equipo(tipo: String, equipo: EstadoRun) -> Array[String]:
	match tipo:
		"rey":
			var reyes: Array[String] = [equipo.rey]
			return reyes
		"pieza":
			return equipo.piezas
		"carta":
			return equipo.cartas
		"gambit":
			return equipo.gambits
	return []


static func estado(tipo: String, id: String, equipo: EstadoRun = null) -> String:
	if Progreso.tiene(tipo, id):
		return "tuyo"
	if equipo != null and id in _equipo(tipo, equipo):
		if tipo == "carta" and not id in equipo.mazo:
			return "guardada"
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


# Cuantas de esas tienes en el ámbito de la vista.
static func tengo(tipo: String, ids: Array[String], equipo: EstadoRun = null) -> int:
	return ids.filter(func(id: String) -> bool: return estado(tipo, id, equipo) != "bloqueado").size()


# Lo que dice la ficha abajo: si es tuyo, de la run, especial o como
# conseguirlo.
static func nota(tipo: String, id: String, equipo: EstadoRun = null) -> String:
	match estado(tipo, id, equipo):
		"tuyo":
			return TranslationServer.translate("Es tuyo" if tipo == "rey" else "Permanente: va en todas tus runs")
		"run":
			return TranslationServer.translate("En el mazo actual" if tipo == "carta" else "En tu run actual")
		"guardada":
			return TranslationServer.translate("En tu colección de la run, fuera del mazo")
	if tipo == "pieza" and not Catalogo.pieza(id).en_tienda:
		return TranslationServer.translate("No sale en la tienda: lo dan las cartas y el Mercado Negro")
	var precio: String = Encrucijada.txt_medallas(Progreso.precio(tipo, id), false).to_lower()
	if equipo == null and tipo == "carta" and id in Progreso.cartas_descubiertas:
		return TranslationServer.translate("Descubierta · %s en la tienda") % precio
	return TranslationServer.translate("Bloqueado: vence a este jefe o %s" if tipo == "rey" else "Bloqueado: %s en la tienda") % precio
