class_name FxDadoCaos
extends RefCounted

## Proyecta un dado con sus seis caras sobre el tablero. La tirada real ya
## está resuelta. Cae rodando, bota y se asienta; luego salta y enseña de
## frente la cara que ha salido, más grande y con un resplandor de su color.
const CARAS := preload("res://assets/arte/combate/sorteo_dado.png")
const COLUMNAS := 3
const FILAS := 2
const ARISTA_MEDIA := 36.0
const PRIMER_GOLPE := 0.34
const SEGUNDO_GOLPE := 0.64
const TERCER_GOLPE := 0.84
const ASIENTO := 1.02
const ENSENA := 1.36                # ya de frente
const SALTO := 34.0
const CRECE := 1.22
const FRENTE := Vector2(0, 46)      # donde se posa al enseñar la cara
const TEMBLOR := 4.0
const DURA_TEMBLOR := 0.16
const RAYOS := 10
const VISTA := Vector3(0.37, -0.44, -0.09)
const NORMALES: Array[Vector3] = [
	Vector3.BACK, Vector3.FORWARD, Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.DOWN,
]
const ARRIBA: Array[Vector3] = [
	Vector3.UP, Vector3.UP, Vector3.FORWARD, Vector3.UP, Vector3.UP, Vector3.BACK,
]
const LUZ := Vector3(-0.36, 0.64, 0.68)
const ORO := Color("f6bd65")


# Lo que se mueve la mesa con cada golpe.
static func temblor(edad: float) -> Vector2:
	var out := Vector2.ZERO
	for golpe: Array in [[PRIMER_GOLPE, 1.0], [SEGUNDO_GOLPE, 0.55], [ENSENA, 0.7]]:
		var t: float = (edad - float(golpe[0])) / DURA_TEMBLOR
		if t >= 0.0 and t < 1.0:
			out.y += sin(t * PI * 3.0) * TEMBLOR * float(golpe[1]) * (1.0 - t)
	return out


static func pintar(lienzo: Node2D, edad: float, resultado: int, color: Color) -> void:
	var avance: float = clampf(edad / ASIENTO, 0.0, 1.0)
	var suelo: Vector2 = _suelo(avance)
	var altura: float = _altura(edad)
	var pose: Basis = _orientacion(avance, resultado)
	var media: float = ARISTA_MEDIA
	if edad > ASIENTO:
		var gira: float = smoothstep(0.0, 1.0, (edad - ASIENTO) / (ENSENA - ASIENTO))
		pose = Basis(Quaternion(pose.orthonormalized()).slerp(Quaternion(_cara_al_frente(resultado)), gira))
		altura = SALTO * sin(gira * PI)
		suelo = suelo.lerp(FRENTE, gira)
		media *= lerpf(1.0, CRECE, gira)
	_resplandor(lienzo, suelo - Vector2(0, media), edad - ENSENA, color)
	_sombra(lienzo, suelo, altura)
	_impacto(lienzo, _suelo(PRIMER_GOLPE / ASIENTO), edad - PRIMER_GOLPE, 1.0)
	_impacto(lienzo, _suelo(SEGUNDO_GOLPE / ASIENTO), edad - SEGUNDO_GOLPE, 0.48)
	_impacto(lienzo, FRENTE, edad - ENSENA, 0.8)
	var apoyo: float = media * (absf(pose.x.y) + absf(pose.y.y) + absf(pose.z.y))
	var centro: Vector2 = suelo - Vector2(0, apoyo + altura)
	for i: int in NORMALES.size():
		_cara(lienzo, centro, pose, i, media)


static func _suelo(avance: float) -> Vector2:
	var recorre: float = 1.0 - pow(1.0 - avance, 2.45)
	return Vector2(lerpf(-84.0, 4.0, recorre), lerpf(28.0, 50.0, recorre))


static func _altura(edad: float) -> float:
	if edad < PRIMER_GOLPE:
		var cae: float = edad / PRIMER_GOLPE
		return 104.0 * (1.0 - cae * cae)
	if edad < SEGUNDO_GOLPE:
		var bote: float = (edad - PRIMER_GOLPE) / (SEGUNDO_GOLPE - PRIMER_GOLPE)
		return 34.0 * 4.0 * bote * (1.0 - bote)
	var asienta: float = clampf((edad - SEGUNDO_GOLPE) / (TERCER_GOLPE - SEGUNDO_GOLPE), 0.0, 1.0)
	return 8.0 * 4.0 * asienta * (1.0 - asienta)


static func _orientacion(avance: float, resultado: int) -> Basis:
	var queda: float = 1.0 - avance
	var giro := Vector3(
		TAU * 1.90 * pow(queda, 1.45),
		-TAU * 1.40 * pow(queda, 1.70),
		TAU * 0.50 * pow(queda, 2.10))
	return Basis.from_euler(VISTA) * Basis.from_euler(giro) * _cara_al_frente(resultado)


# El dado mirando al jugador con la cara 'resultado', derecha.
static func _cara_al_frente(resultado: int) -> Basis:
	var normal: Vector3 = NORMALES[resultado]
	var arriba: Vector3 = ARRIBA[resultado]
	return Basis(arriba.cross(normal), arriba, normal).transposed()


static func _cara(lienzo: Node2D, centro: Vector2, pose: Basis, i: int, media: float) -> void:
	var normal: Vector3 = pose * NORMALES[i]
	if normal.z <= 0.01:
		return
	var arriba: Vector3 = pose * ARRIBA[i]
	var derecha: Vector3 = arriba.cross(normal)
	var puntos := PackedVector2Array([
		_proyectar(centro, normal - derecha + arriba, media),
		_proyectar(centro, normal + derecha + arriba, media),
		_proyectar(centro, normal + derecha - arriba, media),
		_proyectar(centro, normal - derecha - arriba, media),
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


static func _proyectar(centro: Vector2, esquina: Vector3, media: float) -> Vector2:
	return centro + Vector2(esquina.x, -esquina.y) * media


# Rayos y halo del color de lo que ha salido, por detras del dado.
static func _resplandor(lienzo: Node2D, centro: Vector2, edad: float, color: Color) -> void:
	if edad < 0.0:
		return
	var entra: float = clampf(edad / 0.18, 0.0, 1.0)
	var fuerza: float = entra * lerpf(1.0, 0.55, clampf(edad / 0.7, 0.0, 1.0))
	for i: int in RAYOS:
		var dir := Vector2.from_angle(i * TAU / RAYOS + edad * 0.5)
		var lado: Vector2 = dir.orthogonal() * 9.0
		var largo: float = (74.0 if i % 2 == 0 else 60.0) * entra
		lienzo.draw_colored_polygon(PackedVector2Array([centro + dir * largo + lado, centro + dir * largo - lado, centro]),
			Color(color, 0.30 * fuerza))
	for i: int in 4:
		lienzo.draw_circle(centro, 64.0 - i * 6.0, Color(color, 0.09 * fuerza))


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
