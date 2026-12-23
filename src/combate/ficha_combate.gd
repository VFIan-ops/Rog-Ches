class_name FichaCombate
extends Control

# =========================================================
#  LA FICHA: lo que hace aquello por lo que pasa el raton (una pieza del
#  tablero, de la tienda o del inventario, un sobre, una carta o un gambit).
#
#  La placa oscura con doble filo dorado. Arriba, el dibujo en un hueco y,
#  centrados, el nombre y la rareza en su color; una raya dorada; y debajo,
#  en las piezas y los reyes, la rejilla de movimientos (donde se mueve y
#  donde captura, desde el centro de un tablero vacio de 7x7) a la izquierda
#  y la descripcion a la derecha. En un sobre, la rejilla son las
#  probabilidades de cada rareza; en un gambit, su ejemplo en marcha
#  (DemoGambit); en las cartas, el texto va a todo el ancho. Los textos van
#  como se escriben, no en mayusculas.
# =========================================================

signal mostrada              # ensena otra cosa, o nada

const HUNDIDO := Color("1e0f07")
const HUNDIDO_FILO := Color("8a6a2e")
const MUEVE := Color("5bb84a")
const CAPTURA := Color("d2433a")
const LADO_REJILLA := 7
# Lo que hace un lobo segun los que haya de su bando (de 1 a 4), y lo que
# ganaria con otro.
const LOBO: Array[String] = [
	"Se mueve y captura a 1 casilla en línea recta.",
	"Se mueve y captura a 1 casilla en cualquier dirección.",
	"Se mueve y captura a 1 casilla en cualquier dirección. Al moverse, los enemigos de alrededor sangran.",
	"Se mueve y captura a 1 casilla en cualquier dirección o saltando 2 en diagonal. Al moverse, los enemigos de alrededor sangran.",
]
const LOBO_OTRO: Array[String] = [
	"Con otro lobo: también en diagonal.",
	"Con otro lobo: al moverse, los enemigos de alrededor sangran.",
	"Con otro lobo: también salta 2 casillas en diagonal.",
]

const ICONO := Rect2(12, 12, 34, 34)
const ICONO_LADO := 28.0
const NOMBRE := Rect2(54, 11, 256, 20)
const RAREZA := Rect2(54, 32, 256, 13)
const RAYA_Y := 53.0
const REJILLA := Rect2(12, 62, 118, 118)
const LEYENDA_Y := 186.0
const SINERGIA := Rect2(278, 12, 32, 32)
const TEXTO := Rect2(140, 62, 170, 194)
const TEXTO_ANCHO := Rect2(12, 62, 298, 194)
const INTERLINEA := 3

var sin_nada: bool = true    # el raton no esta sobre nada que explicar
var _icono: TextureRect
var _nombre: Label
var _rareza: Label
var _texto: Label
var _rejilla: Rejilla
var _leyenda: Control
var _demo: DemoGambit
var _sinergia: TextureRect     # el simbolo del rey que mejora la carta


func _init() -> void:
	name = "Ficha"
	position = Disposicion.FICHA.position
	size = Disposicion.FICHA.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var placa := Panel.new()
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_theme_stylebox_override("panel", ArteCombate.placa(size.y))
	_poner_en(placa, Rect2(Vector2.ZERO, size))
	var hueco := Panel.new()
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hueco.add_theme_stylebox_override("panel", FichaCombate.caja_hundida())
	_poner_en(hueco, ICONO)
	_icono = TextureRect.new()
	_icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_poner_en(_icono, Rect2(ICONO.get_center() - Vector2.ONE * ICONO_LADO / 2.0, Vector2.ONE * ICONO_LADO))
	_nombre = ArteCombate.rotulo("", 16, ArteCombate.CREMA, 2)
	_nombre.name = "Nombre"
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_poner_en(_nombre, NOMBRE)
	_rareza = ArteCombate.rotulo("", 9, ArteCombate.CREMA, 0, true)
	_rareza.name = "Rareza"
	_rareza.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_poner_en(_rareza, RAREZA)
	var raya := ColorRect.new()
	raya.color = Color(ArteCombate.ORO, 0.7)
	raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_poner_en(raya, Rect2(12, RAYA_Y, size.x - 24, 1))
	_rejilla = Rejilla.new()
	_poner_en(_rejilla, REJILLA)
	_demo = DemoGambit.new()
	_demo.name = "Ejemplo"
	_demo.visible = false
	_poner_en(_demo, Rect2(REJILLA.position, Vector2(118, 118)))
	_sinergia = TextureRect.new()
	_sinergia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_poner_en(_sinergia, SINERGIA)
	_leyenda = Control.new()
	_leyenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_poner_en(_leyenda, Rect2(REJILLA.position.x, LEYENDA_Y, REJILLA.size.x, 14))
	var x: float = 2.0
	for par: Array in [[MUEVE, "mueve"], [CAPTURA, "captura"]]:
		var cuadro := ColorRect.new()
		cuadro.color = par[0]
		cuadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cuadro.position = Vector2(x, 7)
		cuadro.size = Vector2(6, 6)
		_leyenda.add_child(cuadro)
		var l := ArteCombate.rotulo(String(par[1]), 8, ArteCombate.GRIS, 0)
		_leyenda.add_child(l)
		l.position = Vector2(x + 9, 0)
		x += 9.0 + ArteCombate.FUENTE.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 12.0
	_texto = ArteCombate.rotulo("", 10, ArteCombate.CREMA, 0, true)
	_texto.name = "Descripcion"
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.clip_text = true
	_poner_en(_texto, TEXTO)
	vacia()


