class_name BotonColeccion
extends Button

# =========================================================
#  El libro abre la Coleccion sobre la Encrucijada. Al cerrarla se
#  restaura la pausa que habia y se vuelve a la misma pantalla.
# =========================================================

const COLECCION := "res://src/menus/coleccion.tscn"
const CAPA := 12

var _capa: CanvasLayer = null
var run: EstadoRun
var edita_equipo: bool = false
var _estaba_en_pausa: bool


func _init(caja: Rect2, margen: float) -> void:
	name = "AbrirColeccion"
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "COLECCIÓN"
	ArteCombate.boton_placa(self, caja.size.y)
	position = caja.position
	size = caja.size
	var libro := ArteColeccion.icono(ArteColeccion.LIBRO, Rect2(Vector2.ZERO, caja.size).grow(-margen))
	libro.name = "Icono"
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
	coleccion.edita_equipo = edita_equipo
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
