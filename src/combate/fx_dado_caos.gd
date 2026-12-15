class_name FxDadoCaos
extends RefCounted

## Proyecta un dado con sus seis caras sobre el tablero. La tirada real ya
## está resuelta: la rotación termina apoyada con esa cara hacia el jugador.
const CARAS := preload("res://assets/arte/combate/sorteo_dado.png")
const COLUMNAS := 3
const FILAS := 2
const ARISTA_MEDIA := 36.0
const PRIMER_GOLPE := 0.40
const SEGUNDO_GOLPE := 0.66
const TERCER_GOLPE := 0.84
const ASIENTO := 1.04
const VISTA := Vector3(0.37, -0.44, -0.09)
const NORMALES: Array[Vector3] = [
	Vector3.BACK, Vector3.FORWARD, Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.DOWN,
]
const ARRIBA: Array[Vector3] = [
	Vector3.UP, Vector3.UP, Vector3.FORWARD, Vector3.UP, Vector3.UP, Vector3.BACK,
]
const LUZ := Vector3(-0.36, 0.64, 0.68)
const ORO := Color("f6bd65")


static func pintar(lienzo: Node2D, edad: float, resultado: int) -> void:
	var avance: float = clampf(edad / ASIENTO, 0.0, 1.0)
	var suelo: Vector2 = _suelo(avance)
	var altura: float = _altura(edad)
	var pose: Basis = _orientacion(avance, resultado)
	_sombra(lienzo, suelo, altura)
	_impacto(lienzo, _suelo(PRIMER_GOLPE / ASIENTO), edad - PRIMER_GOLPE, 1.0)
	_impacto(lienzo, _suelo(SEGUNDO_GOLPE / ASIENTO), edad - SEGUNDO_GOLPE, 0.48)
	var apoyo: float = ARISTA_MEDIA * (absf(pose.x.y) + absf(pose.y.y) + absf(pose.z.y))
	var centro: Vector2 = suelo - Vector2(0, apoyo + altura)
	for i: int in NORMALES.size():
		_cara(lienzo, centro, pose, i)


static func _suelo(avance: float) -> Vector2:
	var recorre: float = 1.0 - pow(1.0 - avance, 2.45)
	return Vector2(lerpf(-84.0, 4.0, recorre), lerpf(28.0, 50.0, recorre))


static func _altura(edad: float) -> float:
	if edad < PRIMER_GOLPE:
		var cae: float = edad / PRIMER_GOLPE
		return 94.0 * (1.0 - cae * cae)
	if edad < SEGUNDO_GOLPE:
		var bote: float = (edad - PRIMER_GOLPE) / (SEGUNDO_GOLPE - PRIMER_GOLPE)
		return 25.0 * 4.0 * bote * (1.0 - bote)
	var asienta: float = clampf((edad - SEGUNDO_GOLPE) / (TERCER_GOLPE - SEGUNDO_GOLPE), 0.0, 1.0)
	return 8.0 * 4.0 * asienta * (1.0 - asienta)


static func _orientacion(avance: float, resultado: int) -> Basis:
	var normal: Vector3 = NORMALES[resultado]
	var arriba: Vector3 = ARRIBA[resultado]
	var cara := Basis(arriba.cross(normal), arriba, normal)
	var queda: float = 1.0 - avance
	var giro := Vector3(
		TAU * 1.56 * pow(queda, 1.55),
		-TAU * 1.06 * pow(queda, 1.78),
		TAU * 0.36 * pow(queda, 2.15))
	return Basis.from_euler(VISTA) * Basis.from_euler(giro) * cara.transposed()


static func _cara(lienzo: Node2D, centro: Vector2, pose: Basis, i: int) -> void:
	var normal: Vector3 = pose * NORMALES[i]
	if normal.z <= 0.0:
		return
	var arriba: Vector3 = pose * ARRIBA[i]
	var derecha: Vector3 = arriba.cross(normal)
	var puntos := PackedVector2Array([
		_proyectar(centro, normal - derecha + arriba),
		_proyectar(centro, normal + derecha + arriba),
		_proyectar(centro, normal + derecha - arriba),
		_proyectar(centro, normal - derecha - arriba),
	])
	var casilla := Vector2(i % COLUMNAS, floori(float(i) / COLUMNAS))
	# Medio texel dentro de la cara para que el borde no lea la imagen vecina.
	var borde: Vector2 = Vector2(0.5, 0.5) / CARAS.get_size()
	var tam := Vector2(1.0 / COLUMNAS, 1.0 / FILAS)
	var origen: Vector2 = casilla * tam + borde
	var fin: Vector2 = (casilla + Vector2.ONE) * tam - borde
	var uv := PackedVector2Array([origen, Vector2(fin.x, origen.y), fin, Vector2(origen.x, fin.y)])
	var luz: float = 0.57 + maxf(normal.dot(LUZ), 0.0) * 0.42
	lienzo.draw_colored_polygon(puntos, Color(luz, luz, luz), uv, CARAS)


static func _proyectar(centro: Vector2, esquina: Vector3) -> Vector2:
	return centro + Vector2(esquina.x, -esquina.y) * ARISTA_MEDIA


static func _sombra(lienzo: Node2D, suelo: Vector2, altura: float) -> void:
	var nitidez: float = 1.0 - clampf(altura / 115.0, 0.0, 0.8)
	lienzo.draw_set_transform(suelo, 0.0, Vector2(1.0, 0.27))
	lienzo.draw_circle(Vector2.ZERO, lerpf(45.0, 36.0, nitidez), Color(0.05, 0.02, 0.02, 0.48 * nitidez))
	lienzo.draw_circle(Vector2.ZERO, 27.0, Color(0.05, 0.02, 0.02, 0.30 * nitidez))
	lienzo.draw_set_transform(Vector2.ZERO)


static func _impacto(lienzo: Node2D, suelo: Vector2, edad: float, fuerza: float) -> void:
	if edad < 0.0 or edad >= 0.19:
		return
	var paso: float = edad / 0.19
	var alfa: float = (1.0 - paso) * fuerza
	for i: int in 7:
		var direccion: Vector2 = Vector2.from_angle(PI + i * TAU / 7.0)
		var distancia: float = 14.0 + paso * 43.0 * fuerza
		var punto: Vector2 = suelo + direccion * Vector2(distancia, distancia * 0.34)
		lienzo.draw_rect(Rect2(punto.round(), Vector2(3, 2)), Color(ORO, alfa))