# El tamano, una vez dentro: fuera del arbol un texto se mide con la letra
# por defecto, mas alta.
func _poner_en(n: Control, r: Rect2) -> void:
	add_child(n)
	n.position = r.position
	n.size = r.size


# Fondo oscuro con un filo fino dorado apagado: el hueco del dibujo y el de
# la rejilla.
static func caja_hundida() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = HUNDIDO
	s.border_color = HUNDIDO_FILO
	s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	return s


# Sin nada encima: como usarla.
func vacia() -> void:
	_rejilla.piezas([], [])
	_poner(null, tr("FICHA"), "", Color.WHITE, "Pasa el ratón por una pieza o un gambit para ver qué hace.", true, true)


# 'girada': la tiene al lado una rosa de los vientos, y se ensena como se
# mueve ahora.
func pieza(tipo: String, bando: String = Bando.BLANCAS, id_rey: String = "", girada: bool = false) -> void:
	var p := Pieza.new(tipo, bando)
	var tex: Texture2D = TableroVista.textura_de(p, id_rey)
	if p.es_rey() and id_rey != "":
		var r: ReyDef = Catalogo.rey(id_rey)
		var del_rey: Array = FichaCombate.patron(tipo, r)
		_rejilla.piezas(del_rey[0], del_rey[1])
		_poner(tex, tr(r.nombre), tr("Rey de nivel %d") % r.nivel, ArteCombate.ORO,
			"%s\n\n%s" % [tr(r.movimiento_txt), tr(r.pasiva_txt)], true)
		return
	var def: PiezaDef = Catalogo.pieza(tipo)
	if def == null:
		vacia()
		return
	var trayectorias: Array = FichaCombate.patron(tipo, null, girada)
	_rejilla.piezas(trayectorias[0], trayectorias[1])
	if girada:
		_poner(tex, tr(def.nombre), tr("Girada por la rosa"), RosaVista.COLOR, "Junto a una rosa de los vientos, lo recto pasa a diagonal y lo diagonal a recto.", true)
		return
	_poner(tex, tr(def.nombre), tr(Rareza.NOMBRE[def.rareza]), Rareza.COLOR[def.rareza], tr(def.descripcion), true)


# Un lobo del tablero, con lo que hace ahora: depende de los que haya de su
# bando ('manada').
func lobo(p: Pieza, manada: int) -> void:
	var nivel: int = clampi(manada, 1, LOBO.size())
	var trayectorias: Array = FichaCombate.patron(p.tipo, null, false, nivel, p.alfa)
	_rejilla.piezas(trayectorias[0], trayectorias[1])
	var parrafos: PackedStringArray = [tr(LOBO[nivel - 1])]
	if p.alfa:
		parrafos.append(tr("Es el Lobo Alfa: donde andaba 1 casilla, anda hasta 2."))
	if nivel < LOBO.size():
		parrafos.append(tr(LOBO_OTRO[nivel - 1]))
	_poner(TableroVista.textura_de(p), tr(Catalogo.pieza(p.tipo).nombre), tr("Manada: nivel %d de %d") % [nivel, LOBO.size()],
		TableroVista.COLOR_ZARPAZO[nivel], "\n\n".join(parrafos), true)


