class_name VistaPremio
extends Control

# =========================================================
#  LA RECOMPENSA tras ganar a un rival.
#
#  Cada objeto en su soporte: arriba que es ("PIEZA RARA"...), en medio su
#  dibujo (la pieza en su casilla, la carta en su cara, el gambit con su
#  moneda) y abajo el nombre. En un DRAFT se marcan tantos como diga y se
#  pulsa COGER; un directo se coge entero; un COFRE se abre antes de
#  ensenar lo que trae. Abajo, las medallas que da el premio.
# =========================================================

const SOPORTE := Vector2(200, 256)
const DIBUJO := Rect2(20, 54, 160, 162)    # lo de dentro del soporte

var enc: Encrucijada
var run: EstadoRun
var elegidos: Array[int] = []
var _coger: Button
var _fila: HBoxContainer


func _init(p_enc: Encrucijada, p_run: EstadoRun) -> void:
	enc = p_enc
	run = p_run
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(ArteRun.pantalla(ArteRun.FONDO_PREMIO))
	var pr: Dictionary = run.premio
	ArteRun.titulo(self, tr("RECOMPENSA"), _que_toca(pr))
	ArteRun.medallas(self)
	_fila = HBoxContainer.new()
	_fila.name = "Premio"
	_fila.alignment = BoxContainer.ALIGNMENT_CENTER
	_fila.add_theme_constant_override("separation", 20)
	_fila.position = ArteRun.PANO_PREMIO.position + Vector2(0, (ArteRun.PANO_PREMIO.size.y - SOPORTE.y) / 2.0)
	_fila.size = Vector2(ArteRun.PANO_PREMIO.size.x, SOPORTE.y)
	add_child(_fila)
	var draft: bool = String(pr["modo"]) == "draft"
	var items: Array = pr["items"]
	for i: int in items.size():
		_fila.add_child(_objeto(items[i], i, draft))
	var ganadas: int = int(run.ultimo.get("medallas", 0))
	if ganadas > 0:
		var m := ArteRun.cartel(self, Encrucijada.txt_medallas(ganadas, true), Rect2(486, 494, 180, 40), 20, Ui.ORO)
		m.name = "MedallasGanadas"
	_coger = ArteRun.boton(self, "COGER", func() -> void: enc.coger(elegidos), "Coger", Vector2(576, 572), 260)
	_coger.disabled = draft
	if String(pr["modo"]) == "cofre":
		_abrir_cofre()


func _que_toca(pr: Dictionary) -> String:
	match String(pr["modo"]):
		"draft":
			return tr("ELIGE %d") % int(pr["elegir"])
		"cofre":
			return tr("%s: TE LLEVAS TODO") % tr(Encrucijada.COFRE[String(pr["rareza"])])
	return tr("TE LLEVAS")


# Un objeto en su soporte. En un draft es un boton que se marca.
func _objeto(it: Dictionary, i: int, draft: bool) -> Button:
	var tipo: String = String(it["tipo"])
	var id: String = String(it["id"])
	var f: Dictionary = ArteRun.ficha(tipo, id)
	var rareza: String = String(f["rareza"])
	var b := Button.new()
	b.name = "Objeto%d" % i
	b.custom_minimum_size = SOPORTE
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = draft
	b.tooltip_text = Ui.nota("%s\n%s" % [tr(String(f["nombre"])).to_upper(), tr(String(f["texto"]))])
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	ArteRun.imagen(b, ArteRun.SOPORTE, Rect2(Vector2.ZERO, SOPORTE))
	ArteRun.rotulo(b, tr(Encrucijada.cosa(tipo, rareza, false)), Rect2(22, 8, 156, 40), 16, Rareza.COLOR.get(rareza, Ui.ORO))
	var d: Control = ArteRun.dibujo(tipo, id, 120)
	d.position = (DIBUJO.position + (DIBUJO.size - d.size) / 2.0).round()
	b.add_child(d)
	ArteRun.rotulo(b, tr(String(f["nombre"])).to_upper(), Rect2(22, 231, 156, 34), 15, Ui.CREMA, true)
	if draft:
		b.toggled.connect(_marcar.bind(i, b))
	b.mouse_entered.connect(func() -> void: if not b.button_pressed: b.modulate = Ui.BRILLO)
	b.mouse_exited.connect(func() -> void: if not b.button_pressed: b.modulate = Color.WHITE)
	return b


func _marcar(si: bool, i: int, b: Button) -> void:
	if si and not i in elegidos:
		elegidos.append(i)
	elif not si:
		elegidos.erase(i)
	b.modulate = Ui.MARCADO if si else Color.WHITE
	b.position.y = -8 if si else 0
	_coger.disabled = elegidos.size() != int(run.premio["elegir"])


# El cofre se abre (8 dibujos) y despues aparece lo que trae.
func _abrir_cofre() -> void:
	_fila.modulate.a = 0.0
	var cofre := Sprite2D.new()
	cofre.name = "Cofre"
	cofre.texture = ArteRun.COFRE
	cofre.hframes = 8
	cofre.scale = Vector2(2, 2)
	cofre.position = ArteRun.PANO_PREMIO.get_center()
	add_child(cofre)
	var t := create_tween()
	t.tween_interval(0.3)
	t.tween_callback(Sonido.efecto.bind("abrir_sobre"))
	t.tween_property(cofre, "frame", 7, 0.6)
	t.tween_interval(0.25)
	t.tween_property(cofre, "modulate:a", 0.0, 0.2)
	t.parallel().tween_property(_fila, "modulate:a", 1.0, 0.3)
	t.tween_callback(cofre.queue_free)
