class_name FxTajo
extends Node2D

# =========================================================
#  EL TAJO de un golpe cuerpo a cuerpo: una media luna de tres capas (sombra,
#  color y filo claro) que cruza la victima y se apaga, con chispas.
#     GUERRERO  el caballo guerrero: el filo sube por delante
#     VERDUGO   el rey guerrero: mandoble ancho
#     ASESINO   corte fino y rapido; con 'doble', un segundo corte de vuelta
#  Todo cae en una rejilla de LADO/40, como el resto del pixel art.
# =========================================================

enum Tipo { GUERRERO, VERDUGO, ASESINO }

const DURACION := 0.34
const TRAZOS := 12
const COLORES := {
	Tipo.GUERRERO: [Color("604029"), Color("d7a24f"), Color("fff3be")],
	Tipo.VERDUGO: [Color("4b1729"), Color("d54b58"), Color("ffe6c1")],
	Tipo.ASESINO: [Color("3c2036"), Color("c7698f"), Color("fff1dc")],
}

var _tipo: Tipo
var _paso: float = TableroVista.LADO
var _dir := Vector2.RIGHT
var _doble: bool = false
var _t: float = 0.0


static func crear(capa: Node2D, tipo: Tipo, desde: Vector2, donde: Vector2, doble: bool = false) -> FxTajo:
	var fx := FxTajo.new()
	fx.name = "Tajo"
	fx._tipo = tipo
	fx._dir = (donde - desde).normalized()
	fx._doble = doble
	fx.position = donde + Vector2.UP * fx._paso * 0.13
	capa.add_child(fx)
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURACION:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var lado: float = 1.0 if _dir.x >= 0.0 else -1.0
	var golpe: Vector2 = _dir.rotated(-0.4 * lado)
	var ancho: float = 0.18
	var curva: float = 0.28
	var radio: float = 0.57
	match _tipo:
		Tipo.GUERRERO:
			golpe = -_dir.rotated(0.35 * lado)
		Tipo.VERDUGO:
			ancho = 0.25
			curva = 0.42
			radio = 0.68
		Tipo.ASESINO:
			golpe = _dir.rotated(0.7 * lado)
			ancho = 0.105
			curva = 0.08
			radio = 0.49
	_trazo(golpe, radio, curva, ancho, _t)
	if _doble and _tipo == Tipo.ASESINO:
		_trazo(-_dir.rotated(-0.62 * lado), 0.36, 0.05, 0.075, _t - 0.045)
	_chispas(golpe)


func _trazo(dir: Vector2, radio: float, curva: float, ancho: float, edad: float) -> void:
	if edad < 0.0 or edad > 0.24:
		return
	var avance: float = lerpf(0.26, 1.0, clampf(edad / 0.083, 0.0, 1.0))
	var cola: float = clampf((edad - 0.076) / 0.17, 0.0, 0.92)
	var alfa: float = 1.0 - smoothstep(0.07, 0.24, edad)
	var colores: Array = COLORES[_tipo]
	var normal: Vector2 = dir.orthogonal()
	for capa: int in 3:
		var borde_a := PackedVector2Array()
		var borde_b := PackedVector2Array()
		var grosor: float = ancho * [1.0, 0.65, 0.23][capa]
		for i: int in TRAZOS + 1:
			var f: float = lerpf(cola, avance, float(i) / TRAZOS)
			var arco: Vector2 = (dir * lerpf(-radio, radio, f) + normal * (sin(f * PI) - 0.57) * curva) * _paso
			var filo: Vector2 = normal * sin(float(i) / TRAZOS * PI) * grosor * _paso
			borde_a.append(_pixel(arco + filo * 0.5))
			borde_b.append(_pixel(arco - filo * 0.5))
		borde_b.reverse()
		borde_a.append_array(borde_b)
		var contorno := PackedVector2Array()
		for punto: Vector2 in borde_a:
			if contorno.is_empty() or contorno[-1] != punto:
				contorno.append(punto)
		if contorno.size() > 1 and contorno[0] == contorno[-1]:
			contorno.resize(contorno.size() - 1)
		# en pequeno el filo fino se puede plegar al redondearlo
		if contorno.size() >= 3 and not Geometry2D.triangulate_polygon(contorno).is_empty():
			draw_colored_polygon(contorno, Color(colores[capa], alfa))


func _chispas(dir: Vector2) -> void:
	var f: float = _t / DURACION
	var alfa: float = 1.0 - smoothstep(0.14, 1.0, f)
	var colores: Array = COLORES[_tipo]
	var unidad: float = _paso / 40.0
	var cantidad: int = 11 if _tipo == Tipo.VERDUGO else (5 if _tipo == Tipo.ASESINO else 8)
	for i: int in cantidad:
		var signo: float = 1.0 if i % 2 == 0 else -1.0
		var angulo: float = float((i * 13) % 17 - 8) * 0.075
		var recorrido: float = _paso * lerpf(0.16, 0.72, float((i * 7) % cantidad) / cantidad)
		var pos: Vector2 = _pixel(dir.rotated(angulo) * signo * recorrido * (1.0 - pow(1.0 - f, 3.0)))
		var tam: float = unidad * (2.0 if i % 3 == 0 and f <= 0.38 else 1.0)
		var ancho: float = tam * (2.0 if _tipo == Tipo.ASESINO else 1.0)
		draw_rect(Rect2(pos, Vector2(ancho, tam)), Color(colores[2 if i % 3 == 0 else 1], alfa))


func _pixel(punto: Vector2) -> Vector2:
	return punto.snapped(Vector2.ONE * _paso / 40.0)
