class_name MedidorHerradura
extends MedidorPasiva

# =========================================================
#  LA HERRADURA DEL REY CABALLERO: su MedidorPasiva, con la forma de una
#  herradura boca arriba que se llena un tercio por turno. Al saltar la
#  carga se vacia y salen huellas al galope hasta los movimientos de la barra.
# =========================================================

const R_FUERA := 27.0
const R_DENTRO := 15.0
const ARCO_Y := 12.0             # el centro del arco
const PUNTA_Y := -36.0
const HIERRO := Color("5d5a57")
const POLVO := Color("d7a464")
const HUELLA := Color("503023")
const HUELLAS := 6
const LLEGA := 0.95
const VIVE := 0.7                # lo que dura cada huella

var _forma := PackedVector2Array()


func _ready() -> void:
	_forma.append(Vector2(-R_FUERA - 2, PUNTA_Y))
	_arco(R_FUERA, PI, 0.0)
	_forma.append_array([Vector2(R_FUERA + 2, PUNTA_Y), Vector2(R_DENTRO - 1, PUNTA_Y)])
	_arco(R_DENTRO, 0.0, PI)
	_forma.append(Vector2(-R_DENTRO + 1, PUNTA_Y))


func _arco(radio: float, de: float, a: float) -> void:
	for i: int in 17:
		_forma.append(Vector2.from_angle(lerpf(de, a, i / 16.0)) * radio + Vector2(0, ARCO_Y))


func _tiempos() -> Vector3:
	return Vector3(0.15, 0.45, 1.65)


func _deposito(pulso: float) -> void:
	var sitio := Transform2D(0.0, _centro())
	draw_colored_polygon(Transform2D(0.0, _centro() + Vector2(2, 3)) * _forma, Color(_p["sombra"], 0.8))
	draw_colored_polygon(sitio * _forma, _p["hueco"])
	var abajo: float = ARCO_Y + R_FUERA
	var alto: float = abajo - PUNTA_Y
	var nivel: float = abajo - alto * clampf(_nivel / float(_total), 0.0, 1.0)
	if nivel < abajo - 0.5:
		var caja := PackedVector2Array([Vector2(-40, nivel), Vector2(40, nivel), Vector2(40, abajo + 2), Vector2(-40, abajo + 2)])
		for trozo: PackedVector2Array in Geometry2D.intersect_polygons(_forma, caja):
			draw_colored_polygon(sitio * trozo, Color(_p["liquido"]).lerp(_p["brillo"], pulso * 0.7))
		_raya(nivel, Color(_p["brillo"]).lerp(_p["texto"], pulso))
	for i: int in range(1, _total):
		_raya(abajo - alto * float(i) / float(_total), Color(_p["sombra"], 0.85))
	_clavos()
	var borde: PackedVector2Array = sitio * _forma
	borde.append(borde[0])
	draw_polyline(borde, _p["sombra"], 4.0)
	draw_polyline(borde, HIERRO.lerp(_p["brillo"], pulso * 0.6), 2.0)


# Una raya a esa altura, solo por dentro del hierro.
func _raya(y: float, color: Color) -> void:
	for trozo: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-40, y), Vector2(40, y)]), _forma):
		draw_polyline(Transform2D(0.0, _centro()) * trozo, color, 2.0)


func _clavos() -> void:
	var medio: float = (R_FUERA + R_DENTRO) * 0.5
	var donde: Array[Vector2] = []
	for grados: float in [150.0, 115.0, 65.0, 30.0]:
		donde.append(Vector2.from_angle(deg_to_rad(grados)) * medio + Vector2(0, ARCO_Y))
	for lado: int in [-1, 1]:
		donde.append_array([Vector2(medio * lado, ARCO_Y - 14), Vector2(medio * lado, ARCO_Y - 34)])
	for v: Vector2 in donde:
		draw_rect(Rect2((_centro() + v - Vector2(1.5, 1.5)).round(), Vector2(3, 3)), Color(_p["sombra"], 0.9))


# Las huellas, a la misma distancia una de otra y alternando las patas.
func _enlace() -> void:
	var de: Vector2 = _centro() + Vector2(0, ROTULO.position.y - 8)
	var a: Vector2 = A_MOVIMIENTOS + Vector2(0, 30)      # justo debajo, para no pisar el numero
	var curva := Curve2D.new()
	curva.add_point(de, Vector2.ZERO, Vector2(50, -24) if de.x < a.x else Vector2(-50, -24))
	curva.add_point(a, Vector2(-40, 22) if de.x < a.x else Vector2(40, 22))
	var sale: float = _tiempos().x * 0.5
	for i: int in HUELLAS:
		var edad: float = _edad - sale - float(i) * (LLEGA - sale) / float(HUELLAS)
		if edad < 0.0 or edad >= VIVE:
			continue
		var x: float = curva.get_baked_length() * float(i + 1) / float(HUELLAS)
		var p: Vector2 = curva.sample_baked(x)
		var hacia: Vector2 = (p - curva.sample_baked(maxf(0.0, x - 4.0))).normalized()
		p += hacia.orthogonal() * (7.0 if i % 2 == 0 else -7.0)
		_huella(p, hacia, edad)
		_polvo(p, hacia, edad, i)
	if _edad >= LLEGA:
		_chispazo(LLEGA, 1.0 - smoothstep(LLEGA, LLEGA + 0.3, _edad))


func _huella(p: Vector2, hacia: Vector2, edad: float) -> void:
	var alfa: float = 1.0 - smoothstep(0.15, VIVE, edad)
	var giro: float = hacia.angle() - PI / 2.0      # el arco mira hacia donde va
	var forma: PackedVector2Array = Transform2D(giro, Vector2.ONE * 0.36, 0.0, Vector2.ZERO) * _forma
	draw_colored_polygon(Transform2D(0.0, p + Vector2(1, 2)) * forma, Color(HUELLA, alfa * 0.85))
	draw_colored_polygon(Transform2D(0.0, p) * forma, Color(Color(_p["brillo"]).lerp(POLVO, smoothstep(0.0, 0.25, edad)), alfa * 0.9))


func _polvo(p: Vector2, hacia: Vector2, edad: float, golpe: int) -> void:
	var alfa: float = 1.0 - smoothstep(0.02, 0.45, edad)
	var lado: Vector2 = hacia.orthogonal()
	for i: int in 7:
		var semilla: int = golpe * 23 + i * 19
		var vel: Vector2 = -hacia * float(14 + semilla % 31) + lado * float(semilla % 41 - 20)
		var donde: Vector2 = p + lado * float(semilla % 13 - 6) + vel * edad + Vector2(0, 12.0) * edad * edad
		draw_rect(Rect2(donde.round(), Vector2.ONE * float(2 + semilla % 3)), Color(POLVO, alfa * 0.6))
