class_name AranasEnjambre
extends AtrezoJefe

# =========================================================
#  LAS ARANAS DEL ENJAMBRE: junto a sus capullos, de vez en cuando una
#  arana cruza la mesa por el borde, por la izquierda o por la derecha.
#  Cuando su rey envenena, sale otra enseguida.
# =========================================================

const RECORRIDOS: Array = [
	[Vector2(-18, 168), Vector2(37, 183), Vector2(51, 238), Vector2(27, 290),
		Vector2(31, 374), Vector2(29, 443), Vector2(49, 483), Vector2(-18, 527)],
	[Vector2(842, 224), Vector2(789, 223), Vector2(777, 263), Vector2(789, 323),
		Vector2(778, 383), Vector2(789, 443), Vector2(846, 487)],
]
const PATAS: Array = [   # raiz, rodilla y punta de las de un lado
	[Vector2(3, -2), Vector2(7, -6), Vector2(11, -7)], [Vector2(1, -3), Vector2(4, -9), Vector2(6, -12)],
	[Vector2(-1, -3), Vector2(-4, -9), Vector2(-6, -11)], [Vector2(-3, -2), Vector2(-7, -6), Vector2(-11, -7)],
]
const SALE := 0.1                # lo que tarda en salir la que llaman
const CONTORNO := Color("18140f")
const CUERPO := Color("786548")
const CLARO := Color("ba9b69")

var _sendas: Array[Curve2D] = []
var _aranas: Array[Dictionary] = []
var _espera: float = 2.0
var _lado: int = 0
var _azar := RandomNumberGenerator.new()
var _suelo: Node2D               # en las medidas de la pantalla


func _preparar() -> void:
	_azar.randomize()
	for puntos: Array in RECORRIDOS:
		_sendas.append(AtrezoJefe.senda(puntos))
	_suelo = Node2D.new()
	_suelo.top_level = true
	_suelo.draw.connect(_pintar_aranas)
	add_child(_suelo)
	set_process(true)


func saltar(_casilla: Vector2i = SIN_CASILLA) -> void:
	_espera = minf(_espera, SALE)


func animando() -> bool:
	return _espera <= SALE or not _aranas.is_empty()


func _process(delta: float) -> void:
	for i: int in range(_aranas.size() - 1, -1, -1):
		var a: Dictionary = _aranas[i]
		a["paso"] += float(a["prisa"]) * delta
		if float(a["paso"]) >= _sendas[int(a["senda"])].get_baked_length():
			_aranas.remove_at(i)
	_espera -= delta
	if _espera <= 0.0:
		_aranas.append({"senda": _lado, "paso": 0.0, "prisa": _azar.randf_range(57.0, 77.0),
			"talla": _azar.randf_range(0.82, 1.03), "vuelve": _azar.randf() < 0.35})
		_lado = 1 - _lado
		_espera = _azar.randf_range(5.5, 9.0)
	_suelo.queue_redraw()


func _pintar_aranas() -> void:
	for a: Dictionary in _aranas:
		var senda_a: Curve2D = _sendas[int(a["senda"])]
		var largo: float = senda_a.get_baked_length()
		var donde: float = largo - float(a["paso"]) if a["vuelve"] else float(a["paso"])
		var delante: Vector2 = senda_a.sample_baked(minf(largo, donde + 5.0), true)
		var detras: Vector2 = senda_a.sample_baked(maxf(0.0, donde - 5.0), true)
		_pintar(senda_a.sample_baked(donde, true).round(), (delante - detras).angle() + (PI if a["vuelve"] else 0.0),
			float(a["talla"]), float(a["paso"]) * 0.7)


func _pintar(p: Vector2, giro: float, talla: float, paso: float) -> void:
	_suelo.draw_set_transform(p + Vector2(1, 2), giro, Vector2(1.47, 0.75) * talla)
	_suelo.draw_circle(Vector2.ZERO, 7.0, Color(0.025, 0.019, 0.015, 0.75))
	_suelo.draw_set_transform(p, giro, Vector2.ONE * talla)
	for lado: int in 2:
		var signo: float = 1.0 if lado == 0 else -1.0
		var espejo := Vector2(1.0, signo)
		for i: int in PATAS.size():
			var ciclo: float = paso + PI * float(i + lado)
			var zancada: float = sin(ciclo)
			var pata := PackedVector2Array([
				PATAS[i][0] * espejo, (PATAS[i][1] * espejo + Vector2(zancada, 0)).round(),
				(PATAS[i][2] * espejo + Vector2(zancada * 2.7, signo * minf(0.0, cos(ciclo)))).round()])
			_suelo.draw_polyline(pata, CONTORNO, 2.6)
			_suelo.draw_polyline(pata, CUERPO, 1.2)
	for bulto: Array in [[Vector2(-4, 0), 5.6], [Vector2(3.2, 0), 3.9]]:
		_suelo.draw_circle(bulto[0], bulto[1], CONTORNO)
		_suelo.draw_circle(bulto[0], float(bulto[1]) - 1.2, CUERPO)
	_suelo.draw_line(Vector2(-6, -1), Vector2(-3, -2), CLARO, 1.5)
	for y: int in [-1, 1]:
		_suelo.draw_rect(Rect2(4, y, 1.3, 1.0), CLARO)
	_suelo.draw_set_transform(Vector2.ZERO)
