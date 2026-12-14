class_name FichaCombate
extends Control

# =========================================================
#  LA FICHA: lo que hace aquello por lo que pasa el raton (una pieza del
#  tablero, de la tienda o del inventario, un sobre, una carta o un gambit).
#
#  Madera con marco dorado. Arriba, el dibujo en un hueco, el nombre y la
#  rareza en su color; una raya dorada; y debajo, en las piezas, la rejilla
#  de movimientos (donde se mueve y donde captura, desde el centro de un
#  tablero vacio de 7x7) a la izquierda y la descripcion a la derecha. En un
#  sobre, la rejilla son las probabilidades de cada rareza; en las cartas y
#  los gambits, el texto va a todo el ancho.
# =========================================================

const HUNDIDO := Color("1e0f07")
const HUNDIDO_FILO := Color("8a6a2e")
const MUEVE := Color("5bb84a")
const CAPTURA := Color("d2433a")
const LADO_REJILLA := 7

var _icono: TextureRect
var _nombre: Label
var _rareza: Label
var _texto: Label
var _rejilla: Rejilla
var _leyenda: HBoxContainer


func _init() -> void:
	name = "Ficha"
	position = Disposicion.FICHA.position
	size = Disposicion.FICHA.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(ArteCombate.placa_madera(size))
	add_child(_hueco(Rect2(12, 12, 34, 34)))
	_icono = TextureRect.new()
	_icono.position = Vector2(15, 15)
	_icono.size = Vector2(28, 28)
	_icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icono)
	_nombre = ArteCombate.texto("", 18)
	_nombre.name = "Nombre"
	_nombre.position = Vector2(54, 8)
	_nombre.size = Vector2(256, 22)
	_nombre.clip_text = true
	add_child(_nombre)
	_rareza = ArteCombate.texto("", 13)
	_rareza.name = "Rareza"
	_rareza.position = Vector2(54, 30)
	_rareza.size = Vector2(256, 16)
	add_child(_rareza)
	var raya := ColorRect.new()
	raya.color = HUNDIDO_FILO
	raya.position = Vector2(12, 53)
	raya.size = Vector2(size.x - 24, 1)
	raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raya)
	_rejilla = Rejilla.new()
	_rejilla.position = Vector2(12, 62)
	_rejilla.size = Vector2(118, 118)
	add_child(_rejilla)
	_leyenda = HBoxContainer.new()
	_leyenda.position = Vector2(12, 184)
	_leyenda.add_theme_constant_override("separation", 4)
	_leyenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_leyenda)
	for par: Array in [[MUEVE, "MUEVE"], [CAPTURA, "CAPTURA"]]:
		var cuadro := ColorRect.new()
		cuadro.color = par[0]
		cuadro.custom_minimum_size = Vector2(8, 8)
		cuadro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_leyenda.add_child(cuadro)
		_leyenda.add_child(ArteCombate.texto(String(par[1]), 12, ArteCombate.GRIS))
	_texto = ArteCombate.texto("", 14)
	_texto.name = "Descripcion"
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.add_theme_constant_override("line_spacing", -5)
	_texto.clip_text = true
	add_child(_texto)
	vacia()


func _hueco(r: Rect2) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = HUNDIDO
	s.border_color = HUNDIDO_FILO
	s.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", s)
	return p


# Sin nada encima: como usarla.
func vacia() -> void:
	_poner(null, tr("FICHA"), "", Color.WHITE, "PASA EL RATÓN POR UNA PIEZA O UN GAMBIT PARA VER QUÉ HACE.", true)
	_rejilla.piezas([], [])


func pieza(tipo: String, bando: String = Bando.BLANCAS, id_rey: String = "") -> void:
	var p := Pieza.new(tipo, bando)
	var tex: Texture2D = TableroVista.textura_de(p, id_rey)
	if p.es_rey() and id_rey != "":
		var r: ReyDef = Catalogo.rey(id_rey)
		_rejilla.piezas([], [])
		_poner(tex, tr(r.nombre).to_upper(), tr("REY DE NIVEL %d") % r.nivel, Ui.ORO,
			"%s\n\n%s" % [tr(r.movimiento_txt), tr(r.pasiva_txt)], false)
		return
	var def: PiezaDef = Catalogo.pieza(tipo)
	if def == null:
		vacia()
		return
	var patron: Array = FichaCombate.patron(tipo)
	_rejilla.piezas(patron[0], patron[1])
	_poner(tex, tr(def.nombre).to_upper(), tr(Rareza.NOMBRE[def.rareza]).to_upper(), Rareza.COLOR[def.rareza],
		tr(def.descripcion), true)


func sobre(id: String, nombre: String, rareza: String, tex: Texture2D) -> void:
	var def: SobreDef = Catalogo.sobre(id)
	_rejilla.barras(def.probabilidades)
	_poner(tex, nombre, tr("%d CARTAS") % def.num_cartas, Rareza.COLOR[rareza], tr("LO QUE PUEDE TOCARTE EN CADA CARTA."), true)


func carta(id: String) -> void:
	var def: CartaDef = Catalogo.carta(id)
	var texto: String = tr(def.texto)
	if def.duracion != "":
		texto += "\n\n" + def.duracion_texto()
	_poner(Arte.carta(id), tr(def.nombre).to_upper(), tr(Rareza.NOMBRE[def.rareza]).to_upper(), Rareza.COLOR[def.rareza], texto, false)


