class_name VistaInicio
extends Control

# =========================================================
#  EL PRINCIPIO DE LA RUN, sobre la madera del salon.
#
#  Sin run: NUEVA RUN, los reyes que tienes (el elegido, marcado y con su
#  pasiva debajo), EMPEZAR RUN, la tienda de medallas y el menu.
#
#  Con la run recien empezada, TU EQUIPO INICIAL en dos pasos:
#    1. La maquina: tira de la palanca y sus 5 rodillos giran hasta parar,
#       uno tras otro, en las piezas que podra ofrecer tu tienda.
#    2. La caja de cartas: se abre y salen las 20 del mazo de la run, una
#       fila por rareza.
#  EMPEZAR LA RUN lleva al camino.
# =========================================================

const VENTANA := Rect2(72, 95, 520, 113)   # el cristal de la maquina
const PLACA := Rect2(248, 222, 167, 28)    # su placa de debajo
const MAQUINA_EN := Vector2(226, 128)
const GIRO := 0.07          # segundos entre dibujo y dibujo de un rodillo
const PARADA := 0.9         # cuando para el primero
const ENTRE_PARADAS := 0.4

var enc: Encrucijada
var sorteo: bool
var _maquina: TextureRect
var _rodillos: Array[CasillaRareza] = []
var _parados: int = 0
var _siguiente: Button


func _init(p_enc: Encrucijada, p_sorteo: bool) -> void:
	enc = p_enc
	sorteo = p_sorteo
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var p := ArteRun.pantalla(ArteRun.FONDO_SALON)
	add_child(p)
	add_child(Filo.new())
	if sorteo:
		_montar_maquina()
	else:
		_montar_reyes()


# ------------------------------------------------------------ eleccion de rey

func _montar_reyes() -> void:
	ArteRun.rotulo(self, tr("NUEVA RUN"), Rect2(0, 26, 1152, 54), 46, Ui.CREMA)
	ArteRun.medallas(self)
	ArteRun.rotulo(self, tr("ELIGE TU REY"), Rect2(0, 84, 1152, 30), 22, Ui.ORO)
	if not Encrucijada.rey_elegido in Progreso.reyes_desbloqueados:
		Encrucijada.rey_elegido = "estandar"
	var rejilla := GridContainer.new()
	rejilla.name = "Reyes"
	rejilla.columns = 8
	rejilla.add_theme_constant_override("h_separation", 8)
	rejilla.add_theme_constant_override("v_separation", 8)
	add_child(rejilla)
	var n: int = 0
	for id: String in Encrucijada.reyes_en_orden():
		if id in Progreso.reyes_desbloqueados:
			rejilla.add_child(_boton_rey(id))
			n += 1
	# una fila o dos, centradas en el hueco que queda encima del cartel
	var columnas: int = mini(n, 8)
	var filas: int = ceili(n / 8.0)
	rejilla.position = Vector2(roundf((1152 - columnas * 120 - (columnas - 1) * 8) / 2.0), roundf(282 - (filas * 150 + (filas - 1) * 8) / 2.0))
	var bloqueados: int = Catalogo.todos("reyes").size() - Progreso.reyes_desbloqueados.size()
	var def: ReyDef = Catalogo.rey(Encrucijada.rey_elegido)
	ArteRun.cartel(self, "%s: %s" % [tr(def.nombre).to_upper(), tr(def.pasiva_txt)], Rect2(176, 452, 800, 56), 15)
	if bloqueados > 0:
		ArteRun.rotulo(self, tr("VENCE A UN JEFE O COMPRA SU REY CON MEDALLAS (%d BLOQUEADOS)") % bloqueados, Rect2(0, 512, 1152, 22), 14, Ui.APAGADO)
	ArteRun.boton(self, "MENÚ", enc.ir_al_menu, "Menu", Vector2(200, 584), 180)
	ArteRun.boton(self, "EMPEZAR RUN", enc.empezar_run, "Empezar", Vector2(576, 584), 260)
	ArteRun.boton(self, "TIENDA DE MEDALLAS", enc.abrir_tienda, "Tienda", Vector2(952, 584), 260)


func _boton_rey(id: String) -> Button:
	var def: ReyDef = Catalogo.rey(id)
	var b := Button.new()
	b.name = "Rey_" + id
	b.custom_minimum_size = Vector2(120, 150)
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.button_pressed = id == Encrucijada.rey_elegido
	b.tooltip_text = Ui.nota("%s\n%s" % [tr(def.movimiento_txt), tr(def.pasiva_txt)])
	Ui.marco_dorado(b)
	b.pressed.connect(enc.elegir_rey.bind(id))
	ArteRun.imagen(b, Encrucijada.textura_rey(id, Bando.BLANCAS), Rect2(24, 10, 72, 86))
	ArteRun.rotulo(b, tr(def.nombre).to_upper(), Rect2(12, 100, 96, 42), 14, Ui.ORO if id == Encrucijada.rey_elegido else Ui.CREMA, true)
	return b


# ------------------------------------------------------------ la maquina

