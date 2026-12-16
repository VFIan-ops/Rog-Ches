extends Node2D

const CONTACTO := 0.26
var giro := 0.0


func lanzar(desde: Vector2, hasta: Vector2) -> void:
	position = desde
	Sonido.efecto("latigazo")
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		position = desde.lerp(hasta, t) + Vector2.UP * sin(PI * t) * 17.0
		giro = TAU * t + 0.72
		queue_redraw(), 0.0, 1.0, CONTACTO)
	tw.tween_callback(func() -> void:
		Sonido.efecto("capturar")
		FxTajo.crear(get_parent(), FxTajo.Tipo.VERDUGO, desde, hasta, true)
		queue_free())


func _draw() -> void:
	dibujar(self, Vector2.ZERO, giro, 1.45)


static func dibujar(lienzo: Node2D, centro: Vector2, angulo: float, escala: float) -> void:
	lienzo.draw_set_transform(centro, angulo, Vector2.ONE * escala)
	var filo := Color("271221")
	lienzo.draw_rect(Rect2(-3, -11, 6, 24), filo)
	lienzo.draw_rect(Rect2(-1, -8, 2, 19), Color("e59642"))
	for signo: int in [-1, 1]:
		for i: int in 6:
			var alto: int = [4, 5, 6, 10, 9, 6][i]
			var x: int = (i * 2 + 1) * signo - 1
			lienzo.draw_rect(Rect2(x, -5 - alto, 2, alto * 2), filo)
			if i < 5:
				var color := Color("fff4df") if i >= 3 else Color("ce2846")
				lienzo.draw_rect(Rect2(x, -3 - alto, 2, alto * 2 - 4), color)
	lienzo.draw_rect(Rect2(-2, -6, 4, 4), Color("ffcb46"))
	lienzo.draw_set_transform(Vector2.ZERO)
