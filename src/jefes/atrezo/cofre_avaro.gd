class_name CofreAvaro
extends AtrezoJefe

# =========================================================
#  EL COFRE DEL AVARO: al cobrar sus intereses se abre la tapa, salta una
#  moneda y rueda por la mesa hasta pararse. El dibujo es una lamina con el
#  cuerpo, la tapa, su interior y la moneda.
# =========================================================

const ANCHO := 90.0
const CENTRO := Vector2(739, 150)
const BISAGRA := -22.0
const SALE := 0.39
const LLEGA := 1.83
const DE := Vector2(2, 1)
const A := Vector2(43, 70)
const TIERRA := Color(0.06, 0.025, 0.015)

var _cuerpo: AtlasTexture
var _tapa: AtlasTexture
var _interior: AtlasTexture
var _moneda: AtlasTexture


func _preparar() -> void:
	dura = INF      # la moneda se queda en la mesa hasta el siguiente cobro
	dibujo.hide()
	position = CENTRO
	scale = Vector2.ONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var lamina: Image = dibujo.texture.get_image()
	_cuerpo = _parte(lamina, Vector2i(0, 0))
	_tapa = _parte(lamina, Vector2i(1, 0))
	_interior = _parte(lamina, Vector2i(0, 1))
	_moneda = _parte(lamina, Vector2i(1, 1))
	_edad = -1.0


func _parte(lamina: Image, cuadro: Vector2i) -> AtlasTexture:
	var lado: int = floori(lamina.get_width() / 2.0)
	var origen: Vector2i = cuadro * lado
	var usado: Rect2i = lamina.get_region(Rect2i(origen, Vector2i.ONE * lado)).get_used_rect()
	usado.position += origen
	var t := AtlasTexture.new()
	t.atlas = dibujo.texture
	t.region = Rect2(usado)
	t.filter_clip = true
	return t


func _process(delta: float) -> void:
	super(delta)
	if _edad > LLEGA + 0.3:
		set_process(false)


func _draw() -> void:
	var alto: float = ANCHO * _cuerpo.get_height() / _cuerpo.get_width()
	draw_set_transform(Vector2(0, BISAGRA + alto - 3), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, 45, Color(TIERRA, 0.23))
	draw_circle(Vector2.ZERO, 38, Color(TIERRA, 0.42))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(_cuerpo, Rect2(-ANCHO * 0.5, BISAGRA, ANCHO, alto), false)
	var abierto: float = _pulso(0.04, 0.37, 0.96, 1.33)
	var canto: float = cos(abierto * 2.05)
	if absf(canto) > 0.025:
		draw_set_transform(Vector2(0, BISAGRA), 0.0, Vector2(1.0, canto))
		draw_texture_rect(_tapa if canto > 0.0 else _interior, Rect2(-ANCHO * 0.5, 0, ANCHO, alto * 0.72), false)
		draw_set_transform(Vector2.ZERO)
	if _edad >= SALE:
		_rodar()


func _rodar() -> void:
	var t: float = clampf(inverse_lerp(SALE, LLEGA, _edad), 0.0, 1.0)
	var camino: float = 1.0 - pow(1.0 - t, 1.65)
	var piso: Vector2 = DE.lerp(A, camino)
	var bote: float = 20.0 * sin(PI * clampf(t / 0.43, 0.0, 1.0)) + 6.5 * sin(PI * clampf((t - 0.43) / 0.27, 0.0, 1.0))
	var rueda: float = 1.0 - smoothstep(0.76, 1.0, t)
	var canto: float = lerpf(1.0, 0.24 + 0.76 * absf(cos(camino * 14.0)), rueda)
	var giro: float = 1.57 * camino + 0.21 * sin(camino * 15.0) * rueda
	draw_set_transform((piso + Vector2(1, 3)).round(), 0.0, Vector2(1.0, 0.47))
	draw_circle(Vector2.ZERO, 10.0 - bote * 0.14, Color(TIERRA, 0.67 - bote * 0.013))
	var p: Vector2 = (piso - Vector2(0, bote)).round()
	for capa: Array in [[Vector2(0, 1), Color("956438")], [Vector2.ZERO, Color.WHITE]]:
		draw_set_transform(p + capa[0], giro, Vector2(canto, 1))
		draw_texture_rect(_moneda, Rect2(-10, -10, 20, 20), false, capa[1])
	draw_set_transform(Vector2.ZERO)