func sobre(id: String, nombre: String, rareza: String, tex: Texture2D) -> void:
	var def: SobreDef = Catalogo.sobre(id)
	_rejilla.barras(def.probabilidades)
	_poner(tex, nombre, tr("%d cartas") % def.num_cartas, Rareza.COLOR[rareza], tr("Lo que puede tocarte en cada carta."), true)


# 'rey': el del que la juega, por si la mejora (con su simbolo).
func carta(id: String, rey: String = "") -> void:
	var def: CartaDef = Catalogo.carta(id).de_rey(Catalogo.rey(rey))
	var texto: String = tr(def.texto)
	if def.duracion != "":
		texto += "\n\n" + def.duracion_texto()
	_poner(Arte.carta(id), tr(def.nombre), tr(Rareza.NOMBRE[def.rareza]), Rareza.COLOR[def.rareza], texto, false)
	if def.mejorada:
		_rareza.text += " · " + tr("Mejorada por tu rey")
		_sinergia.texture = Arte.sinergia(rey)


func gambit(id: String, anulado: bool = false) -> void:
	var def: GambitDef = Catalogo.gambit(id)
	var texto: String = tr(def.descripcion)
	if anulado:
		texto += "\n\n" + tr("Anulado por el Vidente")
	var con_ejemplo: bool = DemoGambit.tiene(id) and not anulado
	_poner(Arte.gambit(id), tr(def.nombre), tr("Gambit"), ArteCombate.ORO, texto, false)
	if con_ejemplo:
		_rejilla.visible = false
		_texto.position = TEXTO.position
		_texto.size = TEXTO.size
		_apretar()
		_demo.id = id
		_demo.visible = true   # al verse empieza (DemoGambit)


# Una casilla con terreno: el campo y su regla.
func terreno(id: String) -> void:
	_poner(null, Terreno.nombre(id, false), tr("Terreno"), ArteCombate.ORO, Terreno.texto(id), false)


func _poner(tex: Texture2D, nombre: String, rareza: String, color: Color, texto: String, con_rejilla: bool,
		nada: bool = false) -> void:
	_icono.texture = FichaCombate.recortar(tex)
	_nombre.text = nombre
	_rareza.text = rareza
	_rareza.add_theme_color_override("font_color", color)
	_texto.text = tr(texto)
	_sinergia.texture = null
	_demo.visible = false
	_rejilla.visible = con_rejilla
	_leyenda.visible = con_rejilla and _rejilla.modo == "piezas"
	var caja: Rect2 = TEXTO if con_rejilla else TEXTO_ANCHO
	_texto.position = caja.position
	_texto.size = caja.size
	_apretar()
	sin_nada = nada
	mostrada.emit()


# Un texto que no cabe junta sus lineas antes que perder la ultima.
func _apretar() -> void:
	for entre: int in range(INTERLINEA, -3, -1):
		_texto.add_theme_constant_override("line_spacing", entre)
		if _texto.get_line_count() <= _texto.get_visible_line_count():
			return


