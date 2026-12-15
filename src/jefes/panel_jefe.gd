class_name PanelJefe
extends Control

# =========================================================
#  LAS PIEZAS DE LAS PANTALLAS DEL JEFE (VistaJefe y FichaJefe): un panel de
#  madera oscura con su marco dorado y, con acento, un filete y cuatro gemas
#  de ese color; y lo que va dentro: textos que se encogen si no caben, la
#  raya tallada con su gema, el retrato del rey y como se mueve.
# =========================================================

const TONO := Color(0.6, 0.6, 0.6)
const DENTRO := 9.0
const CORTE := 4.0
const FILO := Color("80501c")
const ORO_GEMA := Color("b48536")
const CANTO := Color("100b07")
const SUAVE := Color("dbc69d")
const TENUE := Color("bda17c")
const MINIMO := 10

var _acento: Color
var _raya: bool = false


static func crear(padre: Control, caja: Rect2, nombre: String, acento: Color = Color.TRANSPARENT) -> PanelJefe:
	var p := PanelJefe.new()
	p.name = nombre
	p.position = caja.position
	p.size = caja.size
	p._acento = acento
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(p)
	var madera := ArteCombate.placa_madera(caja.size)
	(madera.get_child(0) as CanvasItem).modulate = TONO
	madera.show_behind_parent = true
	p.add_child(madera)
	return p


# La raya que separa los apartados, con una gema en medio.
static func raya(padre: Control, caja: Rect2, color: Color) -> void:
	var p := PanelJefe.new()
	p.name = "Raya"
	p.position = caja.position
	p.size = caja.size
	p._acento = color
	p._raya = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(p)


func _draw() -> void:
	if _acento.a == 0.0:
		return
	if _raya:
		var medio: Vector2 = size / 2.0
		for lado: int in [-1, 1]:
			draw_line(medio + Vector2(lado * 12, 0), medio + Vector2(lado * (medio.x - 10), 0), FILO, 3.0)
		_gema(medio, 7.0)
		return
	var b: Vector2 = size - Vector2.ONE * DENTRO
	var filete := PackedVector2Array([
		Vector2(DENTRO + CORTE, DENTRO), Vector2(b.x - CORTE, DENTRO), Vector2(b.x, DENTRO + CORTE), Vector2(b.x, b.y - CORTE),
		Vector2(b.x - CORTE, b.y), Vector2(DENTRO + CORTE, b.y), Vector2(DENTRO, b.y - CORTE), Vector2(DENTRO, DENTRO + CORTE),
		Vector2(DENTRO + CORTE, DENTRO)])
	draw_polyline(filete, _acento.darkened(0.35), 1.0)
	for p: Vector2 in [Vector2(10, 10), Vector2(size.x - 10, 10), Vector2(10, size.y - 10), size - Vector2(10, 10)]:
		_gema(p, 4.0)


func _gema(centro: Vector2, radio: float) -> void:
	for capa: Array in [[1.0, CANTO], [0.78, ORO_GEMA], [0.56, _acento]]:
		var r: float = radio * capa[0]
		draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -r), centro + Vector2(r, 0), centro + Vector2(0, r), centro + Vector2(-r, 0)]), capa[1])
	draw_line(centro + Vector2(-radio * 0.4, 0), centro + Vector2(0, -radio * 0.4), _acento.lightened(0.5), 1.0)


# ------------------------------------------------------------ lo de dentro

# Un texto en su caja: si es largo va en varias lineas y, si aun asi no
# cabe, baja de letra.
static func texto(padre: Control, t: String, caja: Rect2, tam: int, color: Color, centrado: bool = false) -> Label:
	t = TranslationServer.translate(t)
	var l := ArteCombate.texto(t, tam, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -3)
	if centrado:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	while tam > MINIMO and ArteCombate.FUENTE.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, caja.size.x, tam).y > caja.size.y:
		tam -= 1
	l.add_theme_font_size_override("font_size", tam)
	l.position = caja.position
	l.size = caja.size
	padre.add_child(l)
	return l


# "Amenaza 2", en su panel y del color de su nivel.
static func amenaza(padre: Control, rey: ReyDef, caja: Rect2) -> void:
	var color: Color = EscenariosJefes.color_nivel(rey.nivel)
	var p := PanelJefe.crear(padre, caja, "Amenaza", color)
	PanelJefe.texto(p, TranslationServer.translate("Amenaza %d") % rey.nivel, Rect2(Vector2.ZERO, caja.size), 16, color, true)


# El rey negro de pie en ese punto, a ese alto.
static func retrato(padre: Control, id: String, pies: Vector2, alto: float) -> TextureRect:
	var tex: Texture2D = FichaCombate.recortar(Encrucijada.textura_rey(id, Bando.NEGRAS))
	var ancho: float = alto * tex.get_width() / tex.get_height()
	var r := ArteRun.imagen(padre, tex, Rect2(pies - Vector2(ancho / 2.0, alto), Vector2(ancho, alto)), "Retrato")
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.pivot_offset = Vector2(ancho / 2.0, alto)
	return r


# A donde se mueve, con su leyenda: verde mueve, rojo ataca.
static func movimientos(padre: Control, rey: ReyDef, caja: Rect2) -> void:
	var patron: Array = FichaCombate.patron("rey", rey)
	var lado: float = FichaColeccion.LADO_REJILLA
	var escala: float = (caja.size.y - 24.0) / lado
	var r := FichaCombate.Rejilla.new()
	r.name = "Movimientos"
	r.size = Vector2.ONE * lado
	r.scale = Vector2.ONE * escala
	r.position = caja.position + Vector2(roundf((caja.size.x - lado * escala) / 2.0), 0)
	r.piezas(patron[0], patron[1])
	padre.add_child(r)
	var leyenda := HBoxContainer.new()
	leyenda.name = "Leyenda"
	leyenda.alignment = BoxContainer.ALIGNMENT_CENTER
	leyenda.add_theme_constant_override("separation", 5)
	leyenda.position = Vector2(caja.position.x, caja.end.y - 20.0)
	leyenda.size = Vector2(caja.size.x, 20)
	leyenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(leyenda)
	for par: Array in [[FichaCombate.MUEVE, "mueve"], [FichaCombate.CAPTURA, "captura"]]:
		if par[1] == "captura" and (patron[1] as Array).is_empty():
			continue
		var muestra := ColorRect.new()
		muestra.color = par[0]
		muestra.custom_minimum_size = Vector2(9, 9)
		muestra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		muestra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		leyenda.add_child(muestra)
		leyenda.add_child(ArteCombate.texto(TranslationServer.translate(par[1]), 13, TENUE))


static func oro(rey: ReyDef) -> String:
	return TranslationServer.translate("%d de oro   +%d por turno") % [rey.oro_inicial, rey.oro_turno]
