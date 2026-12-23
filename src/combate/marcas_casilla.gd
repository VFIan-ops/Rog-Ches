class_name MarcasCasilla
extends Node2D

## Una sola capa bajo las piezas. Los pasos enteros conservan los bordes
## del pixel art sin tener que repintar el terreno en cada fotograma.

const FPS := 12.0
const PASOS := 16
const TINTA := Color("1c110a")
const ROJO := Color("ff2758")
const ORO := Color("ffda74")
const CIELO := Color("6ae2ff")
const LUZ := Color("fff7bf")
const ESQUINAS: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]

var _tiempo: float = 0.0
var _paso: int = 0
var _pulso: float = 0.0
var _halo: Texture2D
var en_mano: bool = false   # la que se despliega se esta arrastrando


func activar(activa: bool) -> void:
	visible = activa
	set_process(activa)
	_tiempo = 0.0
	_paso = 0
	_pulso = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_tiempo += delta
	var nuevo: int = int(_tiempo * FPS) % PASOS
	if nuevo != _paso:
		_paso = nuevo
		_pulso = 0.5 - 0.5 * cos(TAU * _paso / PASOS)
		queue_redraw()


func movimiento(centro: Vector2, encima: bool, clara: bool) -> void:
	if _halo == null:
		_halo = _crear_halo()
	var intensidad: float = (0.62 if encima else 0.42) + 0.38 * _pulso
	draw_texture(_halo, centro - Vector2(30, 30), Color(Color.WHITE, intensidad))
	var radio: int = (16 if encima else 14) + 2 * roundi(_pulso)
	var base: Color = Color("16a551") if clara else Color("39d876")
	var luz: Color = base.lerp(Color("a2ff95"), 0.6 * _pulso)
	# El bisel recibe la luz desde arriba y deja ver el terreno por el centro.
	_contorno(centro, radio, 4, TINTA)
	_contorno(centro, radio, 2, Color("086439"))
	_contorno(centro + Vector2.UP, radio, 2, luz)
	for lado: int in [-1, 1]:
		var punta: Vector2 = centro + Vector2(0, lado * radio)
		_rombo(punta, 2, TINTA)
		_rombo(punta, 1, luz)
		_rombo(punta, 0, Color("e1ffb1"))


# Una unica textura radial compartida por todos los destinos del tablero.
func _crear_halo() -> Texture2D:
	var imagen := Image.create(60, 60, false, Image.FORMAT_RGBA8)
	for y: int in range(0, 60, 2):
		for x: int in range(0, 60, 2):
			var distancia: float = Vector2(x + 1, y + 1).distance_to(Vector2(30, 30))
			var alfa: float = 0.65 * (1.0 - smoothstep(4.0, 30.0, distancia))
			imagen.fill_rect(Rect2i(x, y, 2, 2), Color("478b45", alfa))
	return ImageTexture.create_from_image(imagen)


func _contorno(centro: Vector2, radio: int, grosor: int, tono: Color) -> void:
	for fila: int in range(-radio, radio, 2):
		var x: int = radio - absi(fila + 1)
		if x <= grosor:
			draw_rect(Rect2(centro.x - x - grosor, centro.y + fila, (x + grosor) * 2, 2), tono)
		else:
			draw_rect(Rect2(centro.x - x - grosor, centro.y + fila, grosor * 2, 2), tono)
			draw_rect(Rect2(centro.x + x - grosor, centro.y + fila, grosor * 2, 2), tono)


func captura(centro: Vector2, encima: bool) -> void:
	var fondo: float = (0.45 if encima else 0.28) + 0.13 * _pulso
	draw_rect(Rect2(centro - Vector2(29, 29), Vector2(58, 58)), Color("d8103b", fondo))
	var distancia: float = (27 if encima else 29) - roundf(3 * _pulso)
	var luz: Color = Color("ff8991").lerp(Color("ffd1b4"), _pulso)
	for lado: Vector2 in ESQUINAS:
		_colmillo(centro + lado * distancia, -lado, luz)


