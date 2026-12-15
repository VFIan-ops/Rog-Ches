class_name FxSorteoCarta
extends Node2D

## Presenta la tirada ya resuelta por Cartas. Los giros intermedios son solo dibujo.
const MONEDA := preload("res://assets/arte/combate/sorteo_moneda.png")
const TABLA := preload("res://assets/arte/combate/sorteo_tabla.png")
const MONEDA_VUELO := 0.74
const REVELAR := {
	"cara_o_cruz": 0.94, "dados_del_caos": FxDadoCaos.ASIENTO, "refuerzos_inesperados": 0.78,
	"pocion_extrana": 0.67, "ruleta_del_destino": 0.96,
}
const LECTURA := 0.72
const SALIDA := 0.20
const DADO_COLORES: Array[Color] = [
	Color("ffd166"), Color("ff9c86"), Color("a6e2ff"), Color("b0f098"), Color("b0f098"), Color("ff9c86"),
]
const POCION_COLORES: Array[Color] = [Color("94e4ff"), Color("ffcb65"), Color("f788ba"), Color("b1ef83")]
const MADERA := Color("21120f")
const ORO := Color("ffd87a")
const MORADO := Color("d3a4ff")

var carta: String
var resultado: int
var _texto: String
var _peon: Texture2D
var _edad: float
var _revela: float
var _pos_rotulo := Vector2(0, -89)


func configurar(bando: String, id: String, indice: int, texto: String, demora: float) -> void:
	name = "Sorteo_" + id
	carta = id
	resultado = indice
	_texto = tr(texto)
	_edad = -demora
	_revela = float(REVELAR[id])
	if id == "refuerzos_inesperados":
		_peon = TableroVista.textura_de(Pieza.new("peon", bando))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2


func rotulo_en(donde: Vector2) -> void:
	_pos_rotulo = donde


func tiempo_hasta_revelar() -> float:
	return maxf(0.0, _revela - _edad)


func tiempo_restante() -> float:
	return maxf(0.0, _revela + LECTURA + SALIDA - _edad)


func _process(delta: float) -> void:
	var antes: float = _edad
	_edad += delta
	if antes <= 0.0 and _edad > 0.0:
		match carta:
			"cara_o_cruz":
				Sonido.efecto("moneda_lanzar")
			"dados_del_caos":
				Sonido.efecto("dado_rodar")
	if carta == "cara_o_cruz" and antes < MONEDA_VUELO and _edad >= MONEDA_VUELO:
		Sonido.efecto("moneda_caer")
	if tiempo_restante() == 0.0:
		queue_free()
		return
	modulate.a = minf(clampf(_edad / 0.12, 0.0, 1.0), tiempo_restante() / SALIDA)
	queue_redraw()


func _draw() -> void:
	if _edad <= 0.0:
		return
	var color: Color = ORO
	match carta:
		"cara_o_cruz":
			_moneda()
			color = ORO if resultado == 0 else Color("ffaf90")
		"dados_del_caos":
			_tabla()
			FxDadoCaos.pintar(self, _edad, resultado)
			color = DADO_COLORES[resultado]
		"refuerzos_inesperados":
			_medidor()
		"pocion_extrana":
			_pocion()
			color = POCION_COLORES[resultado]
		"ruleta_del_destino":
			_ruleta()
			color = MORADO
	if _edad >= _revela:
		_rotulo(color)


func _tabla() -> void:
	var tam := Vector2(210, 163)
	draw_texture_rect(TABLA, Rect2(-tam * 0.5, tam), false)


func _moneda() -> void:
	_tabla()
	var vuelo: float = clampf(_edad / MONEDA_VUELO, 0.0, 1.0)
	var rebote: float = clampf((_edad - MONEDA_VUELO) / (_revela - MONEDA_VUELO), 0.0, 1.0)
	var alto: float = sin(vuelo * PI) * 114.0 + sin(rebote * PI) * 20.0
	var giro: float = cos(vuelo * TAU * 3.5 + rebote * TAU)
	var cara: int = resultado if giro < 0.0 else 1 - resultado
	var perspectiva: float = 1.0 + alto / 360.0
	var centro := Vector2(0, 11)
	_sombra(centro, alto)
	var en_aire: Vector2 = centro - Vector2(0, alto)
	var tam: Vector2 = Vector2(60, 60 * maxf(absf(giro), 0.10)) * perspectiva
	Pixeles.fotograma(self, MONEDA, cara, 2, Rect2(en_aire - tam * 0.5, tam))


