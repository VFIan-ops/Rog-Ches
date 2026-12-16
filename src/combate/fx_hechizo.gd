extends Node2D

# Una animación por objetivo visible. Las coordenadas pertenecen a la capa
# del tablero, por lo que también siguen el zoom y el tamaño de casilla.
const Motivos := preload("res://src/combate/motivos_cartas.gd")
const TINTA := Color("23152d")
const BLANCO := Color("fff7dc")
var familia: String
var emblema: String
var fuerza: int
var luz: Color
var t := 0.0
var sentido: int
var origen: Vector2
var cantidad: int
var compacto: bool


func iniciar(id: String, destino: Vector2, desde: Vector2, direccion: int, cambio_oro: int, grupo: bool, retraso: float) -> void:
	var ficha: Array = Motivos.CARTAS[id]
	familia = ficha[0]
	emblema = ficha[1]
	fuerza = ficha[3]
	luz = Motivos.COLORES[familia]
	position = destino
	origen = desde - destino
	sentido = direccion
	cantidad = cambio_oro
	compacto = grupo
	if cantidad < 0:
		luz = Color("ff7459")
	visible = false
	var reloj := create_tween()
	if retraso > 0:
		reloj.tween_interval(retraso)
	reloj.tween_method(_avanzar, 0.0, 1.0, 0.71 + fuerza * 0.07)
	reloj.tween_callback(queue_free)


func _avanzar(progreso: float) -> void:
	t = progreso
	visible = true
	modulate.a = smoothstep(0.0, 0.09, t) * (1.0 - smoothstep(0.68, 1.0, t))
	queue_redraw()


func _draw() -> void:
	var centro := Vector2(0, -18.0 - 12.0 * smoothstep(0.1, 0.85, t))
	var escala := 2 if compacto else 3
	var pulso := sin(t * PI)
	match familia:
		"oro", "oferta":
			_monedas()
		"avance", "retirar":
			_estelas(1 if familia == "retirar" else sentido)
		"invocar", "revivir", "ascenso", "cura":
			_surtidor()
		"pacto", "marca", "sello":
			_conjuro()
		"hielo", "sangre", "veneno":
			_lluvia()
		"golpe", "corte", "peligro":
			_impacto()
		"paso", "hilo":
			_enlace()
		"escudo":
			_muralla()
	if familia in ["marca", "sello", "pacto"]:
		centro.y += 5.0 * sin(TAU * t)
	if familia == "peligro":
		centro.x += roundf(3.0 * sin(36 * t) * pulso)
	if familia == "oro" and cantidad != 0:
		var s := "%+d" % cantidad
		var pos := centro + Vector2(-32, 5)
		draw_string_outline(ArteCombate.FUENTE, pos, s, HORIZONTAL_ALIGNMENT_CENTER, 64, 21, 5, TINTA)
		draw_string(ArteCombate.FUENTE, pos, s, HORIZONTAL_ALIGNMENT_CENTER, 64, 21, luz)
		centro.x -= 27
	_icono(centro.round(), escala)


func _icono(p: Vector2, lado: int) -> void:
	var filas: Array = Motivos.ICONOS[emblema]
	var radio := lado * 5 + 1
	draw_circle(p, radio + 3, Color(luz, 0.19))
	draw_circle(p, radio, TINTA)
	draw_circle(p, radio - 1, luz)
	draw_circle(p, radio - 3, TINTA)
	for y: int in 7:
		for x: int in 7:
			if int(filas[y]) & (64 >> x):
				var color := BLANCO if y < 2 or y == int(t * 11) - 2 else luz
				draw_rect(Rect2(p + (Vector2(x, y) - Vector2(3.5, 3.5)) * lado, Vector2.ONE * lado), color)


func _monedas() -> void:
	for i: int in 4 + fuerza:
		var f := clampf(t * 1.55 - i * 0.08, 0.0, 1.0)
		var x := (-1 if i % 2 else 1) * (12 + i * 3)
		var p := Vector2(x * sin(f * PI), 15 - 33 * f - 17 * sin(f * PI))
		if cantidad < 0:
			p.y = -p.y
		var w := roundf(2 + 4 * absf(cos(f * TAU * 2)))
		draw_rect(Rect2(p - Vector2(w, 6), Vector2(w * 2, 12)), TINTA)
		draw_rect(Rect2(p - Vector2(w - 1, 5), Vector2(w * 2 - 2, 10)), luz)
		draw_rect(Rect2(p - Vector2(1, 3), Vector2(2, 5)), BLANCO)


