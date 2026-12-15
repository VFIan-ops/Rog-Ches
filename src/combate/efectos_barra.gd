class_name EfectosBarra
extends Control

# =========================================================
#  LOS EFECTOS EN JUEGO, en la barra de arriba: dos medallones, los tuyos
#  (marfil) y los del rival (gris), cada uno con cuantos hay y apagado si no
#  hay ninguno. Al pasar el raton sale debajo una placa con la lista: el
#  simbolo de su clase (movimiento, economia, potenciador, proteccion o
#  tablero), la carta y cuanto le queda, primero los que acaban antes. Son
#  los efectos de cartas que duran (TableroEstado.efectos): los gambits ya
#  estan en la mesa.
# =========================================================

const MEDALLON: Array[Texture2D] = [
	preload("res://assets/arte/combate/efectos_tuyos.png"),
	preload("res://assets/arte/combate/efectos_rival.png"),
]
const SIMBOLO := {
	"movimiento": preload("res://assets/arte/combate/efecto_movimiento.png"),
	"economia": preload("res://assets/arte/combate/efecto_economia.png"),
	"potenciador": preload("res://assets/arte/combate/efecto_potenciador.png"),
	"proteccion": preload("res://assets/arte/combate/efecto_proteccion.png"),
	"tablero": preload("res://assets/arte/combate/efecto_tablero.png"),
}
const TITULO: Array[String] = ["TUS EFECTOS", "EFECTOS DEL RIVAL"]
const TITULO_COLOR: Array[Color] = [ArteCombate.ORO, Color("b4bac2")]
const LADO := 24.0                  # el de cada medallon
const PASO := 28.0                  # de un centro al otro
const APAGADO := 0.45               # el medallon sin efectos
const ANCHO_LISTA := 300.0
const MARGEN := 12.0                # dentro de la placa
const LADO_SIMBOLO := 16.0

var combate: Combate
var mio: String = Bando.BLANCAS
var _encima: int = -1
var _lista: Control
var _titulo: Label
var _filas: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i: int in 2:
		var zona := Control.new()
		zona.name = "Zona%d" % i
		zona.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(zona)
		zona.position = Vector2(_centro(i).x - LADO / 2.0 - 2.0, -4.0)
		zona.size = Vector2(LADO + 4.0, LADO + 8.0)
		zona.mouse_entered.connect(func() -> void: _mostrar(i))
		zona.mouse_exited.connect(func() -> void: _mostrar(-1))
	_lista = ArteCombate.placa_madera(Vector2(ANCHO_LISTA, 60))
	_lista.name = "Lista"
	_lista.top_level = true
	_lista.z_index = 50
	_lista.visible = false
	add_child(_lista)
	_titulo = ArteCombate.rotulo("", 13, ArteCombate.ORO, 2, true)
	_lista.add_child(_titulo)
	_titulo.position = Vector2(MARGEN, 8)
	_filas = VBoxContainer.new()
	_filas.add_theme_constant_override("separation", 5)
	_filas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.add_child(_filas)
	_filas.position = Vector2(MARGEN, 30)


func refrescar(c: Combate, p_mio: String) -> void:
	combate = c
	mio = p_mio
	queue_redraw()
	if _encima >= 0:
		_mostrar(_encima)


func _bando(i: int) -> String:
	return mio if i == 0 else Bando.contrario(mio)


func _centro(i: int) -> Vector2:
	return Vector2(LADO / 2.0 + PASO * i, LADO / 2.0)


func _draw() -> void:
	for i: int in 2:
		var n: int = lineas(_bando(i)).size() if combate != null else 0
		var c: Vector2 = _centro(i)
		var tinte := Color(1, 1, 1, 1.0 if n > 0 else APAGADO)
		draw_texture_rect(MEDALLON[i], Rect2(c - Vector2.ONE * LADO / 2.0, Vector2.ONE * LADO), false, tinte)
		if n > 0:
			_insignia(c + Vector2.ONE * LADO * 0.32, str(n))


