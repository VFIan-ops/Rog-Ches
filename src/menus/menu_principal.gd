class_name MenuPrincipal
extends Control

# =========================================================
#  MENU PRINCIPAL: la escena con la que arranca el juego.
#
#  Detras, el salon animado (FONDOS, FPS fotogramas por segundo). El logo
#  entra en dos mitades, el caballo por la derecha y ROG por la izquierda; se
#  juntan en el centro y debajo aparece CHESS.
#
#  Portada: JUGAR, COLECCION, OPCIONES y SALIR (fuera de la web), con
#  CREDITOS en la esquina y las medallas arriba.
#  JUGAR aparta el logo a los lados y abre el submenu de partida: CONTINUAR
#  RUN (si hay una a medias) o NUEVA RUN, TIENDA DE MEDALLAS, PARTIDA LIBRE,
#  TUTORIAL y VOLVER (tambien con Esc). Hasta hacer el tutorial, va el primero
#  y encima sale "¿PRIMERA VEZ? EMPIEZA POR EL TUTORIAL".
#
#  Carga el progreso la primera vez (como la Encrucijada).
# =========================================================

const ENCRUCIJADA := "res://src/run/encrucijada.tscn"
const COMBATE := "res://src/combate/combate.tscn"
const COLECCION := "res://src/menus/coleccion.tscn"
const TUTORIAL := "res://src/menus/tutorial.tscn"

const FONDOS: Array[Texture2D] = [
	preload("res://assets/arte/interfaz/menu/fondo_01.webp"),
	preload("res://assets/arte/interfaz/menu/fondo_02.webp"),
	preload("res://assets/arte/interfaz/menu/fondo_03.webp"),
	preload("res://assets/arte/interfaz/menu/fondo_04.webp"),
	preload("res://assets/arte/interfaz/menu/fondo_05.webp"),
	preload("res://assets/arte/interfaz/menu/fondo_06.webp"),
	preload("res://assets/arte/interfaz/menu/fondo_07.webp"),
	preload("res://assets/arte/interfaz/menu/fondo_08.webp"),
	preload("res://assets/arte/interfaz/menu/fondo_09.webp"),
	preload("res://assets/arte/interfaz/menu/fondo_10.webp"),
]
const FPS := 5.0
const TEX_CABALLO := preload("res://assets/arte/interfaz/menu/logo_caballo.png")
const TEX_ROG := preload("res://assets/arte/interfaz/menu/logo_rog.png")
const TEX_CHESS := preload("res://assets/arte/interfaz/menu/logo_chess.png")

# Donde queda cada parte del logo, centrada en x (la y es la de arriba).
const Y_CABALLO := 41.0
const Y_ROG := 168.0
const Y_CHESS := 301.0
const FUERA := 60.0             # cuanto pasa del borde la mitad apartada
const RETARDO := 0.3            # antes de que el logo empiece a juntarse
const DURACION := 1.0           # el viaje de cada mitad
const RETARDO_SUBMENU := 0.5    # deja salir el logo antes de cambiar de botones
const ESCALA_ENCIMA := 1.06

@export_group("Pruebas en el editor")
## Acaba los combates con victoria al poco de entrar.
@export var ganar_al_instante: bool = false
## Habilita todo el catálogo en el perfil de pruebas.
@export var desbloquear_todos_los_objetos: bool = false
## Oro que se añade al empezar un combate nuevo.
@export_range(0, 1000, 10, "or_greater") var oro_extra_al_empezar: int = 0

var _fondo: TextureRect
var _t_fondo: float = 0.0
var _caballo: TextureRect
var _rog: TextureRect
var _chess: TextureRect
var _tw_logo: Tween
var _portada: VBoxContainer
var _submenu: VBoxContainer
var _medallas: MarginContainer
var _bloqueo: Control
var en_submenu: bool = false


