class_name PanelOpciones
extends ColorRect

# =========================================================
#  OPCIONES: idioma, pantalla completa y, desde el menu principal,
#  borrar el progreso. Es una capa que tapa la pantalla y se pone encima de
#  quien la abra (menu o pausa); VOLVER la cierra y emite 'cerrado'.
#
#  Los ajustes los guarda el autoload Ajustes (user://ajustes.cfg). Sin el
#  (una escena suelta, sin autoloads) se cambia el idioma a mano y no se guarda.
#
#  BORRAR PROGRESO pide dos pulsaciones: la primera solo pregunta.
#  VOLVER A VER LAS GUIAS hace que las guias salgan otra vez.
#  TEMBLOR DE PANTALLA apaga los temblores del tablero.
#  MUSICA y EFECTOS: los volumenes, de 0 a 100.
# =========================================================

signal cerrado
signal progreso_borrado

var con_borrar: bool = true
var _confirmando: bool = false
var _caja: VBoxContainer


func _init(p_con_borrar: bool = true) -> void:
	con_borrar = p_con_borrar
	name = "Opciones"
	color = Color(0.05, 0.02, 0.03, 0.85)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS   # tambien con el juego en pausa


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var estilo := StyleBoxFlat.new()   # opaco: lo de debajo no se transparenta
	estilo.bg_color = Color(0.13, 0.07, 0.08)
	estilo.set_border_width_all(2)
	estilo.border_color = Ui.ORO
	panel.add_theme_stylebox_override("panel", estilo)
	add_child(panel)
	var margen := MarginContainer.new()
	for lado: String in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 24)
	panel.add_child(margen)
	_caja = VBoxContainer.new()
	_caja.add_theme_constant_override("separation", 10)
	margen.add_child(_caja)
	_montar()
	# centrado de verdad cuando ya tiene tamano
	panel.resized.connect(func() -> void: panel.position = (size - panel.size) / 2.0)


func _montar() -> void:
	for n: Node in _caja.get_children():
		_caja.remove_child(n)
		n.queue_free()
	_caja.add_child(Ui.texto("OPCIONES", 32, Ui.ORO, true))
	_caja.add_child(Ui.texto("IDIOMA", 18, Ui.CREMA, true))
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 12)
	_caja.add_child(fila)
	for codigo: String in ["es", "en"]:
		var b := Ui.boton({"es": "ESPAÑOL", "en": "ENGLISH"}[codigo], poner_idioma.bind(codigo), "Idioma_" + codigo)
		b.custom_minimum_size = Vector2(150, 42)
		b.toggle_mode = true
		b.button_pressed = TranslationServer.get_locale().begins_with(codigo)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # cada idioma en el suyo
		Ui.marco_dorado(b)
		fila.add_child(b)
	var completa := CheckButton.new()
	completa.name = "PantallaCompleta"
	completa.text = tr("PANTALLA COMPLETA")
	completa.focus_mode = Control.FOCUS_NONE
	completa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var aj: Node = _ajustes()
	completa.button_pressed = bool(aj.get("pantalla_completa")) if aj != null else true
	completa.toggled.connect(_pantalla_completa)
	_caja.add_child(completa)
	var temblor := CheckButton.new()
	temblor.name = "Temblor"
	temblor.text = tr("TEMBLOR DE PANTALLA")
	temblor.focus_mode = Control.FOCUS_NONE
	temblor.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	temblor.button_pressed = Fx.temblores
	temblor.toggled.connect(poner_temblor)
	_caja.add_child(temblor)
	_deslizador("MÚSICA", "VolumenMusica", float(aj.get("volumen_musica")) if aj != null else 0.7, poner_volumen_musica)
	_deslizador("EFECTOS", "VolumenEfectos", float(aj.get("volumen_efectos")) if aj != null else 0.8, poner_volumen_efectos)
	var guias := Ui.boton("GUÍAS ACTIVADAS" if Progreso.guias_vistas.is_empty() else "VOLVER A VER LAS GUÍAS", volver_a_ver_guias, "Guias")
	guias.disabled = Progreso.guias_vistas.is_empty()
	_caja.add_child(guias)
	if con_borrar:
		var borrar := Ui.boton("¿SEGURO? PULSA OTRA VEZ" if _confirmando else "BORRAR PROGRESO", borrar_progreso, "Borrar")
		borrar.add_theme_color_override("font_color", Color(1, 0.5, 0.45))
		_caja.add_child(borrar)
		if _confirmando:
			_caja.add_child(Ui.texto("SE PIERDEN LA RUN, LAS MEDALLAS Y TODO LO DESBLOQUEADO", 14, Ui.APAGADO, true))
	_caja.add_child(Ui.boton("VOLVER", cerrar, "Volver"))


func poner_idioma(codigo: String) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_idioma", codigo)
	else:
		TranslationServer.set_locale(codigo)
	_montar()


func poner_temblor(si: bool) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_temblor", si)
	else:
		Fx.temblores = si


func _pantalla_completa(si: bool) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_pantalla_completa", si)


func _deslizador(titulo: String, nombre: String, valor: float, al_cambiar: Callable) -> void:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 12)
	_caja.add_child(fila)
	var l := Ui.texto(titulo, 18, Ui.CREMA)
	l.custom_minimum_size = Vector2(100, 0)
	fila.add_child(l)
	var vol := HSlider.new()
	vol.name = nombre
	vol.min_value = 0
	vol.max_value = 100
	vol.step = 10
	vol.custom_minimum_size = Vector2(220, 24)
	vol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vol.focus_mode = Control.FOCUS_NONE
	vol.value = roundf(valor * 100.0)
	vol.value_changed.connect(al_cambiar)
	fila.add_child(vol)


func poner_volumen_musica(v: float) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_volumen_musica", v / 100.0)


# 0 a 100. Suena uno de prueba para oir como queda.
func poner_volumen_efectos(v: float) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_volumen_efectos", v / 100.0)
	Sonido.efecto("boton")


func volver_a_ver_guias() -> void:
	Progreso.guias_vistas.clear()
	Progreso.guardar()
	_montar()


func borrar_progreso() -> void:
	if not _confirmando:
		_confirmando = true
		_montar()
		return
	_confirmando = false
	Progreso.borrar()
	progreso_borrado.emit()
	_montar()


func cerrar() -> void:
	cerrado.emit()
	queue_free()


func _ajustes() -> Node:
	return get_node_or_null("/root/Ajustes") if is_inside_tree() else null
