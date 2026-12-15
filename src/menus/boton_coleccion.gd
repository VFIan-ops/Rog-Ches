class_name BotonColeccion
extends Button

# =========================================================
#  LA COLECCION, A MANO EN CUALQUIER PANTALLA: un boton con su icono que la
#  abre encima de lo que haya. Mientras, el juego queda en pausa; al
#  cerrarla (la flecha o Esc) se sigue justo donde se estaba.
# =========================================================

const COLECCION := "res://src/menus/coleccion.tscn"
const CAPA := 12

var _capa: CanvasLayer = null
var run: EstadoRun
var _estaba_en_pausa: bool


# 'margen': lo que se aparta el icono del borde. Con placa, la oscura de
# doble filo; sin ella, el icono solo.
func _init(caja: Rect2, margen: float, con_placa: bool = true) -> void:
	name = "AbrirColeccion"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "COLECCIÓN"
	if con_placa:
		ArteCombate.boton_placa(self, caja.size.y)
	else:
		for e: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(e, StyleBoxEmpty.new())
	position = caja.position
	size = caja.size
	var libro := ArteColeccion.icono(ArteColeccion.LIBRO, Rect2(Vector2.ZERO, caja.size).grow(-margen))
	libro.name = "Libro"
	add_child(libro)
	mouse_entered.connect(func() -> void:
		modulate = Ui.BRILLO
		Sonido.efecto("encima", "", 0.35))
	mouse_exited.connect(func() -> void: modulate = Color.WHITE)
	pressed.connect(abrir)


func abrir() -> void:
	if _capa != null:
		return
	Sonido.efecto("boton")
	var coleccion: Coleccion = (load(COLECCION) as PackedScene).instantiate()
	coleccion.encima = true
	coleccion.run = run
	coleccion.cerrada.connect(cerrar)
	_capa = CanvasLayer.new()
	_capa.name = "ColeccionEncima"
	_capa.layer = CAPA
	_capa.process_mode = Node.PROCESS_MODE_ALWAYS
	_capa.add_child(coleccion)
	_estaba_en_pausa = get_tree().paused
	add_child(_capa)
	get_tree().paused = true


func cerrar() -> void:
	if _capa == null:
		return
	_capa.queue_free()
	_capa = null
	get_tree().paused = _estaba_en_pausa