func _ready() -> void:
	if ganar_al_instante or desbloquear_todos_los_objetos or oro_extra_al_empezar > 0:
		Debug.configurar(ganar_al_instante, desbloquear_todos_los_objetos, oro_extra_al_empezar)
	_fondo = TextureRect.new()
	_fondo.name = "Fondo"
	_fondo.texture = FONDOS[0]
	_fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)
	_caballo = _parte_logo(TEX_CABALLO, "LogoCaballo", Y_CABALLO)
	_rog = _parte_logo(TEX_ROG, "LogoRog", Y_ROG)
	_chess = _parte_logo(TEX_CHESS, "LogoChess", Y_CHESS)
	_portada = _columna("Portada")
	_portada.offset_top = Y_CHESS + 48
	_submenu = _columna("Submenu")
	_submenu.alignment = BoxContainer.ALIGNMENT_CENTER
	_submenu.hide()
	_medallas = MarginContainer.new()
	_medallas.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_medallas.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	for lado: String in ["right", "top"]:
		_medallas.add_theme_constant_override("margin_" + lado, 16)
	add_child(_medallas)
	var esquina := MarginContainer.new()
	esquina.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	esquina.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	esquina.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for lado: String in ["right", "bottom"]:
		esquina.add_theme_constant_override("margin_" + lado, 16)
	add_child(esquina)
	var cred := Ui.boton("CRÉDITOS", creditos, "Creditos")
	# Esta placa persiste cuando se reconstruyen los demás botones.
	cred.text = "CRÉDITOS"
	Ui.piedra(cred, 16)
	cred.custom_minimum_size = Vector2(150, 40)
	esquina.add_child(cred)
	_bloqueo = Control.new()
	_bloqueo.name = "Bloqueo"
	_bloqueo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bloqueo.mouse_filter = Control.MOUSE_FILTER_STOP
	_bloqueo.hide()
	add_child(_bloqueo)
	if not Progreso.cargado:
		Progreso.cargar()
	Sonido.musica("menu")
	var aj: Node = get_node_or_null("/root/Ajustes")
	if aj != null:
		aj.connect("idioma_cambiado", _al_cambiar_idioma)
	refrescar()
	if aj != null and not aj.idioma_elegido:
		_portada.hide()
		_medallas.hide()
		esquina.hide()
		_caballo.hide()
		_rog.hide()
		_chess.hide()
		var selector := PanelIdiomas.new(true)
		selector.elegido.connect(_primer_idioma)
		selector.cerrado.connect(esquina.show)
		add_child(selector)
		return
	_entrar_logo()


func _primer_idioma(codigo: String) -> void:
	Ajustes.poner_idioma(codigo)
	_medallas.show()
	_caballo.show()
	_rog.show()
	_portada.show()
	_entrar_logo()


func _process(delta: float) -> void:
	_t_fondo += delta
	_fondo.texture = FONDOS[int(_t_fondo * FPS) % FONDOS.size()]


func _unhandled_input(ev: InputEvent) -> void:
	if en_submenu and ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		atras()


func _al_cambiar_idioma(_codigo: String) -> void:
	refrescar()


# Rehace los botones (con el idioma o el progreso nuevos) sin cambiar de vista.
func refrescar() -> void:
	for caja: Container in [_portada, _submenu, _medallas]:
		for n: Node in caja.get_children():
			caja.remove_child(n)
			n.queue_free()
	_medallas.add_child(Ui.medallas(Progreso.medallas, 24))
	_portada.add_child(_boton("JUGAR", abrir_jugar, "Jugar"))
	_portada.add_child(_boton("COLECCIÓN", coleccion, "Coleccion"))
	_portada.add_child(_boton("OPCIONES", opciones, "Opciones"))
	if OS.get_name() != "Web":
		_portada.add_child(_boton("SALIR", salir, "Salir"))
	if not Progreso.tutorial_hecho:
		var aviso := Ui.texto("¿PRIMERA VEZ? EMPIEZA POR EL TUTORIAL", 16, Ui.ORO, true)
		aviso.name = "AvisoTutorial"
		_submenu.add_child(aviso)
		_submenu.add_child(_boton("TUTORIAL", tutorial, "Tutorial", true))
	var run: EstadoRun = EstadoRun.actual
	if run != null and run.activa:
		var rey: ReyDef = Catalogo.rey(run.rey)
		_submenu.add_child(_boton("CONTINUAR RUN", jugar, "Continuar", true))
		_submenu.add_child(Ui.texto(tr("%s - %d VICTORIAS") % [tr(rey.nombre).to_upper(), run.victorias], 14, Ui.CREMA, true))
	else:
		_submenu.add_child(_boton("NUEVA RUN", jugar, "NuevaRun", true))
	_submenu.add_child(_boton("TIENDA DE MEDALLAS", tienda, "Tienda", true))
	_submenu.add_child(_boton("PARTIDA LIBRE", partida_libre, "Libre", true))
	if Progreso.tutorial_hecho:
		_submenu.add_child(_boton("TUTORIAL", tutorial, "Tutorial", true))
	_submenu.add_child(_boton("VOLVER", atras, "Volver", true))


# ---------------------------------------------------------------- vistas

