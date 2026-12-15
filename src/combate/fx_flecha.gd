class_name FxFlecha
extends Node2D

# =========================================================
#  LA FLECHA del arquero (caballo arquero y rey arquero), en tres tiempos:
#     tensar(0..1)   el arco se tensa y la flecha retrocede
#     volar(0..1)    sale en parabola baja, con estela de plumas
#     impactar()     se clava y salta un destello con astillas (si acierta)
#  Metal crema y plumas ocres las blancas; acero y plumas azules las negras.
# =========================================================

enum Fase { TENSION, VUELO, IMPACTO }

const IMPACTO := 0.23

var _fase := Fase.TENSION
var _avance: float = 0.0
var _edad: float = 0.0
var _paso: float = TableroVista.LADO
var _orilla := Vector2.ZERO
var _dir := Vector2.RIGHT
var _metal: Color
var _pluma: Color
var _acierto: bool = true


static func crear(capa: Node2D, desde: Vector2, donde: Vector2, bando: String) -> FxFlecha:
	var f := FxFlecha.new()
	f.name = "Flecha"
	f._dir = (donde - desde).normalized()
	f._orilla = donde - desde - f._dir * f._paso * 0.21 + Vector2.UP * f._paso * 0.16
	f._metal = Color("fff0bc") if bando == Bando.BLANCAS else Color("e4eeff")
	f._pluma = Color("ca9147") if bando == Bando.BLANCAS else Color("8b9bca")
	f.position = desde + f._dir * f._paso * 0.21 + Vector2.DOWN * f._paso * 0.035
	capa.add_child(f)
	return f


func tensar(v: float) -> void:
	_avance = v
	queue_redraw()


func volar(v: float) -> void:
	_fase = Fase.VUELO
	_avance = v
	queue_redraw()


func impactar(acierto: bool) -> void:
	_fase = Fase.IMPACTO
	_acierto = acierto
	_edad = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_edad += delta
	if _edad >= (IMPACTO if _fase == Fase.IMPACTO else 2.0):
		queue_free()
	elif _fase == Fase.IMPACTO:
		queue_redraw()


func _draw() -> void:
	match _fase:
		Fase.TENSION:
			var normal: Vector2 = _dir.orthogonal()
			var punta: Vector2 = _dir * _paso * lerpf(0.16, 0.02, _avance)
			var cuerda: Vector2 = punta - _dir * _paso * 0.30
			var alto: Vector2 = normal * _paso * 0.15
			draw_polyline(PackedVector2Array([_pixel(alto), _pixel(cuerda), _pixel(-alto)]),
				Color(_metal, lerpf(0.20, 0.88, _avance)), _paso / 43.0)
			_flecha(punta, _dir, lerpf(0.43, 1.0, _avance))
		Fase.VUELO:
			var punta2: Vector2 = _trayectoria(_avance)
			var dir: Vector2 = (punta2 - _trayectoria(_avance - 0.015)).normalized()
			for i: int in range(1, 7):
				var a: float = maxf(_avance - float(i) * 0.041, 0.0)
				var b: float = maxf(a - 0.04, 0.0)
				if a > b:
					draw_line(_pixel(_trayectoria(a)), _pixel(_trayectoria(b)), Color(_pluma, 0.63 - float(i) * 0.075), _paso * 0.027)
			_flecha(punta2, dir, 1.0)
		Fase.IMPACTO:
			_impacto()


func _trayectoria(v: float) -> Vector2:
	return _orilla * v + Vector2.UP * sin(PI * v) * _paso * 0.19


func _flecha(punta: Vector2, dir: Vector2, alfa: float) -> void:
	var normal: Vector2 = dir.orthogonal()
	var talon: Vector2 = punta - dir * _paso * 0.31
	var cuello: Vector2 = punta - dir * _paso * 0.10
	var extremo: Vector2 = normal * _paso * 0.045
	var pluma: Vector2 = talon + dir * _paso * 0.08
	draw_line(_pixel(talon), _pixel(cuello), Color(0.18, 0.11, 0.12, alfa), _paso * 0.056)
	draw_line(_pixel(talon), _pixel(cuello), Color(_pluma, alfa), _paso * 0.027)
	draw_colored_polygon(PackedVector2Array([talon - extremo, pluma - extremo * 0.65,
		pluma + extremo * 0.65, talon + extremo]), Color(_pluma, alfa))
	draw_colored_polygon(PackedVector2Array([punta, cuello - extremo, cuello + extremo]), Color(_metal, alfa))


func _impacto() -> void:
	var f: float = _edad / IMPACTO
	var dir: Vector2 = (_orilla - _trayectoria(0.96)).normalized()
	_flecha(_orilla, dir.rotated(f * 0.14), (1.0 - f) * 0.80)
	if not _acierto:
		return
	var pico: float = _paso * lerpf(0.10, 0.22, minf(f * 4.0, 1.0))
	var alfa: float = 1.0 - smoothstep(0.0, 0.68, f)
	var normal: Vector2 = dir.orthogonal()
	var centro: Vector2 = _pixel(_orilla)
	draw_line(centro - dir * pico, centro + dir * pico * 0.65, Color(_metal, alfa), _paso * 0.049)
	draw_line(centro - normal * pico * 0.63, centro + normal * pico * 0.63, Color(_metal, alfa), _paso * 0.026)
	for i: int in 7:
		var angulo: float = float(i - 3) * 0.43
		var recorrido: float = _paso * (0.25 + float(i % 3) * 0.11)
		var pos: Vector2 = _pixel(centro + dir.rotated(angulo) * recorrido * (1.0 - pow(1.0 - f, 3.0)))
		var lado: float = _paso / (29.0 if i % 3 == 0 else 41.0)
		draw_rect(Rect2(pos, Vector2(lado, lado)), Color(_pluma, 1.0 - f))


func _pixel(punto: Vector2) -> Vector2:
	return punto.snapped(Vector2.ONE * _paso / 48.0)