func gambit(id: String, anulado: bool = false) -> void:
	var def: GambitDef = Catalogo.gambit(id)
	var texto: String = tr(def.descripcion)
	if anulado:
		texto += "\n\n" + tr("ANULADO POR EL VIDENTE")
	_poner(Arte.gambit(id), tr(def.nombre).to_upper(), tr("GAMBIT"), Ui.ORO, texto, false)


# Una casilla con terreno: el campo y su regla.
func terreno(id: String) -> void:
	_poner(null, Terreno.nombre(id), tr("TERRENO"), Ui.ORO, Terreno.texto(id), false)


func _poner(tex: Texture2D, nombre: String, rareza: String, color: Color, texto: String, con_rejilla: bool) -> void:
	_icono.texture = tex
	_nombre.text = nombre
	_rareza.text = rareza
	_rareza.add_theme_color_override("font_color", color)
	_texto.text = tr(texto).to_upper()
	_rejilla.visible = con_rejilla
	_leyenda.visible = con_rejilla and _rejilla.modo == "piezas"
	_texto.position = Vector2(140, 62) if con_rejilla else Vector2(12, 62)
	_texto.size = Vector2(170, 194) if con_rejilla else Vector2(298, 194)


# Donde se mueve y donde captura una pieza desde el centro de un tablero de
# 7x7: [mueve, captura]. Para capturar se llena el resto de peones rivales;
# en rojo solo va donde captura sin poder moverse (el peon, en diagonal).
static func patron(tipo: String) -> Array:
	var centro := Vector2i(LADO_REJILLA / 2, LADO_REJILLA / 2)
	var vacio := TableroEstado.new(LADO_REJILLA, LADO_REJILLA)
	vacio.colocar(centro, tipo, Bando.BLANCAS)
	var mueve: Array[Vector2i] = Movimientos.pseudo(vacio, centro)
	var lleno := TableroEstado.new(LADO_REJILLA, LADO_REJILLA)
	lleno.colocar(centro, tipo, Bando.BLANCAS)
	for x: int in LADO_REJILLA:
		for y: int in LADO_REJILLA:
			if Vector2i(x, y) != centro:
				lleno.colocar(Vector2i(x, y), "peon", Bando.NEGRAS)
	var captura: Array[Vector2i] = []
	for c: Vector2i in Movimientos.pseudo(lleno, centro):
		if lleno.hay_pieza(c) and not c in mueve:
			captura.append(c)
	return [mueve, captura]


# La caja hundida de la ficha: la rejilla de movimientos o, en un sobre, una
# barra por rareza.
class Rejilla extends Control:
	var modo: String = "piezas"
	var _mueve: Array[Vector2i] = []
	var _captura: Array[Vector2i] = []
	var _barras: Dictionary = {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func piezas(mueve: Array[Vector2i], captura: Array[Vector2i]) -> void:
		modo = "piezas"
		_mueve = mueve
		_captura = captura
		queue_redraw()

	func barras(prob: Dictionary) -> void:
		modo = "barras"
		_barras = prob
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), FichaCombate.HUNDIDO)
		draw_rect(Rect2(Vector2.ZERO, size), FichaCombate.HUNDIDO_FILO, false, 1.0)
		if modo == "barras":
			_dibujar_barras()
			return
		var n: int = FichaCombate.LADO_REJILLA
		var lado: float = 14.0
		var o: Vector2 = ((size - Vector2(n, n) * lado) / 2.0).round()
		for x: int in n:
			for y: int in n:
				var c := Vector2i(x, y)
				var col: Color = Color("e8c98e") if (x + y) % 2 == 0 else Color("a87a48")
				if c in _captura:
					col = FichaCombate.CAPTURA
				elif c in _mueve:
					col = FichaCombate.MUEVE
				draw_rect(Rect2(o + Vector2(x, y) * lado, Vector2(lado - 1, lado - 1)), col)
		var centro: Vector2 = o + Vector2(n / 2, n / 2) * lado
		draw_rect(Rect2(centro + Vector2(3, 3), Vector2(lado - 7, lado - 7)), Color.WHITE)

	func _dibujar_barras() -> void:
		var fuente: Font = get_theme_default_font()
		var total: float = 0.0
		for r: String in Rareza.ORDEN:
			total += maxf(float(_barras.get(r, 0.0)), 0.0)
		var y: float = 10.0
		for r: String in Rareza.ORDEN:
			# son pesos: se pasan a la parte de cada rareza
			var p: float = maxf(float(_barras.get(r, 0.0)), 0.0) / maxf(total, 0.001)
			draw_string(fuente, Vector2(8, y + 11), tr(Rareza.NOMBRE[r]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Rareza.COLOR[r])
			draw_string(fuente, Vector2(8, y + 11), "%d%%" % roundi(p * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, 102, 12, ArteCombate.CREMA)
			draw_rect(Rect2(8, y + 15, 102, 6), Color(0, 0, 0, 0.4))
			draw_rect(Rect2(8, y + 15, 102 * clampf(p, 0.0, 1.0), 6), Rareza.COLOR[r])
			y += 26.0
