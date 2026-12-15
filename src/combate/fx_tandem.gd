class_name FxTandem
extends Node2D

# =========================================================
#  TANDEM CONATUS: a los pies de cada una de tus piezas salen dos aros de
#  oro, uno por movimiento, y sobre el rey asoma el emblema del gambit.
#  Sigue a las piezas por si se mueven; las que tapa la niebla no se ven.
# =========================================================

const DURACION := 1.15
const ORO := Color("f8c34b")
const ORO_FILO := Color("573510")
const MARFIL := Color("fff0b2")

var _vista: TableroVista
var _bando: String
var _t: float = 0.0
var _emblema: Texture2D   # guardado aqui: si se soltara al acabar de dibujar, saldria en blanco


static func crear(vista: TableroVista, bando: String) -> FxTandem:
	var fx := FxTandem.new()
	fx.name = "Tandem"
	fx._vista = vista
	fx._bando = bando
	fx._emblema = Arte.gambit_hueco("tandem_conatus")
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	vista.capa_fx.add_child(fx)
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURACION:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var t: TableroEstado = _vista.combate.tablero
	var medio: Vector2 = Vector2.ONE * TableroVista.LADO * 0.5
	for c: Vector2i in t.casillas_de(_bando):
		if not _vista.oculta(c):
			for k: int in 2:
				_aro(_vista.origen(c) + medio, (_t - k * 0.30) / 0.40)
	var rey: Vector2i = t.rey_de(_bando)
	if rey == TableroVista.SIN_CASILLA or _vista.oculta(rey):
		return
	var entra: float = clampf(_t / 0.12, 0.0, 1.0)
	var alfa: float = entra * clampf((DURACION - _t) / 0.24, 0.0, 1.0)
	var alto: float = TableroVista.LADO * lerpf(0.56, 0.74, entra)
	var tam := Vector2(alto * _emblema.get_width() / _emblema.get_height(), alto)
	var centro: Vector2 = _vista.origen(rey) + medio - Vector2(0, TableroVista.LADO * (0.35 + 0.04 * _t))
	centro.y = maxf(centro.y, alto * 0.5)
	draw_texture_rect(_emblema, Rect2(centro - tam * 0.5, tam), false, Color(1, 1, 1, alfa))


func _aro(centro: Vector2, f: float) -> void:
	if f <= 0.0 or f >= 1.0:
		return
	var alfa: float = sin(f * PI) * 0.9
	var radio: float = TableroVista.LADO * lerpf(0.16, 0.40, f)
	var pie: Vector2 = centro + Vector2(0, TableroVista.LADO * 0.29)
	var puntos := PackedVector2Array()
	for i: int in 17:
		puntos.append((pie + Vector2.from_angle(i * TAU / 16.0) * radio * Vector2(1.0, 0.3)).round())
	draw_polyline(puntos, Color(ORO_FILO, alfa), 3.0)
	draw_polyline(puntos, Color(ORO, alfa), 1.0)
	for i: int in 4:
		var punto: Vector2 = centro + Vector2.from_angle(i * TAU / 4.0 + PI * 0.25) * radio - Vector2(0, TableroVista.LADO * f * 0.1)
		Pixeles.pixel(self, punto, 2.0, Color(MARFIL, alfa))
