class_name MapaJinete
extends AtrezoJefe

# =========================================================
#  EL MAPA DEL JINETE: cuando despliega un caballo, el mapa se desenrolla
#  por la mesa, se marca el camino a puntos, se estampa el sello del caballo
#  y se vuelve a enrollar.
# =========================================================

const CABALLO := preload("res://assets/arte/piezas/caballo_negras.png")
const PLIEGUE := Vector2(17, 187)
const LARGO := 200.0
const CAMINO: Array[Vector2] = [
	Vector2(45, 70), Vector2(67, 87), Vector2(115, 77), Vector2(87, 118), Vector2(110, 142), Vector2(127, 166),
]
# El trozo del propio mapa que da el grano al papel.
const GRANO: Array[Vector2] = [
	Vector2(26, 132), Vector2(79, 132), Vector2(77, 165), Vector2(78, 181),
	Vector2(73, 185), Vector2(33, 184), Vector2(28, 180), Vector2(27, 165),
]
const PAPEL := Color("f7e7c7")
const BORDE := Color("58402d")
const CERA := Color("477f78")
const CERA_HONDA := Color("59442b")
const CERA_FILO := Color("7ab6a0")
const TINTA := Color("255f59")

var _silueta: Rect2


func _preparar() -> void:
	dura = 2.45
	_silueta = Rect2(CABALLO.get_image().get_used_rect())


func _empezar(_casilla: Vector2i) -> void:
	Sonido.efecto("desplegar_mapa", "", 0.53)


func _draw() -> void:
	var largo: float = roundf(LARGO * _pulso(0.0, 0.43, 1.94, dura)) if animando() else 0.0
	if largo < 8.0:
		return
	var base: Vector2 = PLIEGUE + Vector2(17.0, largo)
	var voluta := Vector2(8, minf(largo * 0.32, 24.0))
	var hoja := PackedVector2Array([
		PLIEGUE, PLIEGUE + Vector2(95, 0), base + Vector2(142, -voluta.y), base + Vector2(148, -7),
		base + Vector2(141, 2), base + Vector2(10, -1), base + Vector2(0, -6), base - voluta])
	draw_colored_polygon(Transform2D(0.0, Vector2(4, 9)) * hoja, Color(0.08, 0.08, 0.07, 0.52))
	var uvs := PackedVector2Array()
	for p: Vector2 in GRANO:
		uvs.append(p / LADO)
	draw_polygon(hoja, PackedColorArray([PAPEL]), uvs, dibujo.texture)
	hoja.append(hoja[0])
	draw_polyline(hoja, BORDE, 3.0)
	for linea: Array in [[0.0, Color("c29a66"), 6.0], [3.0, Color("ead0a1"), 2.0]]:
		draw_line(base + Vector2(3, -7 - linea[0]), base + Vector2(143, -6 - linea[0]), linea[1], linea[2])
	_itinerario(largo)


# Los hitos estan fijos en el papel: al enrollarse se tapan.
func _itinerario(largo: float) -> void:
	var avance: float = smoothstep(0.29, 1.02, _edad) * float(CAMINO.size() - 1)
	for i: int in range(1, CAMINO.size()):
		var tramo: float = clampf(avance - float(i - 1), 0.0, 1.0)
		for j: int in 6:
			var t: float = float(j) / 6.0
			var p: Vector2 = CAMINO[i - 1].lerp(CAMINO[i], t)
			if t >= tramo or p.y > largo - 9.0:
				continue
			draw_rect(Rect2((PLIEGUE + p).round() - Vector2.ONE, Vector2(8, 6)), Color("dec39b"))
			draw_rect(Rect2((PLIEGUE + p).round(), Vector2(6, 4)), TINTA)
		if tramo >= 0.75 and CAMINO[i].y < largo - 9.0:
			draw_circle(PLIEGUE + CAMINO[i], 4.0, Color("52645a"))
			draw_circle(PLIEGUE + CAMINO[i], 2.0, Color("ead0a1"))
	var golpe: float = smoothstep(1.02, 1.19, _edad)
	if golpe > 0.0 and CAMINO[-1].y + 15.0 < largo:
		_sello(PLIEGUE + CAMINO[-1] - Vector2(0, (1.0 - golpe) * 15.0), lerpf(20.0, 16.0, golpe))


func _sello(centro: Vector2, radio: float) -> void:
	var cera := PackedVector2Array()
	for i: int in 20:
		cera.append(centro + Vector2.from_angle(float(i) * TAU / 20.0) * (radio + float(i % 3)))
	draw_colored_polygon(Transform2D(0.0, Vector2(2, 4)) * cera, CERA_HONDA)
	draw_colored_polygon(cera, CERA)
	draw_arc(centro, radio - 3.0, 0.0, TAU, 20, CERA_FILO, 2.0)
	var tam: Vector2 = _silueta.size * (25.0 / _silueta.size.y)
	draw_texture_rect_region(CABALLO, Rect2(centro - tam * 0.5, tam), _silueta, Color("29433c"))
