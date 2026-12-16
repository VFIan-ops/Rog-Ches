extends Node2D

# El blasón se forja sobre la unidad y se recoge en el distintivo de la esquina.
const ORO := Color("ffcd59")
const FILO := Color("251933")
const ACERO := Color("385898")
const LUZ := Color("a6efff")
const SELLO := Vector2(19, -18)
const FILAS := [7, 7, 7, 7, 7, 7, 7, 6, 6, 5, 4, 3, 2, 1]
var avance := 0.0


func formar(centro: Vector2) -> void:
	position = centro
	Sonido.efecto("cerrojo")
	var tw := create_tween()
	tw.tween_method(_avanzar, 0.0, 1.0, 0.75)
	tw.tween_callback(queue_free)


func _avanzar(t: float) -> void:
	avance = t
	queue_redraw()


static func escudo(lienzo: Node2D, pos: Vector2, escala: float) -> void:
	for i: int in FILAS.size():
		var ancho: int = FILAS[i]
		var y: float = (i - 7) * escala
		for j: int in mini(3, ancho):
			var color: Color = [FILO, ORO, ACERO][j]
			if i < j or i > 13 - j:
				break
			var w: float = (ancho - j) * escala
			lienzo.draw_rect(Rect2(pos + Vector2(-w, y), Vector2(w * 2, escala)), color)
	# Almenas, cuerpo y puerta de la torre.
	for x: int in [-3, -1, 1]:
		lienzo.draw_rect(Rect2(pos + Vector2(x, -4) * escala, Vector2(1, 2) * escala), LUZ)
	lienzo.draw_rect(Rect2(pos + Vector2(-3, -2) * escala, Vector2(6, 1) * escala), LUZ)
	lienzo.draw_rect(Rect2(pos + Vector2(-2, -1) * escala, Vector2(4, 4) * escala), Color.WHITE)
	lienzo.draw_rect(Rect2(pos + Vector2(-1, 1) * escala, Vector2(2, 2) * escala), FILO)


func _draw() -> void:
	var alzar := smoothstep(0.0, 0.34, avance)
	var recoger := smoothstep(0.53, 1.0, avance)
	var centro := Vector2(0, 17.0 - 20.0 * alzar).lerp(SELLO, recoger)
	var pulso := sin(PI * avance)
	for i: int in 8:
		var angulo := TAU * i / 8.0
		var dir := Vector2.RIGHT.rotated(angulo)
		var p := dir * (18.0 + 17.0 * alzar)
		draw_line(p, p + dir * 9.0 * pulso, Color(ORO, pulso), 2.0)
		draw_circle(dir * 25.0, 11.0, Color(LUZ, pulso * 0.18))
	escudo(self, centro.round(), 1.0 + 2.0 * alzar * (1.0 - recoger))
