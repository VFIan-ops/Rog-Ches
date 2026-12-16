extends CanvasLayer

# =========================================================
#  TRANSICION (autoload): fundido a oscuro entre pantallas y el
#  tema comun de la interfaz.
#
#  Ui.ir_a(nodo, ruta) pasa por aqui: se oscurece FUERA segundos, cambia de
#  escena y se aclara DENTRO segundos. Mientras, el velo se come los clics
#  (no hay dobles cambios). En headless (pruebas) cambia sin fundido.
#
#  Al arrancar mezcla Ui.tema() con el tema por defecto del motor: asi lo
#  llevan todos los controles, tambien los que cuelgan de una CanvasLayer
#  (combate, pausa, guias), adonde el tema de la ventana no llega.
# =========================================================

const FUERA := 0.15
const DENTRO := 0.22

var _velo: ColorRect
var _yendo: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_velo = ColorRect.new()
	_velo.name = "Velo"
	_velo.color = Color(0.05, 0.02, 0.03, 0.0)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_velo)
	ThemeDB.get_default_theme().merge_with(Ui.tema())
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(preload("res://assets/arte/interfaz/puntero.png"), Input.CURSOR_ARROW, Vector2(1, 1))
		Input.set_custom_mouse_cursor(preload("res://assets/arte/interfaz/mano.png"), Input.CURSOR_POINTING_HAND, Vector2(10, 1))


func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)


func ir_a(ruta: String) -> void:
	if DisplayServer.get_name() == "headless":
		get_tree().paused = false
		get_tree().change_scene_to_file(ruta)
		return
	if _yendo:
		return
	_yendo = true
	_velo.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, FUERA)
	tw.tween_callback(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file(ruta))
	tw.tween_interval(0.05)
	tw.tween_property(_velo, "color:a", 0.0, DENTRO)
	tw.tween_callback(func() -> void:
		_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_yendo = false)