# La cuenta, en un circulo oscuro con filo dorado abajo a la derecha.
func _insignia(c: Vector2, texto: String) -> void:
	draw_circle(c + Vector2(0.6, 0.8), 6.2, Color(ArteCombate.SOMBRA, 0.7))
	draw_circle(c, 5.5, ArteCombate.SOMBRA)
	draw_arc(c, 5.5, 0.0, TAU, 24, ArteCombate.ORO, 1.2, true)
	var f: Font = ArteCombate.FUENTE
	var tam: int = 9
	var ancho: float = f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(f, c + Vector2(-ancho / 2.0, f.get_ascent(tam) / 2.0 - 1.0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, ArteCombate.CREMA)


# Las lineas de un bando: [clase, texto con bbcode], primero las que acaban
# antes y al final las que duran siempre.
func lineas(bando: String) -> Array:
	var con_turnos: Array = []
	var siempre: Array = []
	var efectos: Dictionary = combate.tablero.efectos.get(bando, {})
	for id: String in efectos:
		var def: CartaDef = Catalogo.carta(id)
		if def == null:
			continue
		var e: Dictionary = efectos[id]
		var turnos: int = int(e["turnos"])
		var queda: String
		if int(e["espera"]) > 0:
			queda = tr("en espera")
		elif turnos == 0:
			queda = tr("este turno")
		elif turnos > 0:
			queda = tr("1 turno") if turnos == 1 else tr("%d turnos") % turnos
		var texto: String = tr(def.nombre)
		if queda != "":
			texto += " [color=#%s]· %s[/color]" % [ArteCombate.GRIS.to_html(false), queda]
		var linea: Array = [EfectosBarra.clase(def), texto]
		if turnos < 0:
			siempre.append(linea)
		else:
			con_turnos.append([turnos, linea])
	con_turnos.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var out: Array = []
	for par: Array in con_turnos:
		out.append(par[1])
	return out + siempre


# La clase de una carta, por sus etiquetas (la de su simbolo).
static func clase(def: CartaDef) -> String:
	for e: String in def.etiquetas:
		match e:
			"movimiento", "economia", "proteccion":
				return e
			"tablero", "enemigo":
				return "tablero"
	return "potenciador"


# La placa con la lista del medallon i, debajo de el (-1 la quita).
func _mostrar(i: int) -> void:
	_encima = i
	_lista.visible = i >= 0 and combate != null
	if not _lista.visible:
		return
	_titulo.text = tr(TITULO[i])
	_titulo.add_theme_color_override("font_color", TITULO_COLOR[i])
	for f: Node in _filas.get_children():
		_filas.remove_child(f)
		f.queue_free()
	var todas: Array = lineas(_bando(i))
	if todas.is_empty():
		todas = [["", "[color=#%s]%s[/color]" % [ArteCombate.GRIS.to_html(false), tr("Nada activo ahora mismo")]]]
	for l: Array in todas:
		_filas.add_child(_fila(String(l[0]), String(l[1])))
	var alto: float = _filas.position.y + _filas.get_combined_minimum_size().y + MARGEN - 2.0
	_lista.size = Vector2(ANCHO_LISTA, alto)
	var x: float = clampf(global_position.x + _centro(i).x - 24.0, 8.0, get_viewport_rect().size.x - 8.0 - ANCHO_LISTA)
	_lista.global_position = Vector2(x, global_position.y + LADO + 14.0)


func _fila(clase_efecto: String, texto: String) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var simbolo := TextureRect.new()
	simbolo.texture = SIMBOLO.get(clase_efecto, null)
	simbolo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	simbolo.custom_minimum_size = Vector2.ONE * LADO_SIMBOLO
	simbolo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	simbolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(simbolo)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.custom_minimum_size.x = ANCHO_LISTA - 2.0 * MARGEN - LADO_SIMBOLO - 6.0
	t.add_theme_font_override("normal_font", ArteCombate.espaciada())
	t.add_theme_font_size_override("normal_font_size", 12)
	t.add_theme_color_override("default_color", ArteCombate.CREMA)
	t.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
	t.add_theme_constant_override("outline_size", 2)
	t.text = texto
	fila.add_child(t)
	return fila
