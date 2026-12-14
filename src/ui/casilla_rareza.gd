class_name CasillaRareza
extends Control

# =========================================================
#  UNA CASILLA CON EL MARCO DE SU RAREZA: el fondo de la rareza (piedra
#  gris, rayos azules, remolinos morados, tapiz granate), encima lo que
#  lleva y encima el marco de metal (hierro, marfil, plata, oro).
#
#  Lo que lleva es una pieza, de pie y entera ("pieza"), o la ilustracion de
#  una carta, que llena el hueco ("lamina"). Sin rareza es un hueco vacio.
#  Mide 64x70; a otro tamano se estira el conjunto. Solo dibuja: el raton
#  pasa a quien la contiene (boton() la mete en un boton sin dibujo).
# =========================================================

const TAM := Vector2(64, 70)
const HUECO := Rect2(5, 5, 54, 60)   # lo que deja ver el marco
const VACIO := Color("1e0f07")
const VACIO_FILO := Color("8a6a2e")
const BRILLO := Color(1.18, 1.14, 1.05)

var rareza: String = ""
var textura: Texture2D = null
var modo: String = "pieza"
var apagada: bool = false
# se guardan aqui: una textura que nadie guarda se libera y se dibuja en blanco
var _fondo: Texture2D = null
var _marco: Texture2D = null


func _init() -> void:
	custom_minimum_size = TAM
	size = TAM
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# las piezas y las ilustraciones van reducidas: suavizadas
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func poner(p_rareza: String, p_textura: Texture2D, p_modo: String = "pieza") -> void:
	rareza = p_rareza
	textura = p_textura
	modo = p_modo
	_fondo = Arte.fondo_rareza(rareza) if rareza != "" else null
	_marco = Arte.marco_rareza(rareza) if rareza != "" else null
	queue_redraw()


func _draw() -> void:
	var k := Vector2(size.x / TAM.x, size.y / TAM.y)
	var hueco := Rect2(HUECO.position * k, HUECO.size * k)
	if rareza == "":
		draw_rect(Rect2(Vector2(3, 3) * k, size - Vector2(6, 6) * k), VACIO)
		draw_rect(Rect2(Vector2(3, 3) * k, size - Vector2(6, 6) * k), VACIO_FILO, false, 1.0)
		return
	var tinte: Color = Color(0.5, 0.47, 0.5) if apagada else Color.WHITE
	if _fondo != null:
		draw_texture_rect(_fondo, hueco, false, tinte)
	if textura != null:
		if modo == "lamina":
			draw_texture_rect_region(textura, hueco, CasillaRareza.cubrir(textura.get_size(), hueco.size), tinte)
		else:
			var t: Vector2 = textura.get_size()
			var f: float = minf(hueco.size.x * 0.8 / t.x, hueco.size.y * 0.9 / t.y)
			var caja := Rect2(hueco.get_center() - t * f / 2.0, t * f)
			draw_texture_rect(textura, Rect2(caja.position.round(), caja.size.round()), false, tinte)
	if _marco != null:
		draw_texture_rect(_marco, Rect2(Vector2.ZERO, size), false, tinte)


# Un boton sin dibujo propio con una casilla dentro ("Casilla") que se
# aclara al pasar el raton.
static func boton(nombre: String, tam: Vector2 = TAM) -> Button:
	var b := Button.new()
	b.name = nombre
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = tam
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	var c := CasillaRareza.new()
	c.name = "Casilla"
	c.custom_minimum_size = tam
	c.size = tam
	b.add_child(c)
	b.mouse_entered.connect(func() -> void: c.modulate = BRILLO if not b.disabled else Color.WHITE)
	b.mouse_exited.connect(func() -> void: c.modulate = Color.WHITE)
	return b


# El trozo del centro de una imagen de medida 'fuente' que llena 'caja'
# sin deformarse.
static func cubrir(fuente: Vector2, caja: Vector2) -> Rect2:
	var k: float = minf(fuente.x / caja.x, fuente.y / caja.y)
	var trozo: Vector2 = caja * k
	return Rect2((fuente - trozo) / 2.0, trozo)
