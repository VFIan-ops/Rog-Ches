extends Node2D

# Evolución se concentra en una casilla. Impulso recorre las piezas del bando.
const ORO := Color("ffbc39")
const CIELO := Color("26defb")
const TINTA := Color("241529")
var tiempo := 0.0
var impulso := false
var sentido := -1.0


func iniciar(centro: Vector2, es_impulso: bool, direccion: int = -1) -> void:
	position = centro
	impulso = es_impulso
	sentido = direccion
	var tw := create_tween()
	tw.tween_method(_avanzar, 0.0, 1.0, 0.59 if impulso else 0.82)
	tw.tween_callback(queue_free)


func _avanzar(t: float) -> void:
	tiempo = t
	modulate.a = 1.0 - smoothstep(0.61, 1.0, t)
	queue_redraw()


func _draw() -> void:
	if impulso:
		_impulso()
	else:
		_corona()


func _impulso() -> void:
	for signo: int in [-1, 1]:
		for i: int in 3:
			var avance := clampf(tiempo * 1.55 - i * 0.15, 0.0, 1.0)
			if avance <= 0.0:
				continue
			var centro := Vector2(signo * 19, sentido * (avance * 39 - 20)).round()
			var punta := centro + Vector2(0, sentido * 5)
			var trazo := PackedVector2Array([centro + Vector2(-6, 0), punta, centro + Vector2(6, 0)])
			draw_polyline(trazo, TINTA, 5.0)
			draw_polyline(trazo, Color.WHITE if i == 0 else CIELO, 3.0)


func _corona() -> void:
	var subir := 1.0 - pow(1.0 - tiempo, 3.0)
	for i: int in 12:
		var fase := fmod(float(i) / 12.0 + tiempo, 1.0)
		var x := sin(fase * TAU) * 28
		var y := 23 - fase * 56
		draw_rect(Rect2(Vector2(x, y).round(), Vector2(3, 4)), ORO if i % 2 == 0 else Color.WHITE)
	for lado: int in [-1, 1]:
		for i: int in 4:
			var alto := (59 - 7 * i) * sin(tiempo * PI)
			draw_rect(Rect2(lado * (16 + 3 * i), 24 - alto, 3, alto), Color(ORO, 0.34))
	draw_set_transform(Vector2(0, 8 - subir * 38).round())
	var corona := PackedVector2Array([Vector2(-13, -7), Vector2(-5, -2), Vector2(0, -10),
		Vector2(5, -2), Vector2(13, -7), Vector2(10, 5), Vector2(-10, 5), Vector2(-13, -7)])
	draw_polyline(corona, TINTA, 5)
	draw_colored_polygon(corona.slice(0, 7), ORO)
	draw_rect(Rect2(-10, 1, 20, 2), Color("fff9bc"))
	draw_rect(Rect2(-2, -2, 4, 4), Color("b82e36"))