func _sombra(centro: Vector2, alto: float) -> void:
	var escala: float = 1.0 - clampf(alto / 160.0, 0.0, 0.7)
	draw_set_transform(centro + Vector2(0, 18), 0.0, Vector2(escala, escala * 0.26))
	draw_circle(Vector2.ZERO, 24.0, Color(0.05, 0.02, 0.01, 0.5 * escala))
	draw_set_transform(Vector2.ZERO)


func _medidor() -> void:
	var caja := Rect2(-95, -69, 190, 132)
	draw_rect(caja, MADERA)
	draw_rect(caja.grow(-2), Color("9b6028"), false, 2.0)
	draw_rect(caja.grow(-5), ORO, false, 1.0)
	var eje := Vector2(0, 14)
	var avance: float = clampf(_edad / _revela, 0.0, 1.0)
	var barrido: float = lerpf(0.0, float(resultado), 1.0 - pow(1.0 - avance, 3.0))
	barrido += sin(avance * PI) * sin(avance * TAU) * 0.65
	var valor: float = clampf(barrido, 0.0, Cartas.REFUERZOS_MAX)
	var radio := 53.0
	draw_arc(eje, radio, PI, TAU, 28, Color("8f5c32"), 1.0)
	for i: int in Cartas.REFUERZOS_MAX + 1:
		var d: Vector2 = Vector2.from_angle(PI + PI * float(i) / Cartas.REFUERZOS_MAX)
		draw_line(eje + d * (radio - 8.0), eje + d * radio, ORO if valor + 0.05 >= i else Color("795331"), 3.0)
	var aguja: Vector2 = Vector2.from_angle(PI + PI * valor / Cartas.REFUERZOS_MAX)
	draw_line(eje, eje + aguja * (radio - 10.0), ORO, 3.0)
	draw_circle(eje, 4.0, ORO)
	var parte: Rect2 = TableroVista.parte_visible(_peon)
	for i: int in Cartas.REFUERZOS_MAX:
		var centro := Vector2((i - 2) * 27.0, 41)
		var tam: Vector2 = parte.size * 21.0 / maxf(parte.size.x, parte.size.y)
		draw_texture_rect_region(_peon, Rect2(centro - tam * 0.5, tam), parte,
			Color.WHITE if valor + 0.05 >= i + 1 else Color(0.7, 0.62, 0.54, 0.36))


func _pocion() -> void:
	var avance: float = clampf(_edad / _revela, 0.0, 1.0)
	var tono: int = resultado if avance >= 1.0 else mini(8, int(ease(avance, 0.65) * 9.0)) % POCION_COLORES.size()
	var liquido: Color = POCION_COLORES[tono]
	var temblor: float = sin(avance * TAU * 5.0) * (1.0 - avance) * 0.22
	draw_set_transform(Vector2(0, -sin(avance * PI) * 8.0), temblor)
	draw_rect(Rect2(-13, -5, 26, 22), MADERA)
	draw_rect(Rect2(-8, -16, 16, 17), MADERA)
	draw_rect(Rect2(-10, -2, 20, 16), Color("c7d7e5"))
	draw_rect(Rect2(-10, 4, 20, 10), liquido)
	draw_rect(Rect2(-6, -12, 12, 10), Color("c7d7e5"))
	draw_rect(Rect2(-7, -16, 14, 5), Color("a46e3b"))
	draw_rect(Rect2(-7, 1, 3, 9), Color(1, 1, 1, 0.72))
	draw_set_transform(Vector2.ZERO)


func _ruleta() -> void:
	var avance: float = clampf(_edad / _revela, 0.0, 1.0)
	var angulo: float = TAU * 2.5 * (1.0 - pow(1.0 - avance, 3.0))
	var radio := 63.0
	draw_circle(Vector2.ZERO, radio + 7.0, MADERA)
	draw_circle(Vector2.ZERO, radio + 3.0, MORADO)
	for i: int in 16:
		var a: float = angulo + i * TAU / 16.0
		var b: float = a + TAU / 16.0
		var puntos := PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * radio, Vector2.from_angle(b) * radio])
		draw_colored_polygon(puntos, Color("e9dbc6") if i % 2 == 0 else Color("392a51"))
	draw_circle(Vector2.ZERO, 9.0, MORADO)
	draw_colored_polygon(PackedVector2Array([Vector2(-7, -77), Vector2(7, -77), Vector2(0, -58)]), ORO)


func _rotulo(color: Color) -> void:
	var font: Font = ArteCombate.FUENTE
	var ancho: float = font.get_string_size(_texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 30.0
	var caja := Rect2(_pos_rotulo - Vector2(ancho * 0.5, 12), Vector2(ancho, 27))
	draw_rect(caja, MADERA)
	draw_rect(caja, color, false, 2.0)
	draw_string(font, caja.position + Vector2(0, 18), _texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, 17, color)
