class_name MarcoTablero
extends Control

# =========================================================
#  EL MARCO DORADO DEL TABLERO y sus coordenadas: letras arriba y numeros a
#  la izquierda (el 1 abajo, en tu lado, como en el ajedrez).
#
#  El marco se dibuja en 25 trozos (CORTES): las cantoneras y los adornos
#  del centro de cada lado van a su tamano y solo se estiran los tramos
#  lisos, asi vale para un tablero de cualquier medida.
# =========================================================

const TEX := preload("res://assets/arte/combate/marco_tablero.png")
const FUENTE := preload("res://assets/fuentes/rogchess_jersey.ttf")
# Donde se corta la textura (229x229): cantonera, tramo, adorno, tramo, cantonera.
const CORTES_X: Array[int] = [0, 29, 78, 151, 200, 229]
const CORTES_Y: Array[int] = [0, 29, 107, 121, 200, 229]
# Lo que ocupa el marco por fuera del hueco y el sitio de las coordenadas.
const BORDE := Rect2(21, 24, 21, 24)   # izquierda, arriba, derecha, abajo
const MARGEN_NUMEROS := 17.0
const MARGEN_LETRAS := 18.0
const MARGEN := 3.0
const VACIO := 4.0   # lo transparente a cada lado del dibujo
const LETRAS := "ABCDEFGHIJKLMNOP"
const COLOR_TEXTO := Color("fbeabf")
const COLOR_SOMBRA := Color("1b1008")

var casillas := Rect2()   # las casillas, en coordenadas de pantalla
var columnas: int = 8
var filas: int = 8


func _init() -> void:
	name = "MarcoTablero"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# Rodea las casillas (en pantalla) de un tablero de columnas x filas.
func poner(rect: Rect2, p_columnas: int, p_filas: int) -> void:
	casillas = rect
	columnas = p_columnas
	filas = p_filas
	var izq: float = BORDE.position.x + MARGEN_NUMEROS
	var arriba: float = BORDE.position.y + MARGEN_LETRAS
	position = rect.position - Vector2(izq, arriba)
	size = rect.size + Vector2(izq + MARGEN + BORDE.size.x, arriba + MARGEN + BORDE.size.y)
	queue_redraw()


# Las x de los lados del marco que se ven: ahi acaban los surcos de los
# gambits.
func lados() -> Vector2:
	return Vector2(position.x + VACIO, position.x + size.x - VACIO)


func _draw() -> void:
	var anchos: Array[float] = _medidas(CORTES_X, size.x)
	var altos: Array[float] = _medidas(CORTES_Y, size.y)
	var y: float = 0.0
	for j: int in 5:
		var x: float = 0.0
		for i: int in 5:
			if i != 2 or j != 2:
				var origen := Rect2(CORTES_X[i], CORTES_Y[j], CORTES_X[i + 1] - CORTES_X[i], CORTES_Y[j + 1] - CORTES_Y[j])
				draw_texture_rect_region(TEX, Rect2(x, y, anchos[i], altos[j]), origen)
			x += anchos[i]
		y += altos[j]
	var lado: float = casillas.size.x / columnas
	var base: Vector2 = casillas.position - position
	for c: int in columnas:
		_texto(LETRAS[c], base + Vector2((c + 0.5) * lado, -MARGEN_LETRAS * 0.5 - 1))
	for f: int in filas:
		_texto(str(filas - f), base + Vector2(-MARGEN_NUMEROS * 0.5 - 1, (f + 0.5) * lado))


# Los trozos 0, 2 y 4 van a su tamano; el 1 y el 3 se reparten el resto.
func _medidas(cortes: Array[int], total: float) -> Array[float]:
	var fijos: float = cortes[1] + (cortes[3] - cortes[2]) + (cortes[5] - cortes[4])
	var tramo: float = maxf(0.0, (total - fijos) / 2.0)
	return [float(cortes[1]), tramo, float(cortes[3] - cortes[2]), tramo, float(cortes[5] - cortes[4])]


func _texto(t: String, centro: Vector2) -> void:
	var tam: int = 16
	var medida: Vector2 = FUENTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
	var pos: Vector2 = (centro + Vector2(-medida.x / 2.0, medida.y / 2.0 - 3)).round()
	draw_string(FUENTE, pos + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, COLOR_SOMBRA)
	draw_string(FUENTE, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, COLOR_TEXTO)
