class_name AlambiqueAlquimista
extends AtrezoJefe

# =========================================================
#  EL ALAMBIQUE DEL ALQUIMISTA: cuando evoluciona una pieza, hierven los
#  dos frascos de arriba, el liquido baja por el tubo de cobre y el de abajo
#  suelta vapor.
# =========================================================

const ACIDO := Color("acd843")
const BURBUJA := Color("ecff9a")
const TUBO: Array = [
	Vector2(187, 53), Vector2(201, 60), Vector2(209, 77), Vector2(209, 105),
	Vector2(199, 123), Vector2(195, 141), Vector2(195, 169), Vector2(196, 195),
	Vector2(187, 211), Vector2(170, 214), Vector2(110, 214), Vector2(96, 207), Vector2(101, 190),
]

var _tubo: Curve2D


func _preparar() -> void:
	dura = 2.85
	_tubo = AtrezoJefe.senda(TUBO)


func _draw() -> void:
	if not animando():
		return
	_hervir(Vector2(84, 99), 0.04, 0.69, 0.61)
	_hervir(Vector2(164, 99), 0.12, 0.83, 0.90)
	_gotas()
	_hervir(Vector2(128, 183), 1.15, 2.31, 1.0)
	_vapor()


func _hervir(centro: Vector2, desde: float, hasta: float, fuerza: float) -> void:
	var pulso: float = _pulso(desde, desde + 0.18, hasta - 0.31, hasta) * fuerza
	if pulso <= 0.0:
		return
	draw_set_transform(centro, 0.0, Vector2(1.0, 0.64))
	draw_circle(Vector2.ZERO, 22.0, Color(ACIDO, pulso * 0.24))
	draw_set_transform(Vector2.ZERO)
	var fase: float = (_edad - desde) * 1.68
	for i: int in 12:
		var sube: float = fposmod(fase * (1.0 + 0.08 * (i % 3)) + float(i) * 0.251, 1.0)
		var desvio: float = float((i * 13) % 31 - 15) + sin(sube * TAU + float(i)) * 2.5
		var p: Vector2 = (centro + Vector2(desvio, 15.0 - 31.0 * sube)).round()
		var alfa: float = pulso * smoothstep(0.0, 0.18, sube) * (1.0 - smoothstep(0.76, 1.0, sube))
		draw_circle(p, 1.4 + (i % 4) * 0.65, Color(ACIDO, alfa))
		draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), Color(BURBUJA, alfa))
	var onda: float = 2.0 * sin(fase * TAU)
	draw_line(centro + Vector2(-14, -8), centro + Vector2(-5, -10 + onda), Color(BURBUJA, pulso * 0.7), 2)
	draw_line(centro + Vector2(-5, -10 + onda), centro + Vector2(13, -7), Color(BURBUJA, pulso * 0.7), 2)


func _gotas() -> void:
	var largo: float = _tubo.get_baked_length()
	for i: int in 6:
		var avance: float = (_edad - 0.43 - i * 0.065) / 0.82
		if avance <= 0.0 or avance >= 1.0:
			continue
		var cola: Vector2 = _tubo.sample_baked(maxf(0.0, avance - 0.029) * largo, true).round()
		var p: Vector2 = _tubo.sample_baked(avance * largo, true).round()
		var alfa: float = smoothstep(0.0, 0.09, avance) * (1.0 - smoothstep(0.89, 1.0, avance))
		draw_circle(p, 5.2, Color(ACIDO, alfa * 0.29))
		draw_line(cola, p, Color(ACIDO, alfa * 0.91), 5.5)
		draw_circle(p, 2.1, Color(BURBUJA, alfa))


# La primera voluta sale del lado del corcho; las demas se abren al subir.
func _vapor() -> void:
	for i: int in 7:
		var fase: float = (_edad - 1.52 - float(i) * 0.071) / 0.87
		if fase <= 0.0 or fase >= 1.0:
			continue
		var lado: float = -1.0 if i % 2 == 0 else 1.0
		var desvio: float = sin(fase * 2.8) * (13.0 + i * 2.6) * lado
		var p: Vector2 = (Vector2(144, 122) + Vector2(fase * 29.0 + desvio, -fase * 108.0)).round()
		var radio: float = lerpf(4.0, 19.0, fase)
		var alfa: float = smoothstep(0.0, 0.15, fase) * (1.0 - smoothstep(0.42, 1.0, fase))
		draw_circle(p, radio, Color(ACIDO, alfa * 0.37))
		draw_circle(p - Vector2(radio * 0.29, radio * 0.2), radio * 0.68, Color(BURBUJA, alfa * 0.62))