func _montar_maquina() -> void:
	ArteRun.rotulo(self, tr("TU EQUIPO INICIAL"), Rect2(0, 26, 1152, 54), 46, Ui.CREMA)
	var sub := ArteRun.rotulo(self, tr("LA MÁQUINA SORTEA LAS 5 PIEZAS QUE PODRÁ OFRECER TU TIENDA EN ESTA RUN."), Rect2(0, 82, 1152, 26), 18, Ui.CREMA)
	sub.name = "Explica"
	_maquina = ArteRun.imagen(self, ArteRun.MAQUINA, Rect2(MAQUINA_EN, ArteRun.MAQUINA.get_size()), "Maquina")
	ArteRun.rotulo(self, tr("TU TIENDA"), Rect2(MAQUINA_EN + PLACA.position, PLACA.size), 16, Color("4a2a12"))
	var piezas: Array[String] = EstadoRun.actual.sorteo_piezas()
	var ancho: float = (VENTANA.size.x - 4 * 8.0) / 5.0
	for i: int in piezas.size():
		var c := CasillaRareza.new()
		c.name = "Rodillo%d" % i
		c.custom_minimum_size = Vector2(90, 98)
		c.size = c.custom_minimum_size
		c.position = (MAQUINA_EN + VENTANA.position + Vector2(i * (ancho + 8.0) + (ancho - 90) / 2.0, (VENTANA.size.y - 98) / 2.0)).round()
		add_child(c)
		_rodillos.append(c)
	_siguiente = ArteRun.boton(self, "SIGUIENTE", _abrir_caja, "Siguiente", Vector2(576, 584), 240)
	_siguiente.disabled = true
	_tirar(piezas)


# Tira de la palanca y para los rodillos uno a uno.
func _tirar(piezas: Array[String]) -> void:
	Sonido.efecto("cambiar_tienda")
	_maquina.texture = ArteRun.MAQUINA_TIRADA
	var todas: Array = Catalogo.todos("piezas").keys()
	var reloj := Timer.new()
	reloj.wait_time = GIRO
	add_child(reloj)
	reloj.timeout.connect(func() -> void:
		for i: int in range(_parados, _rodillos.size()):
			var otra: String = String(todas.pick_random())
			_rodillos[i].poner(Catalogo.pieza(otra).rareza, TableroVista.textura_de(Pieza.new(otra, Bando.BLANCAS))))
	reloj.start()
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(_maquina):
			_maquina.texture = ArteRun.MAQUINA)
	for i: int in piezas.size():
		get_tree().create_timer(PARADA + ENTRE_PARADAS * i).timeout.connect(_parar.bind(i, piezas[i], reloj))


func _parar(i: int, id: String, reloj: Timer) -> void:
	if not is_inside_tree():
		return
	_parados = i + 1
	var def: PiezaDef = Catalogo.pieza(id)
	_rodillos[i].poner(def.rareza, TableroVista.textura_de(Pieza.new(id, Bando.BLANCAS)))
	_rodillos[i].tooltip_text = Ui.nota("%s\n%s" % [tr(def.nombre).to_upper(), tr(def.descripcion)])
	_rodillos[i].mouse_filter = Control.MOUSE_FILTER_PASS
	var nombre := ArteRun.rotulo(self, tr(def.nombre).to_upper(), Rect2(_rodillos[i].position.x - 8, MAQUINA_EN.y + 312, 106, 36), 14, Rareza.COLOR[def.rareza], true)
	nombre.name = "Nombre%d" % i
	Sonido.efecto("desplegar", def.rareza)
	if _parados == _rodillos.size():
		reloj.stop()
		_siguiente.disabled = false


# ------------------------------------------------------------ la caja de cartas

func _abrir_caja() -> void:
	for n: Node in get_children():
		if n.name.begins_with("Rodillo") or n.name.begins_with("Nombre") or n == _maquina or n == _siguiente:
			n.queue_free()
	(get_node("Explica") as Label).text = tr("Y ESTAS SON LAS 20 CARTAS QUE PUEDEN SALIR EN TUS SOBRES.")
	var caja := ArteRun.imagen(self, ArteRun.CAJA_CERRADA, Rect2(150, 218, 170, 170), "Caja")
	var mazo: Array[String] = EstadoRun.actual.sorteo_mazo()
	get_tree().create_timer(0.4).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		caja.texture = ArteRun.CAJA_ABIERTA
		Sonido.efecto("abrir_sobre")
		_repartir(mazo))
	ArteRun.boton(self, "EMPEZAR LA RUN", enc.continuar, "Continuar", Vector2(576, 584), 260)


# Una fila por rareza, con su nombre y cuantas son.
func _repartir(mazo: Array[String]) -> void:
	var cartas := Control.new()
	cartas.name = "Cartas"
	cartas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cartas)
	var fila: int = 0
	for r: String in Rareza.ORDEN:
		var de_esta: Array[String] = []
		for id: String in mazo:
			if Catalogo.carta(id).rareza == r:
				de_esta.append(id)
		if de_esta.is_empty():
			continue
		var y: float = 142 + fila * 78
		ArteRun.rotulo(cartas, "%s  %d" % [tr(Encrucijada.cosa("carta", r, true)), de_esta.size()], Rect2(352, y + 20, 170, 32), 15, Rareza.COLOR[r], true)
		for k: int in de_esta.size():
			var c := CasillaRareza.new()
			c.custom_minimum_size = Vector2(60, 66)
			c.size = c.custom_minimum_size
			c.position = Vector2(532 + k * 66, y)
			c.poner(r, Arte.carta(de_esta[k]), "lamina")
			c.tooltip_text = Ui.nota(tr(Catalogo.carta(de_esta[k]).nombre).to_upper())
			c.mouse_filter = Control.MOUSE_FILTER_PASS
			c.modulate.a = 0.0
			cartas.add_child(c)
			create_tween().tween_property(c, "modulate:a", 1.0, 0.2).set_delay(0.05 * (fila * 8 + k))
		fila += 1


# El filo dorado alrededor de la pantalla (el salon no lo trae).
class Filo extends Control:
	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2(8, 8), size - Vector2(16, 16)), Color("b57a2a"), false, 3.0)
		draw_rect(Rect2(Vector2(13, 13), size - Vector2(26, 26)), Color("5a3412"), false, 2.0)
