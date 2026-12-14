class_name PanelCreditos
extends ColorRect

# =========================================================
#  CREDITOS: quien ha hecho cada cosa que no es nuestra. Capa
#  encima del menu, como Opciones; VOLVER la cierra. El detalle fichero a
#  fichero esta en assets/audio/CREDITOS.md y assets/fuentes/LEEME.md: si
#  entra un sonido o una pista de otro autor, se anade aqui tambien.
# =========================================================

signal cerrado

# [titulo, lineas...]; los nombres propios no se traducen.
const SECCIONES := [
	["FUENTE", "RogChess Jersey, basada en Jersey 10", "The Soft Type Project Authors - SIL Open Font License 1.1"],
	["MÚSICA", "DeusLower (Pixabay)", "rubyzephyr (Pixabay)"],
	["SONIDOS", "el_boss, NearTheAtmoshphere, afleetingspeck, falcospizaetus,",
		"Leszek_Szary, steaq, StavSounds (freesound.org, CC0)",
		"DRAGON-STUDIO, Soumages, GregorQuendel (Pixabay)"],
	["MOTOR", "Godot Engine - godotengine.org/license"],
]


func _init() -> void:
	name = "Creditos"
	color = Color(0.05, 0.02, 0.03, 0.9)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.marco())
	centro.add_child(panel)
	var margen := MarginContainer.new()
	for lado: String in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 18)
	panel.add_child(margen)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 3)
	margen.add_child(caja)
	caja.add_child(Ui.texto("CRÉDITOS", 32, Ui.ORO, true))
	for sec: Array in SECCIONES:
		var sep := Control.new()
		sep.custom_minimum_size = Vector2(0, 6)
		caja.add_child(sep)
		caja.add_child(Ui.texto(String(sec[0]), 20, Ui.ORO, true))
		for i: int in range(1, sec.size()):
			var l := Ui.texto(String(sec[i]), 16, Ui.CREMA, true)
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			caja.add_child(l)
	var sep2 := Control.new()
	sep2.custom_minimum_size = Vector2(0, 8)
	caja.add_child(sep2)
	var b := Ui.boton("VOLVER", cerrar, "Volver")
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caja.add_child(b)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cerrar()


func cerrar() -> void:
	if is_queued_for_deletion():
		return
	cerrado.emit()
	queue_free()
