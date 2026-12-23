class_name PolvoPixel
extends Node2D

# =========================================================
#  POLVO DE PIXELES: motas cuadradas que saltan, caen y se consumen, siempre
#  en la rejilla del dibujo. Lo sueltan las piezas que se arrastran: la
#  estela que dejan y el golpe al posarse (FxArrastre, FxArrastreSuelo).
# =========================================================

const PX := 2.0
const TOPE := 90

var _motas: Array[Dictionary] = []


func _ready() -> void:
	set_process(false)


func mota(punto: Vector2, velocidad: Vector2, color: Color, vida: float = 0.45, lado: int = 2, peso: float = 170.0) -> void:
	if _motas.size() >= TOPE:
		_motas.pop_front()
	_motas.append({"punto": punto, "velocidad": velocidad, "color": color, "vida": vida, "edad": 0.0, "lado": lado, "peso": peso})
	set_process(true)


# Sale hacia los dos lados a ras de suelo, como al caer algo pesado.
func golpe(punto: Vector2, colores: Array[Color], cuantas: int = 14, fuerza: float = 80.0) -> void:
	for i: int in cuantas:
		var lado: float = -1.0 if i % 2 == 0 else 1.0
		var empuje := Vector2(lado * randf_range(0.35, 1.0), -randf_range(0.05, 0.55)) * fuerza
		mota(punto + Vector2(lado * randf_range(4.0, 15.0), 0), empuje, colores[i % colores.size()], randf_range(0.25, 0.45), 1 + i % 3)


func _process(delta: float) -> void:
	for m: Dictionary in _motas:
		m["edad"] += delta
		m["velocidad"] += Vector2(0, float(m["peso"]) * delta)
		m["punto"] += m["velocidad"] * delta
	_motas = _motas.filter(func(m: Dictionary) -> bool: return m["edad"] < m["vida"])
	if _motas.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for m: Dictionary in _motas:
		var queda: float = 1.0 - float(m["edad"]) / float(m["vida"])
		# se consume a saltos, sin medias tintas
		var lado: float = maxf(1.0, ceilf(int(m["lado"]) * minf(1.0, queda * 1.6))) * PX
		var esquina: Vector2 = ((m["punto"] - Vector2.ONE * lado / 2.0) / PX).round() * PX
		draw_rect(Rect2(esquina, Vector2.ONE * lado), Color(m["color"], 1.0 if queda > 0.35 else 0.55))
