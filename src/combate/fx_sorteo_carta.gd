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
	if antes < _revela and _edad >= _revela and carta in ["pocion_extrana", "ruleta_del_destino"]:
		var tinte := MORADO if carta == "ruleta_del_destino" else POCION_COLORES[resultado]
		Fx.estallido(self, Vector2.ZERO, tinte, 22, 126.0)
		Sonido.efecto("desbloquear", "", 0.55)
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
	var t := minf(1.0, _edad / _revela)
	var tono := resultado if t >= 1.0 else int(ease(t, 0.65) * 9.0) % POCION_COLORES.size()
	var liquido := POCION_COLORES[tono]
	var centro := Vector2(0, -sin(t * PI) * 13.0 - 4.0)
	var soltar := smoothstep(_revela, _revela + 0.24, _edad)
	var escala := (1.0 + 0.2 * sin(PI * t)) * (1.0 - soltar)
	for i: int in 10:
		var fase := fmod(_edad * 1.7 + i * 0.39, 1.0)
		var x := sin(i * 19.0 + _edad * 3.0) * (22 + i)
		var p := centro + Vector2(x, 20 - 56 * fase)
		draw_circle(p.round(), 3.0 - fase, Color(liquido, 1.0 - fase))
		draw_rect(Rect2(p.round() - Vector2.ONE, Vector2.ONE), Color.WHITE)
	if soltar >= 1.0:
		return
	draw_set_transform(centro, sin(t * TAU * 3.0) * 0.33, Vector2.ONE * escala)
	for i: int in 5:
		draw_circle(Vector2.ZERO, 31 - 3 * i, Color(liquido, 0.083))
	# Cristal escalonado, líquido a contraluz y tapón de latón.
	draw_rect(Rect2(-7, -21, 14, 21), MADERA)
	draw_rect(Rect2(-5, -16, 10, 15), Color("bee7ff"))
	for i: int in 12:
		var ancho: int = [8, 11, 14, 16, 17, 17, 17, 17, 16, 14, 12, 9][i]
		var y := -10 + i * 2
		draw_rect(Rect2(-ancho, y, 2 * ancho, 2), MADERA)
		if i == 11:
			break
		draw_rect(Rect2(2 - ancho, y, 2 * ancho - 4, 2), Color("c7edff"))
		if i >= 4:
			var tinte := liquido.lightened(0.55) if i == 4 else liquido.darkened((i - 5) * 0.09)
			draw_rect(Rect2(4 - ancho, y, 2 * ancho - 8, 2), tinte)
	draw_rect(Rect2(-8, -20, 16, 6), MADERA)
	draw_rect(Rect2(-6, -19, 12, 3), ORO)
	draw_rect(Rect2(-11, -4, 3, 7), Color.WHITE)
	draw_rect(Rect2(-8, -7, 3, 3), Color.WHITE)
	draw_set_transform(Vector2.ZERO)


func _ruleta() -> void:
	var t := minf(1.0, _edad / _revela)
	var paso := TAU / 12.0
	var giro := TAU * 3.0 * (1.0 - pow(1.0 - t, 3.0)) - PI * 0.5
	var pulso := sin(PI * smoothstep(_revela, _revela + 0.36, _edad))
	draw_circle(Vector2(0, 4), 73, Color(MADERA, 0.67))
	draw_circle(Vector2.ZERO, 72, MADERA)
	draw_circle(Vector2.ZERO, 69, ORO)
	draw_circle(Vector2.ZERO, 66, Color("854123"))
	draw_circle(Vector2.ZERO, 62, MADERA)
	for i: int in 12:
		var a := giro + paso * i
		var dir := Vector2.from_angle(a)
		var tinta := Color("682269") if i % 2 == 0 else Color("1e345e")
		if i == 0:
			tinta = tinta.lerp(ORO, pulso)
		var sector := PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - paso * 0.5) * 60, dir * 60, Vector2.from_angle(a + paso * 0.5) * 60])
		draw_colored_polygon(sector, tinta)
		draw_line(Vector2.ZERO, sector[1], ORO, 1.5)
		draw_circle(dir * 65, 2.5, Color.WHITE if i % 2 == 0 else ORO)
		draw_set_transform(dir * 45, a + PI * 0.25)
		draw_rect(Rect2(-5, -5, 10, 10), ORO)
		draw_rect(Rect2(-3, -3, 6, 6), Color.WHITE if i % 2 == 0 else MADERA)
		draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2.ZERO, 24, MADERA)
	draw_circle(Vector2.ZERO, 21, ORO)
	draw_circle(Vector2.ZERO, 18, Color("351843"))
	if t < 1.0:
		var bola := Vector2.from_angle(-giro - PI) * (36.0 + 16 * (1.0 - t))
		draw_circle(bola, 7, Color(MORADO, 0.5))
		draw_circle(bola, 4, Color.WHITE)
		draw_string(ArteCombate.FUENTE, Vector2(-14, 8), "?", HORIZONTAL_ALIGNMENT_CENTER, 28, 27, ORO)
	else:
		draw_string(ArteCombate.FUENTE, Vector2(-15, 8), str(resultado), HORIZONTAL_ALIGNMENT_CENTER, 30, 25, ORO)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -77), Vector2(10, -77), Vector2(0, -54)]), MADERA)
	draw_colored_polygon(PackedVector2Array([Vector2(-7, -75), Vector2(7, -75), Vector2(0, -59)]), ORO)


func _rotulo(color: Color) -> void:
	var font: Font = ArteCombate.FUENTE
	var ancho: float = font.get_string_size(_texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 30.0
	var caja := Rect2(_pos_rotulo - Vector2(ancho * 0.5, 12), Vector2(ancho, 27))
	draw_rect(caja, MADERA)
	draw_rect(caja, color, false, 2.0)
	draw_string(font, caja.position + Vector2(0, 18), _texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, 17, color)
