class_name VistaResumen
extends Control

# =========================================================
#  LA RUN ACABADA: tu rey (caido, si perdiste) y el resumen de la run.
#  NUEVA RUN vuelve a la eleccion de rey; MENU, al menu.
# =========================================================

var enc: Encrucijada
var run: EstadoRun


func _init(p_enc: Encrucijada, p_run: EstadoRun) -> void:
	enc = p_enc
	run = p_run
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(ArteRun.pantalla(ArteRun.FONDO_PREMIO))
	if run.ganada:
		ArteRun.titulo(self, tr("¡RUN COMPLETADA!"), tr("HAS VENCIDO A TODOS LOS JEFES"))
	else:
		ArteRun.titulo(self, tr("FIN DE LA RUN"), tr("RUN TERMINADA: %d VICTORIAS") % run.victorias)
	ArteRun.medallas(self)
	_retrato()
	_cuentas()
	ArteRun.boton(self, "MENÚ", enc.ir_al_menu, "Menu", Vector2(420, ArteRun.PIE_PREMIO), 220)
	ArteRun.boton(self, "NUEVA RUN", enc.nueva_run, "NuevaRun", Vector2(732, ArteRun.PIE_PREMIO), 260)


func _retrato() -> void:
	var marco: Control = ArteCombate.placa_madera(Vector2(190, 250))
	marco.position = Vector2(110, 188)
	add_child(marco)
	var rey := ArteRun.imagen(self, Encrucijada.textura_rey(run.rey, Bando.BLANCAS), Rect2(140, 206, 130, 170), "Rey")
	if not run.ganada:
		# caido: torcido y apagado
		rey.pivot_offset = rey.size / 2.0
		rey.rotation_degrees = -14.0
		rey.modulate = Color(0.84, 0.78, 0.68)
	ArteRun.rotulo(self, tr(Catalogo.rey(run.rey).nombre).to_upper(), Rect2(118, 382, 174, 44), 16, Ui.CREMA, true)


func _cuentas() -> void:
	var caja := Rect2(350, 186, 690, 260)
	ArteRun.rotulo(self, tr("RESUMEN DE LA RUN"), Rect2(caja.position, Vector2(caja.size.x, 34)), 22, Ui.ORO).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var jefes: Array[String] = []
	for j: String in run.jefes_vencidos:
		jefes.append(tr(Catalogo.rey(j).nombre).to_upper())
	var filas: Array = [
		["REY", tr(Catalogo.rey(run.rey).nombre).to_upper()],
		["COMBATES GANADOS", str(run.victorias)],
		["JEFES VENCIDOS", ", ".join(jefes) if not jefes.is_empty() else "0"],
		["MEDALLAS GANADAS", str(run.medallas)],
	]
	var lista := VBoxContainer.new()
	lista.name = "Resumen"
	lista.position = caja.position + Vector2(0, 44)
	lista.size = Vector2(caja.size.x, 0)
	lista.add_theme_constant_override("separation", 0)
	add_child(lista)
	for i: int in filas.size():
		var banda := PanelContainer.new()
		var fondo := StyleBoxFlat.new()
		fondo.bg_color = Color(0.035, 0.008, 0.005, 0.38 if i % 2 == 0 else 0.12)
		fondo.content_margin_left = 12
		fondo.content_margin_right = 12
		banda.add_theme_stylebox_override("panel", fondo)
		banda.custom_minimum_size = Vector2(caja.size.x, 40)
		lista.add_child(banda)
		var fila := HBoxContainer.new()
		banda.add_child(fila)
		var etiqueta := Ui.texto(String(filas[i][0]), 18, Ui.CREMA.darkened(0.15))
		etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(etiqueta)
		var valor := Ui.texto(String(filas[i][1]), 18, Ui.CREMA)
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		fila.add_child(valor)
