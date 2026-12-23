extends RefCounted

# Trazo local a la casilla. Las chispas siguen recorridos fijos para que
# la animación nunca consuma tiradas del combate.
const DURACION := 0.86
const TINTA := Color("260e28")
const LUZ := Color("fff3cf")
const ROJO := Color("ff3953")
const LILA := Color("df8cff")


static func dibujar(n: Node2D, id: String, f: float) -> void:
	n.modulate.a = smoothstep(0, 0.07, f) * (1.0 - smoothstep(0.65, 1, f))
	match id:
		"gelu":
			_escarcha(n, f)
		"sanguis":
			_herida(n, f)
		"vulnus":
			_cura_rota(n, f)
		"hypnosis":
			_mirada(n, f)
		"exitum":
			_detonacion(n, f)
		"instabilis":
			_grieta(n, f)


static func _trazo(n: Node2D, a: Vector2, b: Vector2, color: Color, grosor := 3.0) -> void:
	n.draw_line(a.round(), b.round(), TINTA, grosor + 2)
	n.draw_line(a.round(), b.round(), color, grosor)


# Dos tajos y gotas que se desprenden siguiendo una parábola.
static func _herida(n: Node2D, f: float) -> void:
	for i: int in 2:
		var t := clampf((f - i * 0.13) * 2.2, 0, 1)
		var inicio := Vector2(12 + i * 9, -23 + i * 5)
		var corte := Vector2(-32, 37)
		if t > 0 and t < 1:
			var a := inicio + corte * t * t * t
			var b := inicio + corte * (1.0 - pow(1 - t, 3))
			_trazo(n, a, b, ROJO, 5)
			n.draw_line(a, b, LUZ, 1)
	for i: int in 8:
		var t := clampf((f - 0.16 - 0.05 * (i % 3)) * 1.4, 0, 1)
		var p := Vector2((1 if i % 2 else -1) * (10 + i * 3) * t, 48 * t * t - (26 + i * 3) * t)
		n.draw_rect(Rect2(p.round(), Vector2(4, 6)), Color("98203c"))
		n.draw_rect(Rect2(p.round(), Vector2(3, 4)), ROJO)


# El copo se abre en seis ramas y se deshace sobre el hielo persistente.
static func _escarcha(n: Node2D, f: float) -> void:
	var r := 22 * smoothstep(0, 0.4, f)
	var interior := smoothstep(0.35, 0.88, f)
	for i: int in 6:
		var dir := Vector2.from_angle(PI * i / 3 + PI * 0.5)
		var p := dir * r
		_trazo(n, p * interior, p, Color("a6faff"), 2)
		for lado: int in [-1, 1]:
			var q := p * 0.57
			var punta := q + dir.rotated(lado * PI / 4) * r * 0.38
			_trazo(n, q.lerp(punta, interior), punta, Color.WHITE, 2)


# La cruz de curación se abre en dos y la herida queda sellada.
static func _cura_rota(n: Node2D, f: float) -> void:
	var abre := smoothstep(0.22, 0.6, f)
	for s: int in [-1, 1]:
		var p := Vector2(s * 12 * abre, -12 + 6 * abre)
		var color := Color("71ffb3").lerp(ROJO, abre)
		_trazo(n, p, p + Vector2(s * 13, 0), color, 7)
		_trazo(n, p, p + Vector2(0, s * 13), color, 7)
	var corte := smoothstep(0.17, 0.37, f)
	if corte > 0:
		var a := Vector2(-16, 5)
		_trazo(n, a, a + Vector2(32, -32) * corte, ROJO, 4)


static func _mirada(n: Node2D, f: float) -> void:
	var apertura := smoothstep(0.0, 0.24, f) * (1.0 - smoothstep(0.62, 0.92, f))
	for i: int in 3:
		var angulo := f * 5 + TAU * i / 3
		n.draw_arc(Vector2.ZERO, 30 - 7 * apertura, angulo, angulo + 1.42, 10, LILA, 2)
	if apertura < 0.05:
		return
	var centro := Vector2(0, -6)
	for lado: int in [-1, 1]:
		var borde := centro + Vector2(0, 10 * apertura * lado)
		_trazo(n, centro + Vector2.LEFT * 18, borde, LILA)
		_trazo(n, centro + Vector2.RIGHT * 18, borde, LILA)
	var iris := centro + Vector2(sin(f * TAU) * 4, 0)
	n.draw_circle(iris, 8 * apertura, TINTA)
	n.draw_circle(iris, 5 * apertura, LILA)
	n.draw_circle(iris, 2 * apertura, LUZ)


static func _detonacion(n: Node2D, f: float) -> void:
	var r := 8 + 49 * (1 - pow(1 - f, 4))
	for i: int in 8:
		var dir := Vector2.from_angle(PI * i / 4)
		var p := r * dir
		n.draw_arc(Vector2.ZERO, r, i * PI / 4 - 0.25, i * PI / 4 + 0.25, 6, Color("ff7a28", 1 - f), 4)
		_trazo(n, p - dir * (1 - f) * 17, p, LUZ, 2)


static func _grieta(n: Node2D, f: float) -> void:
	for i: int in 6:
		var dir := Vector2.from_angle(TAU * i / 6 + 0.18)
		var rotura := 1 - smoothstep(0.36, 0.78, f)
		var p := dir * (28 * rotura)
		var codo := p * 0.52 + dir.orthogonal() * 5
		_trazo(n, p, codo, LILA)
		_trazo(n, codo, Vector2.ZERO, Color("a666ff"))
		n.draw_rect(Rect2(p.round(), Vector2(4, 4)), LUZ)
	n.draw_circle(Vector2.ZERO, 12 * sin(PI * f), TINTA)


static func descarga(n: Node2D, segundos: float, techo: float) -> void:
	if segundos > 0.30:
		return
	var altura := minf(96, techo + 27)
	var a := Vector2(0, -altura)
	for i: int in range(1, 7):
		var b := Vector2(0 if i == 6 else 9 * sin(i * 4 + floorf(segundos * 22)), -altura * (1 - i / 6.0))
		n.draw_line(a, b, Color("49abff", 0.64), 7)
		n.draw_line(a, b, Color.WHITE, 2)
		a = b
