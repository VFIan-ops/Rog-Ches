class_name VistaTablas
extends Control

# =========================================================
#  TABLAS: nadie gana. Repetir el combate contra el mismo rival cuesta
#  medallas, 2 mas cada vez (EstadoRun.coste_tablas); si no quieres o no te
#  llega, la run se acaba aqui.
# =========================================================

const PANEL := Rect2(331, 188, 490, 256)
const Y := 188.0

var enc: Encrucijada
var run: EstadoRun


func _init(p_enc: Encrucijada, p_run: EstadoRun) -> void:
	enc = p_enc
	run = p_run
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(ArteRun.pantalla(ArteRun.FONDO_PREMIO))
	ArteRun.titulo(self, tr("TABLAS"), tr("NADIE PUEDE MOVER: EL COMBATE NO DECIDE NADA"))
	ArteRun.medallas(self)
	VistaResumen.retrato(self, run.rey, Bando.BLANCAS, Vector2(110, Y))
	VistaResumen.retrato(self, String(run.rival["rey"]), Bando.NEGRAS, Vector2(852, Y))
	var puede: bool = Progreso.medallas >= run.coste_tablas()
	_decision(puede)
	var y: float = ArteRun.PIE_PREMIO
	if puede:
		ArteRun.boton(self, "REPETIR EL COMBATE", enc.repetir_tablas, "Repetir", Vector2(420, y), 280)
	ArteRun.boton(self, "ACABAR LA RUN", enc.acabar_en_tablas, "Acabar", Vector2(732 if puede else 576, y), 260)


func _decision(puede: bool) -> void:
	var panel: Control = ArteCombate.placa_madera(PANEL.size)
	panel.position = PANEL.position
	add_child(panel)
	var ancho: float = PANEL.size.x - 40
	ArteRun.rotulo(panel, tr("UN NUEVO INTENTO"), Rect2(20, 18, ancho, 36), 26, Ui.CREMA)
	ArteRun.rotulo(panel, tr("REPETIR CONTRA EL MISMO RIVAL CUESTA"), Rect2(20, 60, ancho, 26), 16, Ui.CREMA.darkened(0.15))
	var precio := Ui.medallas(run.coste_tablas(), 40)
	precio.name = "Coste"
	precio.alignment = BoxContainer.ALIGNMENT_CENTER
	precio.position = Vector2(20, 96)
	precio.size = Vector2(ancho, 62)
	panel.add_child(precio)
	ArteRun.rotulo(panel, tr("TIENES %d") % Progreso.medallas, Rect2(20, 168, ancho, 24), 17, Ui.ORO)
	var nota: String = "CADA VEZ QUE REPITES CUESTA MÁS" if puede else "NO TE LLEGA: LA RUN TERMINA AQUÍ"
	ArteRun.rotulo(panel, tr(nota), Rect2(20, 200, ancho, 34), 16, Ui.CREMA if puede else VistaResumen.ROJO, true)
