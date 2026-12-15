class_name VistaTienda
extends Control

# =========================================================
#  LA TIENDA DE MEDALLAS: desbloqueos para siempre.
#
#  Cinco ofertas, cada una en su expositor: que es, su dibujo, su nombre y
#  abajo el precio, que es el boton de comprar (COMPRADO si ya es tuya).
#  Abajo, VOLVER y CAMBIAR (otras cinco, por una medalla). Ver Progreso.
# =========================================================

const EXPOSITOR := Vector2(190, 280)

var enc: Encrucijada


func _init(p_enc: Encrucijada) -> void:
	enc = p_enc
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(ArteRun.pantalla(ArteRun.FONDO_VITRINA))
	var aviso: String = Encrucijada.jefe_vencido(EstadoRun.actual)
	ArteRun.titulo(self, tr("TIENDA DE MEDALLAS"), aviso if aviso != "" else tr("LO QUE COMPRES ES TUYO PARA SIEMPRE: VA EN EL EQUIPO DE TODAS TUS RUNS"))
	ArteRun.medallas(self)
	var fila := HBoxContainer.new()
	fila.name = "Ofertas"
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 18)
	fila.position = ArteRun.PANO_VITRINA.position + Vector2(0, (ArteRun.PANO_VITRINA.size.y - EXPOSITOR.y) / 2.0)
	fila.size = Vector2(ArteRun.PANO_VITRINA.size.x, EXPOSITOR.y)
	add_child(fila)
	var ofs: Array = Progreso.ver_ofertas()
	if ofs.is_empty():
		ArteRun.rotulo(self, tr("YA LO TIENES TODO"), ArteRun.PANO_VITRINA, 26, Ui.CREMA)
	for i: int in ofs.size():
		fila.add_child(_oferta(ofs[i], i))
	var y: float = ArteRun.PIE_VITRINA
	ArteRun.boton(self, "VOLVER", enc.cerrar_tienda, "Volver", Vector2(190, y), 220)
	var cambiar := ArteRun.boton(self, tr("CAMBIAR (%d)") % Progreso.PRECIO_CAMBIAR, enc.cambiar_ofertas, "Cambiar", Vector2(962, y), 240)
	cambiar.disabled = Progreso.medallas < Progreso.PRECIO_CAMBIAR


func _oferta(o: Dictionary, i: int) -> Control:
	var tipo: String = String(o["tipo"])
	var id: String = String(o["id"])
	var f: Dictionary = ArteRun.ficha(tipo, id)
	var rareza: String = String(f["rareza"])
	var caja := Control.new()
	caja.name = "Oferta%d" % i
	caja.custom_minimum_size = EXPOSITOR
	caja.tooltip_text = Ui.nota("%s\n%s" % [tr(String(f["nombre"])).to_upper(), tr(String(f["texto"]))])
	ArteRun.imagen(caja, ArteRun.EXPOSITOR, Rect2(Vector2.ZERO, EXPOSITOR))
	var que: String = tr("REY DE NIVEL %d") % Catalogo.rey(id).nivel if tipo == "rey" else tr(Encrucijada.cosa(tipo, rareza, false))
	ArteRun.rotulo(caja, que, Rect2(28, 26, 134, 20), 13, Rareza.COLOR.get(rareza, Ui.ORO))
	var d: Control = ArteRun.dibujo(tipo, id, 100)
	d.position = (Vector2(95, 104) - d.size / 2.0).round()
	caja.add_child(d)
	ArteRun.rotulo(caja, tr(String(f["nombre"])).to_upper(), Rect2(28, 164, 134, 44), 15, Ui.CREMA, true)
	# el precio es el boton
	var b := Button.new()
	b.name = "Comprar"
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(22, 216)
	b.size = Vector2(146, 34)
	b.disabled = bool(o["comprado"]) or Progreso.medallas < int(o["precio"])
	ArteCombate.boton_placa(b, 34)
	if bool(o["comprado"]):
		b.text = tr("COMPRADO")
	else:
		b.text = "%d" % int(o["precio"])
		b.icon = Ui.TEX_MEDALLA
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 16)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(enc.comprar.bind(i))
	caja.add_child(b)
	return caja