func _estelas(direccion: int) -> void:
	for i: int in 3 + fuerza:
		for signo: int in [-1, 1]:
			var f := fmod(t * 1.35 + i * 0.19, 1.0)
			var pos := Vector2(signo * (12 + i * 3), direccion * (57 * f - 30))
			draw_rect(Rect2(pos.round(), Vector2(2, -direccion * 14)).abs(), Color(luz, sin(PI * f)))
			draw_rect(Rect2(pos.round(), Vector2(3, 3)), BLANCO)


func _surtidor() -> void:
	for i: int in 10 + fuerza * 2:
		var f := fmod(t * 1.2 + i * 0.31, 1.0)
		var a := i * 2.4 + t * 5
		var p := Vector2(cos(a) * (21 + 5 * f), 24 - 51 * f + 6 * sin(a)).round()
		draw_rect(Rect2(p, Vector2(3, 4)), luz)
		if familia == "cura" or familia == "revivir":
			draw_rect(Rect2(p + Vector2(-2, 1), Vector2(7, 2)), BLANCO)
		else:
			draw_rect(Rect2(p + Vector2.DOWN * 4, Vector2(3, 13)), Color(luz, 0.33))
	draw_set_transform(Vector2(0, 21), 0, Vector2(1, 0.28))
	draw_arc(Vector2.ZERO, 15 + sin(t * PI) * 13, 0, TAU, 24, luz, 3)
	draw_set_transform(Vector2.ZERO)


func _conjuro() -> void:
	var radio := 24 + 14 * pow(1.0 - t, 3.0)
	for i: int in 6:
		var a := i * PI / 3 + t * 2.0
		draw_arc(Vector2.ZERO, radio, a, a + 0.81, 8, TINTA, 4)
		draw_arc(Vector2.ZERO, radio, a, a + 0.81, 8, luz, 2)
		draw_rect(Rect2(Vector2.from_angle(a) * radio - Vector2.ONE * 2, Vector2.ONE * 4), BLANCO)
	if familia == "sello":
		for lado: int in [-1, 1]:
			var x := 34 - 16 * smoothstep(0.0, 0.4, t)
			draw_line(Vector2(lado * x, -16), Vector2(lado * x, 16), luz, 3)


func _lluvia() -> void:
	for i: int in 9 + fuerza * 3:
		var f := fmod(t * 1.42 + i * 0.39, 1.0)
		var p := Vector2((i * 13) % 51 - 25, 55 * f - 30)
		if familia == "veneno":
			p.y *= -1
			p.x += sin(f * TAU) * 6
			draw_arc(p, 2 + f * 3, 0, TAU, 10, luz, 2)
		elif familia == "sangre":
			draw_rect(Rect2(p, Vector2(3, 9)), luz)
			draw_circle(p + Vector2(1, 8), 3, Color("a30834"))
		else:
			p.x += 8 * sin(f * PI)
			draw_line(p, p + Vector2(6, -8), luz, 2)
			draw_rect(Rect2(p, Vector2(3, 3)), Color.WHITE)


func _impacto() -> void:
	for i: int in 10:
		var dir := Vector2.from_angle(TAU * i / 10 + 0.2)
		var r := 8 + 30 * (1.0 - pow(1.0 - t, 4.0))
		draw_line(dir * r, dir * (r + 10 * (1 - t)), luz, 3)
	if familia == "corte" and t < 0.52:
		var p := Vector2(1, -1) * lerpf(-22, 22, t / 0.52)
		draw_line(p, p + Vector2(-17, 17), luz, 6)
		draw_line(p, p + Vector2(-17, 17), BLANCO, 2)
	if familia == "peligro":
		draw_arc(Vector2.ZERO, 21, -PI / 2, TAU * t - PI / 2, 26, luz, 3)


func _enlace() -> void:
	if origen.length() > 0:
		for i: int in 9:
			var f := fmod(i / 9.0 + t * 1.6, 1.0)
			var p := origen * (1.0 - f) + origen.normalized().orthogonal() * sin(f * PI) * 13
			draw_circle(p, 4, TINTA)
			draw_circle(p, 2.5, BLANCO if i % 3 == 0 else luz)
	else:
		for i: int in 8:
			var p := Vector2.from_angle(TAU * i / 8 + t * 1.7) * 27
			draw_line(p * 0.56, p, luz, 2)
			draw_circle(p, 2, BLANCO)


func _muralla() -> void:
	for i: int in 7:
		var x := (i - 3) * 8
		var alto := smoothstep(i * 0.04, 0.45 + i * 0.04, t) * (14 + absf(x))
		draw_rect(Rect2(x - 3, 23 - alto, 7, alto), Color(luz, 0.44))
		draw_rect(Rect2(x - 3, 23 - alto, 7, 3), BLANCO)
