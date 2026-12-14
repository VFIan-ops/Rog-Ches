class_name MenuPrincipal
extends Control

# =========================================================
#  MENU PRINCIPAL: la escena con la que arranca el juego.
#
#  CONTINUAR RUN (si hay una a medias) o NUEVA RUN llevan a la Encrucijada;
#  TIENDA DE MEDALLAS, a la Encrucijada abierta en la tienda; PARTIDA LIBRE,
#  al combate de pruebas (con los desplegables de reyes y gambits);
#  COLECCION, a ver todo lo del juego y lo que tienes;
#  OPCIONES abre el panel encima; CREDITOS igual; SALIR cierra el juego.
#  TUTORIAL lleva a las lecciones; hasta hacerlo, arriba sale
#  "¿PRIMERA VEZ? EMPIEZA POR EL TUTORIAL".
#
#  Carga el progreso la primera vez (como la Encrucijada).
# =========================================================

const ENCRUCIJADA := "res://src/run/encrucijada.tscn"
const COMBATE := "res://src/combate/combate.tscn"
const COLECCION := "res://src/menus/coleccion.tscn"
const TUTORIAL := "res://src/menus/tutorial.tscn"

var _caja: VBoxContainer


func _ready() -> void:
	add_child(Ui.fondo())
	_caja = VBoxContainer.new()
	_caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caja.offset_top = 20
	_caja.offset_bottom = -20
	_caja.alignment = BoxContainer.ALIGNMENT_CENTER
	_caja.add_theme_constant_override("separation", 6)
	add_child(_caja)
	if not Progreso.cargado:
		Progreso.cargar()
	Sonido.musica("menu")
	var aj: Node = get_node_or_null("/root/Ajustes")
	if aj != null:
		aj.connect("idioma_cambiado", _al_cambiar_idioma)
	refrescar()


func _al_cambiar_idioma(_codigo: String) -> void:
	refrescar()


func refrescar() -> void:
	for n: Node in _caja.get_children():
		_caja.remove_child(n)
		n.queue_free()
	_caja.add_child(Ui.texto("ROGCHESS", 72, Ui.ORO, true))
	_caja.add_child(Ui.texto(tr("MEDALLAS: %d") % Progreso.medallas, 20, Ui.CREMA, true))
	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, 16 if Progreso.tutorial_hecho else 4)
	_caja.add_child(sep)
	if not Progreso.tutorial_hecho:
		var aviso := Ui.texto("¿PRIMERA VEZ? EMPIEZA POR EL TUTORIAL", 16, Ui.ORO, true)
		aviso.name = "AvisoTutorial"
		_caja.add_child(aviso)
		_caja.add_child(_boton("TUTORIAL", tutorial, "Tutorial"))
	var run: EstadoRun = EstadoRun.actual
	var hay_run: bool = run != null and run.activa
	if hay_run:
		var rey: ReyDef = Catalogo.rey(run.rey)
		var b := _boton("CONTINUAR RUN", jugar, "Continuar")
		_caja.add_child(b)
		_caja.add_child(Ui.texto(tr("%s - %d VICTORIAS") % [tr(rey.nombre).to_upper(), run.victorias], 14, Ui.APAGADO, true))
	else:
		_caja.add_child(_boton("NUEVA RUN", jugar, "Jugar"))
	_caja.add_child(_boton("TIENDA DE MEDALLAS", tienda, "Tienda"))
	_caja.add_child(_boton("COLECCIÓN", coleccion, "Coleccion"))
	_caja.add_child(_boton("PARTIDA LIBRE", partida_libre, "Libre"))
	if Progreso.tutorial_hecho:
		_caja.add_child(_boton("TUTORIAL", tutorial, "Tutorial"))
	# lo de menos uso, en una fila abajo (en columna ya no cabia)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 8)
	_caja.add_child(fila)
	var pequenos: Array[Button] = [_boton("OPCIONES", opciones, "Opciones"), _boton("CRÉDITOS", creditos, "Creditos")]
	if OS.get_name() != "Web":
		pequenos.append(_boton("SALIR", salir, "Salir"))
	for b: Button in pequenos:
		b.custom_minimum_size = Vector2(150, 40)
		b.add_theme_font_size_override("font_size", 18)
		fila.add_child(b)


func _boton(t: String, al_pulsar: Callable, nombre: String) -> Button:
	var b := Ui.boton(t, al_pulsar, nombre)
	b.custom_minimum_size = Vector2(300, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 22)
	return b


func jugar() -> void:
	Ui.ir_a(self, ENCRUCIJADA)


func tienda() -> void:
	Encrucijada.abrir_en_tienda = true
	Ui.ir_a(self, ENCRUCIJADA)


func tutorial() -> void:
	Ui.ir_a(self, TUTORIAL)


func coleccion() -> void:
	Ui.ir_a(self, COLECCION)


# La partida libre no toca la run: el combate solo usa la run si hay rival
# elegido, y desde aqui se entra sin el. Si hay un combate de la run a
# medias, se guarda tal cual y vuelve a salir en la Encrucijada.
func partida_libre() -> void:
	CombateEscena.forzar_libre = true
	Ui.ir_a(self, COMBATE)


func opciones() -> PanelOpciones:
	var p := PanelOpciones.new(true)
	p.progreso_borrado.connect(refrescar)
	add_child(p)
	return p


func creditos() -> PanelCreditos:
	var p := PanelCreditos.new()
	add_child(p)
	return p


func salir() -> void:
	get_tree().quit()
