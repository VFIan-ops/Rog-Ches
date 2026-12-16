extends Node2D

# El núcleo nace en la corona y llega a la víctima en el fotograma de captura.
const CARGA := 0.21
const CONTACTO := CARGA + 0.25
const AURA := Color("7550ff")
const LUZ := Color("47efff")
const CENTRO := Color("fff7c0")

var recorrido: Vector2
var edad := 0.0


func lanzar(origen: Vector2, destino: Vector2) -> void:
	position = origen + Vector2.UP * 13.0
	recorrido = destino - position
	Sonido.efecto("susurro")
	var reloj := create_tween()
	reloj.tween_method(_avanzar, 0.0, CONTACTO, CONTACTO)
	reloj.tween_callback(_impactar)
	reloj.tween_interval(0.01)
	reloj.tween_callback(queue_free)


func _avanzar(t: float) -> void:
	edad = t
	queue_redraw()


func _impactar() -> void:
	Sonido.efecto("capturar")
	Fx.anillo(get_parent(), position + recorrido, LUZ, 38.0, 3.0, 0.26)
	Fx.estallido(get_parent(), position + recorrido, AURA, 16, 125.0)


func _draw() -> void:
	var carga := smoothstep(0.0, CARGA, edad)
	var vuelo := clampf((edad - CARGA) / (CONTACTO - CARGA), 0.0, 1.0)
	var pos := (recorrido * vuelo).round()
	for i: int in range(12, 0, -1):
		var tramo := vuelo - i * 0.035
		if tramo <= 0.0:
			continue
		var lado := recorrido.normalized().orthogonal() * sin(i * 0.75) * 4.0
		draw_circle((recorrido * tramo + lado).round(), 10.0 - i * 0.7, Color(AURA, 0.6))
		draw_circle((recorrido * tramo - lado).round(), 6.0 - i * 0.45, Color(LUZ, 0.8))
	for i: int in 6:
		var giro := Vector2.RIGHT.rotated(edad * 12.0 + TAU * i / 6.0)
		var punto := (pos + giro * lerpf(28.0, 16.0, carga)).round()
		draw_rect(Rect2(punto - Vector2.ONE, Vector2(3, 3)), CENTRO)
	for i: int in 5:
		draw_circle(pos, (24.0 - i * 2.0) * carga, Color(LUZ, 0.08))
	for i: int in 4:
		var tono: Color = [AURA, LUZ, Color.WHITE, CENTRO][i]
		draw_circle(pos, (13.0 - i * 2.5) * carga, tono)
	draw_rect(Rect2(pos - Vector2(18, 1), Vector2(36, 2)), Color(Color.WHITE, carga))