# Lo que se ve de un dibujo, sin su margen transparente, para que llene el
# hueco: las piezas traen mucho margen y saldrian diminutas.
static func recortar(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var recorte := AtlasTexture.new()
	recorte.atlas = tex
	recorte.region = TableroVista.parte_visible(tex)
	return recorte


# Donde se mueve y donde captura una pieza desde el centro de un tablero de
# 7x7: [mueve, captura]. Para capturar se llena el resto de peones rivales;
# en rojo solo va donde captura sin poder moverse (el peon, en diagonal).
# Un rey se mueve segun su clase: se pasa su ReyDef. 'girada', como si
# tuviera al lado una rosa de los vientos. 'manada' y 'alfa', para el lobo.
static func patron(tipo: String, rey: ReyDef = null, girada: bool = false, manada: int = 1, alfa: bool = false) -> Array:
	var centro := Vector2i.ONE * floori(LADO_REJILLA / 2.0)
	var vacio := TableroEstado.new(LADO_REJILLA, LADO_REJILLA)
	vacio.poner_rey(Bando.BLANCAS, rey)
	vacio.colocar(centro, tipo, Bando.BLANCAS).alfa = alfa
	var esquinas: Array[Vector2i] = [Vector2i.ZERO, Vector2i(LADO_REJILLA - 1, 0), Vector2i(0, LADO_REJILLA - 1)]
	for i: int in manada - 1:
		vacio.colocar(esquinas[i], tipo, Bando.BLANCAS)   # alli no estorban
	var jugadas: Callable = func(t: TableroEstado) -> Array[Vector2i]:
		return Movimientos.pseudo_girada(t, centro, t.pieza_en(centro)) if girada else Movimientos.pseudo(t, centro)
	var mueve: Array[Vector2i] = jugadas.call(vacio)
	var lleno := TableroEstado.new(LADO_REJILLA, LADO_REJILLA)
	lleno.poner_rey(Bando.BLANCAS, rey)
	lleno.colocar(centro, tipo, Bando.BLANCAS).alfa = alfa
	for i: int in manada - 1:
		lleno.colocar(esquinas[i], tipo, Bando.BLANCAS)
	for x: int in LADO_REJILLA:
		for y: int in LADO_REJILLA:
			if not lleno.hay_pieza(Vector2i(x, y)):
				lleno.colocar(Vector2i(x, y), "peon", Bando.NEGRAS)
	var captura: Array[Vector2i] = []
	for c: Vector2i in jugadas.call(lleno):
		if lleno.hay_pieza(c) and not c in mueve:
			captura.append(c)
	return [mueve, captura]


# La caja hundida de la ficha: la rejilla de movimientos o, en un sobre, una
# barra por rareza.
class Rejilla extends Control:
	const CLARA := Color("e6c992")
	const OSCURA := Color("c9a56f")
	const JUNTAS := Color("2e2115")   # lo que asoma entre casillas, y el marco
	const MARCO := 7.0
	const CASILLA := 14.0
	const PASO := 15.0                # la casilla y su junta
	const CENTRO := Color("efe9ff")
	const LADO_CENTRO := 0.6          # la marca de la pieza, en fraccion de casilla
	const SOBRE_MUEVE := Color(0.30, 0.72, 0.26, 0.72)
	const SOBRE_CAPTURA := Color(0.82, 0.22, 0.20, 0.80)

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
		if modo == "barras":
			draw_style_box(FichaCombate.caja_hundida(), Rect2(Vector2.ZERO, size))
			_dibujar_barras()
			return
		draw_rect(Rect2(Vector2.ZERO, size), JUNTAS)
		var n: int = FichaCombate.LADO_REJILLA
		var centro := Vector2i.ONE * floori(n / 2.0)
		for x: int in n:
			for y: int in n:
				var c := Vector2i(x, y)
				var r := Rect2(Vector2(MARCO, MARCO) + Vector2(x, y) * PASO, Vector2(CASILLA, CASILLA))
				draw_rect(r, JUNTAS if c == centro else (CLARA if (x + y) % 2 == 0 else OSCURA))
				if c in _captura:
					draw_rect(r, SOBRE_CAPTURA)
				elif c in _mueve:
					draw_rect(r, SOBRE_MUEVE)
				if c == centro:
					var lado: float = roundf(CASILLA * LADO_CENTRO)
					draw_rect(Rect2(r.position + Vector2.ONE * roundf((CASILLA - lado) / 2.0), Vector2(lado, lado)), CENTRO)

	# Una fila por rareza: su nombre y su parte, y debajo la barra.
	func _dibujar_barras() -> void:
		var fuente: Font = ArteCombate.FUENTE
		var total: float = 0.0
		for r: String in Rareza.ORDEN:
			total += maxf(float(_barras.get(r, 0.0)), 0.0)
		var ancho: float = size.x - 16.0
		var base: float = fuente.get_ascent(8)
		for i: int in Rareza.ORDEN.size():
			var r: String = Rareza.ORDEN[i]
			# son pesos: se pasan a la parte de cada rareza
			var p: float = maxf(float(_barras.get(r, 0.0)), 0.0) / maxf(total, 0.001)
			var y: float = 8.0 + i * 27.0
			draw_string(fuente, Vector2(8, y + base), tr(Rareza.NOMBRE[r]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Rareza.COLOR[r])
			draw_string(fuente, Vector2(8, y + base), "%d%%" % roundi(p * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, ancho, 8, ArteCombate.CREMA)
			draw_rect(Rect2(8, y + 13, ancho, 5), Color(1, 1, 1, 0.08))
			draw_rect(Rect2(8, y + 13, maxf(1.0, ancho * clampf(p, 0.0, 1.0)), 5), Rareza.COLOR[r])