# La hoja se curva hacia el centro. Cada fila indica sus dos bordes en pixeles.
func _colmillo(origen: Vector2, direccion: Vector2, luz: Color) -> void:
	const INICIO := [0, 0, 0, 0, 1, 2, 4, 6, 9, 12]
	const FIN := [10, 11, 11, 11, 12, 12, 13, 14, 15, 16]
	for fila: int in INICIO.size():
		var ancho: int = FIN[fila] - INICIO[fila]
		var punto: Vector2 = origen + direccion * Vector2(INICIO[fila], fila)
		draw_rect(Rect2(punto, direccion * Vector2(ancho, 2)).abs(), TINTA)
		if fila == 0:
			continue
		var interior: Vector2 = punto + direccion * Vector2(1, 0)
		draw_rect(Rect2(interior, direccion * Vector2(ancho - 2, 1)).abs(), ROJO)
		draw_rect(Rect2(interior, direccion * Vector2(2, 1)).abs(), luz)


func seleccion(centro: Vector2) -> void:
	var luz: Color = ORO.lerp(LUZ, _pulso * 0.6)
	for lado: Vector2 in ESQUINAS:
		var punta: Vector2 = centro + lado * 27
		_esquina(punta, lado, 10, 4, Color(TINTA, 0.58))
		_esquina(punta - lado, lado, 8, 2, luz)
	# La sombra se queda a ras de suelo al levantar la pieza.
	draw_rect(Rect2(centro + Vector2(-11, 24), Vector2(22, 3)), Color(TINTA, 0.32))
	draw_rect(Rect2(centro + Vector2(-8, 23), Vector2(16, 5)), Color(TINTA, 0.20))


func despliegue(centro: Vector2, textura: Texture2D, encima: bool) -> void:
	var area: Rect2 = TableroVista.parte_visible(textura)
	var escala: float = TableroVista.escala_para(area.size)
	var tamano: Vector2 = (area.size * escala * (1.0 if encima else 0.78)).round()
	var base: Vector2 = centro + Vector2(0, 23)
	var elevacion: float = 0 if encima else 3 + roundf(4 * _pulso)
	var pos: Vector2 = base - Vector2(roundf(tamano.x / 2), tamano.y + elevacion)
	var tono: Color = Color.WHITE if encima and not en_mano else Color(0.55, 0.92, 1.0, 0.48 + 0.18 * _pulso)
	draw_rect(Rect2(base - Vector2(16, 2), Vector2(32, 6)), Color("133650"))
	draw_rect(Rect2(base - Vector2(14, 0), Vector2(28, 2)), CIELO.lerp(Color.WHITE, _pulso))
	draw_texture_rect_region(textura, Rect2(pos, tamano), area, tono)
	for lado: int in [-1, 1]:
		var fase: int = (_paso + (8 if lado < 0 else 0)) % PASOS
		var alfa: float = 1.0 - float(fase) / PASOS
		var chispa: Vector2 = base + Vector2(20 * lado, -2 * fase)
		_rombo(chispa, 1, Color("195279", alfa))
		_rombo(chispa, 0, Color(CIELO, alfa))


func _esquina(punta: Vector2, lado: Vector2, largo: int, ancho: int, tono: Color) -> void:
	draw_rect(Rect2(punta, -lado * Vector2(largo, ancho)).abs(), tono)
	draw_rect(Rect2(punta, -lado * Vector2(ancho, largo)).abs(), tono)


# Cada fila mide dos pixeles y crece un paso por lado hasta el ecuador.
func _rombo(centro: Vector2, radio: int, tono: Color) -> void:
	for fila: int in range(-radio, radio + 1):
		var mitad: int = (radio - absi(fila)) * 2 + 1
		draw_rect(Rect2(centro.x - mitad, centro.y + fila * 2 - 1, mitad * 2, 2), tono)
