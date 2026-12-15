class_name FichaJefe
extends Control

# =========================================================
#  LA FICHA DEL JEFE QUE TE ESPERA: se abre pulsando su cartel en el camino,
#  para preparar el equipo con tiempo. Quien es, como se mueve, su pasiva y
#  su oro. Se cierra con un clic, Esc o Espacio.
# =========================================================

signal cerrada

const PANEL := Vector2(920, 530)
const VELO := Color(0.05, 0.04, 0.07)
const X := 252.0
const ANCHO := 430.0
const ENTRA := 0.3

var _panel: PanelJefe
var _velo: ColorRect
var _lista: bool = false      # el clic que la abre no la cierra


static func abrir(padre: Control, id: String) -> FichaJefe:
	var f := FichaJefe.new()
	f.name = "FichaJefe"
	f.z_index = 20
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	padre.add_child(f)
	f._montar(Catalogo.rey(id))
	f._entrar()
	return f


func _montar(rey: ReyDef) -> void:
	var acento: Color = EscenariosJefes.color_nivel(rey.nivel)
	_velo = ColorRect.new()
	_velo.color = VELO
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_velo)
	_panel = PanelJefe.crear(self, Rect2(((Disposicion.PANTALLA - PANEL) / 2.0).round(), PANEL), "Panel")
	_panel.pivot_offset = PANEL / 2.0
	var plinto := PanelJefe.crear(_panel, Rect2(28, 34, 200, 430), "Plinto", acento)
	PanelJefe.retrato(plinto, rey.id, Vector2(100, 390), 260)
	PanelJefe.raya(plinto, Rect2(16, 384, 168, 26), acento)
	PanelJefe.amenaza(_panel, rey, Rect2(X, 30, 166, 42))
	ArteCombate.texto_en(_panel, EscenariosJefes.nombre(rey.id), Rect2(X + 182, 38, 430, 26), 16, EscenariosJefes.color(rey.id, "luz"))
	ArteCombate.texto_en(_panel, rey.nombre, Rect2(X, 76, 620, 48), 34, Ui.CREMA).name = "Titulo"
	_apartado("Pasiva", rey.pasiva_txt, 140, Ui.CREMA, acento)
	_apartado("Movimiento", rey.movimiento_txt, 262, PanelJefe.SUAVE, acento)
	_apartado("Oro", PanelJefe.oro(rey), 384, PanelJefe.SUAVE, acento)
	var marco := PanelJefe.crear(_panel, Rect2(704, 140, 186, 226), "PanelMovimientos", acento)
	PanelJefe.movimientos(marco, rey, Rect2(14, 20, 158, 190))
	ArteCombate.texto_en(_panel, "Pulsa para cerrar", Rect2(0, PANEL.y - 44, PANEL.x, 24), 15, PanelJefe.TENUE, true)


func _apartado(titulo: String, texto: String, y: float, color: Color, acento: Color) -> void:
	PanelJefe.raya(_panel, Rect2(X, y, ANCHO, 12), acento)
	ArteCombate.texto_en(_panel, titulo, Rect2(X, y + 16, ANCHO, 24), 17, acento)
	ArteCombate.texto_en(_panel, texto, Rect2(X, y + 42, ANCHO, 70), 16, color).name = titulo


func _entrar() -> void:
	Sonido.efecto("guia")
	_velo.color.a = 0.0
	_panel.scale = Vector2.ONE * 0.88
	_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_velo, "color:a", 0.86, 0.16)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.14)
	tw.tween_property(_panel, "scale", Vector2.ONE, ENTRA).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void: _lista = true)


func cerrar() -> void:
	if not _lista:
		return
	_lista = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	cerrada.emit()
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_property(_panel, "scale", Vector2.ONE * 0.94, 0.12)
	tw.chain().tween_callback(queue_free)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
		accept_event()
		cerrar()


# Esc cierra la ficha y no la pantalla de detras.
func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and (ev as InputEventKey).pressed and (ev as InputEventKey).keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		cerrar()