func abrir_jugar() -> void:
	en_submenu = true
	_portada.hide()
	_chess.hide()
	var ancho: float = get_viewport_rect().size.x
	_mover_logo(ancho + FUERA, -_rog.size.x - FUERA, 0.0)
	_mostrar_tras_logo(_submenu)


func atras() -> void:
	en_submenu = false
	_submenu.hide()
	_juntar_logo(0.0)
	_mostrar_tras_logo(_portada)


# El logo arranca apartado y se junta en el centro.
func _entrar_logo() -> void:
	var ancho: float = get_viewport_rect().size.x
	_caballo.position.x = ancho + FUERA
	_rog.position.x = -_rog.size.x - FUERA
	_juntar_logo(RETARDO)


func _juntar_logo(espera: float) -> void:
	_chess.hide()
	var centro: float = get_viewport_rect().size.x * 0.5
	_mover_logo(centro - _caballo.size.x * 0.5, centro - _rog.size.x * 0.5, espera)
	_tw_logo.chain().tween_callback(_mostrar_chess)


func _mover_logo(x_caballo: float, x_rog: float, espera: float) -> void:
	if _tw_logo != null and _tw_logo.is_valid():
		_tw_logo.kill()
	_tw_logo = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw_logo.tween_property(_caballo, "position:x", x_caballo, DURACION).set_delay(espera)
	_tw_logo.tween_property(_rog, "position:x", x_rog, DURACION).set_delay(espera)


# CHESS sube un poco mientras aparece, ya con el logo junto.
func _mostrar_chess() -> void:
	if en_submenu:
		return
	_chess.show()
	_chess.modulate.a = 0.0
	_chess.position.y = Y_CHESS + 8
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_chess, "modulate:a", 1.0, 0.28)
	tw.tween_property(_chess, "position:y", Y_CHESS, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


# Mientras el logo se mueve no se puede pulsar nada; luego salen los botones.
func _mostrar_tras_logo(caja: Control) -> void:
	_bloqueo.show()
	var tw := create_tween()
	tw.tween_interval(RETARDO_SUBMENU)
	tw.tween_callback(func() -> void:
		_bloqueo.hide()
		caja.show())


# ---------------------------------------------------------------- acciones

func jugar() -> void:
	Ui.ir_a(self, ENCRUCIJADA)


func tienda() -> void:
	Encrucijada.abrir_en_tienda = true
	Ui.ir_a(self, ENCRUCIJADA)


func tutorial() -> void:
	Ui.ir_a(self, TUTORIAL)


func coleccion() -> void:
	Coleccion.preparando = false
	Ui.ir_a(self, COLECCION)


# La partida libre no toca la run: el combate solo usa la run si hay rival
# elegido, y desde aqui se entra sin el. Si hay un combate de la run a
# medias, se guarda tal cual y vuelve a salir en la Encrucijada.
func partida_libre() -> void:
	CombateEscena.forzar_libre = true
	Ui.ir_a(self, COMBATE)


func opciones() -> PanelOpciones:
	var p := PanelOpciones.new()
	p.progreso_borrado.connect(refrescar)
	add_child(p)
	return p


func creditos() -> PanelCreditos:
	var p := PanelCreditos.new()
	add_child(p)
	return p


func salir() -> void:
	get_tree().quit()


# ---------------------------------------------------------------- piezas

func _parte_logo(tex: Texture2D, nombre: String, y: float) -> TextureRect:
	var r := TextureRect.new()
	r.name = nombre
	r.texture = tex
	r.size = tex.get_size()
	r.position = Vector2((get_viewport_rect().size.x - r.size.x) * 0.5, y)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _columna(nombre: String) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.name = nombre
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_theme_constant_override("separation", 10)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


# Los botones del menu son placas de piedra que crecen un poco al pasar el
# raton; los del submenu, algo mas anchos.
func _boton(t: String, al_pulsar: Callable, nombre: String, ancho: bool = false) -> Button:
	var b := Ui.boton(t, al_pulsar, nombre)
	b.custom_minimum_size = Vector2(280, 54) if ancho else Vector2(200, 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Ui.piedra(b, 22 if ancho else 20)
	b.mouse_entered.connect(_crecer.bind(b, ESCALA_ENCIMA))
	b.mouse_exited.connect(_crecer.bind(b, 1.0))
	return b


func _crecer(b: Button, escala: float) -> void:
	b.pivot_offset = b.size * 0.5
	b.create_tween().tween_property(b, "scale", Vector2.ONE * escala, 0.12)
