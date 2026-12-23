class_name PanelTienda
extends Control

# =========================================================
#  LA TIENDA DEL JUGADOR, en una vitrina: las tres piezas de pie sobre un
#  cojin del color de su rareza en la balda de arriba, los sobres en la de
#  abajo (los raros, con un resplandor de su rareza detras), cada precio en
#  el canto de su balda y el cristal por encima de todo. Cada cosa echa su
#  silueta en el fondo, como con luz de arriba a la izquierda, y una sombra
#  de contacto bajo su base. Arriba, el titulo y el boton de cambiar el
#  genero con su precio. Lo que vuelve a mitad de precio lleva su letrero
#  (CAIDO, DESERTOR) y la cifra en verde.
#
#  Con el MERCADO NEGRO abierto, los sobres se corren a la izquierda y en la
#  tercera columna de abajo sale su trueque, sobre terciopelo negro y con lo
#  que hay que entregar en vez del precio.
#
#  Las cortinas (CortinasTienda) tapan el genero mientras juega el rival y
#  cada vez que cambia.
#
#  Compra en tiempo real, en tu turno, sin salir del combate (lo que separa
#  RogChess de un ajedrez normal). Los botones son zonas sin dibujo: Hueco0
#  a Hueco2 (piezas), los de Sobres, Trueque y Reroll.
# =========================================================

signal aviso(texto: String)
signal pieza_comprada(tipo: String, desde: Vector2)
signal trueque_realizado
signal encima(tipo: String, id: String)   # para la ficha; "" = nada

const SIN_ORO := "NO TIENES ORO SUFICIENTE"
const VITRINA := preload("res://assets/arte/combate/vitrina.png")
const CRISTAL := preload("res://assets/arte/combate/cristal.png")
const BOLSA := preload("res://assets/arte/combate/bolsa.png")
const COJINES := {
	Rareza.COMUN: preload("res://assets/arte/combate/cojin_comun.png"),
	Rareza.RARA: preload("res://assets/arte/combate/cojin_rara.png"),
	Rareza.EPICA: preload("res://assets/arte/combate/cojin_epica.png"),
	Rareza.LEGENDARIA: preload("res://assets/arte/combate/cojin_legendaria.png"),
}
const COJIN_MERCADO := preload("res://assets/arte/combate/cojin_mercado.png")
const REROLL: Array[Texture2D] = [
	preload("res://assets/arte/combate/reroll_1.png"), preload("res://assets/arte/combate/reroll_2.png"),
	preload("res://assets/arte/combate/reroll_3.png"), preload("res://assets/arte/combate/reroll_4.png"),
]
const LUZ := {Rareza.RARA: Color("4a8fd8"), Rareza.EPICA: Color("b166e0"), Rareza.LEGENDARIA: Color("f0b93a")}

# Nombre corto, rareza (la del resplandor) y dibujo de cada sobre.
const SOBRES := {
	"starter_pack": ["Inicial", Rareza.COMUN], "stargazer": ["Estrellas", Rareza.RARA],
	"blessed_ascencion": ["Bendito", Rareza.EPICA], "crown_of_legends": ["Corona", Rareza.LEGENDARIA],
	"chaos_pack": ["Caos", Rareza.RARA], "curse_pack": ["Maldición", Rareza.RARA],
	"defense_pack": ["Defensa", Rareza.RARA], "gatcha_pack": ["Suerte", Rareza.RARA],
	"gold_pack": ["Oro", Rareza.RARA], "mutation_pack": ["Mutación", Rareza.RARA],
	"platoon_pack": ["Pelotón", Rareza.RARA], "rush_pack": ["Prisa", Rareza.RARA],
}

# Medidas dentro de la vitrina (326x258).
const BOLSA_EN := Vector2(22, 16)
const TITULO := Rect2(44, 11, 74, 30)
const REROLL_EN := Rect2(247, 8, 30, 30)       # centrado en la franja del titulo
const PRECIO_REROLL_X := 282.0                 # el precio, pegado a la derecha del boton
const PIEZAS_X: Array[float] = [69.0, 163.0, 257.0]
const SOBRES_X: Array[float] = [92.5, 233.5]
const COLUMNA_TRUEQUE := Rect2(-44, 146.4, 88, 98)
const COLUMNA_PIEZA := Rect2(-44, 49, 88, 98)   # x relativa a su centro
const COLUMNA_SOBRE := Rect2(-52, 148, 104, 96)
# Dentro de cada columna: el cojin, donde apoya la base de la pieza, donde
# apoya el sobre y el centro del canto de cada balda (el del precio).
const COJIN := Rect2(17, 52, 54, 29)
const ASIENTO := Vector2(44, 63.5)
const ESCALA_PIEZA := 0.37
const SOBRE_ABAJO := Vector2(52, 78)
# El dibujo del sobre es grande (se abre en grande, AperturaSobre): en la
# vitrina va a 58 de alto y algo estrechado.
const ALTO_SOBRE := 58.0
const ESTRECHA_SOBRE := 0.805
const CANTO_PIEZAS := 90.4
const CANTO_SOBRES := 88.8
# La silueta en el fondo, desplazada como con luz de arriba a la izquierda.
const SILUETA_DESPLAZA := Vector2(3.5, 1.0)
const SILUETA := Color(0.06, 0.0, 0.02, 0.42)
const CONTACTO := Color(0, 0, 0, 0.55)
const APAGADO := Color(0.72, 0.7, 0.7)
# Los letreros, arriba de su balda, y el precio de una oferta.
const LETRERO := Rect2(0, 1, 88, 12)
const QUEDAN := Rect2(0, 11, 88, 10)
const EVENTO := {"caido": ["CAÍDO", Color("ff8a7a")], "desertor": ["DESERTOR", Color("ffb85c")]}
const COLOR_MERCADO := Color("c9a8ff")
const COLOR_OFERTA := Color("8cff8c")
const ALTO_ENTREGA := 13.0

var combate: Combate
var bando: String = Bando.BLANCAS
var _huecos: Array[Button] = []
var _sobres: Array[Button] = []
var _trueque: Button
var _cortinas: CortinasTienda
var _tapado: bool = false         # el genero ya es otro, pero aun no se ensena
var _comprado := Rect2()          # el dibujo del sobre recien comprado
var _reroll: Button
var _precio_reroll: HBoxContainer
var _blanda: GradientTexture2D   # la sombra de contacto
var _luz: GradientTexture2D      # el resplandor de los sobres raros


func _init() -> void:
	position = Disposicion.TIENDA.position
	size = Disposicion.TIENDA.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_blanda = _degradado([0.0, 1.0], [1.0, 0.0])
	_luz = _degradado([0.0, 0.45, 1.0], [1.0, 0.55, 0.0])
	var fondo := TextureRect.new()
	fondo.texture = VITRINA
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var bolsa := _capa("Bolsa", Rect2(), BOLSA)
	bolsa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_poner_en(bolsa, self, Rect2(BOLSA_EN, BOLSA.get_size() / ArteCombate.DETALLE))
	var titulo := ArteCombate.rotulo("TIENDA", 15)
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_poner_en(titulo, self, TITULO)
	_reroll = Button.new()
	_reroll.name = "Reroll"
	_reroll.icon = REROLL[0]
	_reroll.flat = true
	_reroll.focus_mode = Control.FOCUS_NONE
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		_reroll.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	_reroll.add_theme_color_override("icon_hover_color", ArteCombate.BRILLO)
	_reroll.add_theme_color_override("icon_hover_pressed_color", ArteCombate.BRILLO)
	_reroll.add_theme_color_override("icon_pressed_color", ArteCombate.BRILLO)
	_reroll.position = REROLL_EN.position
	_reroll.size = REROLL_EN.size
	_reroll.pressed.connect(_cambiar)
	_reroll.mouse_entered.connect(_sonar_encima)
	add_child(_reroll)
	_unico(_reroll)
	Tecla.en(_reroll, "cambiar_tienda", Tecla.IZQUIERDA)
	_precio_reroll = ArteCombate.precio()
	_precio_reroll.alignment = BoxContainer.ALIGNMENT_BEGIN
	_poner_en(_precio_reroll, self, Rect2(PRECIO_REROLL_X, REROLL_EN.get_center().y - 9.0, 40, 18))
	for i: int in PIEZAS_X.size():
		var b := _columna("Hueco%d" % i, COLUMNA_PIEZA, PIEZAS_X[i])
		b.add_child(_capa("Cojin", COJIN, null))
		_capas_de_pie(b, "Pieza")
		_precio_en(b, CANTO_PIEZAS)
		_letrero_en(b)
		b.pressed.connect(_comprar.bind(i))
		b.mouse_entered.connect(func() -> void: _encima_pieza(i))
		_huecos.append(b)
	var sobres := Control.new()
	sobres.name = "Sobres"
	sobres.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sobres)
	for i: int in mini(SOBRES_X.size(), Tienda.HUECOS_SOBRE):
		var b := _columna("Sobre%d" % i, COLUMNA_SOBRE, SOBRES_X[i], sobres)
		b.add_child(_capa("Luz", Rect2(), _luz))
		_capas_de_pie(b, "Sobre")
		_precio_en(b, CANTO_SOBRES)
		b.pressed.connect(_comprar_sobre.bind(i))
		b.mouse_entered.connect(func() -> void: _encima_sobre(i))
		_sobres.append(b)
	_montar_trueque()
	_cortinas = CortinasTienda.new()
	_cortinas.movidas.connect(_desvanecer_precios)
	add_child(_cortinas)
	var cristal := TextureRect.new()
	cristal.texture = CRISTAL
	cristal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cristal)


func _montar_trueque() -> void:
	_trueque = _columna("Trueque", COLUMNA_TRUEQUE, PIEZAS_X[2])
	_trueque.add_child(_capa("Cojin", COJIN, COJIN_MERCADO))
	_capas_de_pie(_trueque, "Pieza")
	_letrero_en(_trueque)
	_poner_letrero(_trueque, "MERCADO NEGRO", COLOR_MERCADO)
	var quedan := ArteCombate.rotulo("", 8)
	quedan.name = "Quedan"
	quedan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_poner_en(quedan, _trueque, QUEDAN)
	_precio_en(_trueque, CANTO_PIEZAS)
	var precio: HBoxContainer = _trueque.get_node("Precio")
	var entrega: TextureRect = precio.get_child(0)
	entrega.name = "Entrega"
	precio.move_child(entrega, 1)
	(precio.get_node("Cifra") as Label).add_theme_color_override("font_color", COLOR_MERCADO)
	_trueque.pressed.connect(_cambiar_en_mercado)
	_trueque.mouse_entered.connect(func() -> void:
		if combate != null and not combate.tienda.trueque.is_empty():
			encima.emit("pieza", combate.tienda.trueque["recibes"]))


func _letrero_en(b: Button) -> void:
	var l := ArteCombate.rotulo("", 8)
	l.name = "Letrero"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_poner_en(l, b, LETRERO)


func _poner_letrero(b: Button, texto: String, color: Color = Color.WHITE) -> void:
	var l: Label = b.get_node("Letrero")
	l.text = tr(texto) if texto != "" else ""
	l.add_theme_color_override("font_color", color)


# Los precios van en el canto, fuera de la cortina: se van con ella.
func _desvanecer_precios() -> void:
	for b: Button in _huecos:
		(b.get_node("Precio") as Control).modulate.a = _cortinas.se_ve(0)
	for b: Button in _sobres + [_trueque]:
		(b.get_node("Precio") as Control).modulate.a = _cortinas.se_ve(1)


# Un boton sin dibujo que ocupa la columna de una cosa de la vitrina.
func _columna(nombre: String, caja: Rect2, centro_x: float, padre: Control = self) -> Button:
	var b := Button.new()
	b.name = nombre
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(centro_x + caja.position.x, caja.position.y)
	b.size = caja.size
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.mouse_entered.connect(_sonar_encima)
	b.mouse_exited.connect(func() -> void: encima.emit("", ""))
	padre.add_child(b)
	_unico(b)
	return b


func _capa(nombre: String, r: Rect2, tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.name = nombre
	t.texture = tex
	t.position = r.position
	t.size = r.size
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# La silueta en el fondo, la sombra de contacto y el dibujo, por ese orden
# (las sombras, sobre el cojin y bajo la pieza). Los coloca _de_pie.
func _capas_de_pie(b: Button, nombre: String) -> void:
	var silueta := _capa("Silueta", Rect2(), null)
	silueta.modulate = SILUETA
	b.add_child(silueta)
	var contacto := _capa("Contacto", Rect2(), _blanda)
	contacto.modulate = CONTACTO
	b.add_child(contacto)
	var dibujo := _capa(nombre, Rect2(), null)
	b.add_child(dibujo)
	# las piezas y los sobres van reducidos
	for n: TextureRect in [silueta, dibujo]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _precio_en(b: Button, y: float) -> void:
	_poner_en(ArteCombate.precio(), b, Rect2(0, y - 9.0, b.size.x, 18))


# El tamano, una vez dentro: fuera del arbol un texto se mide con la letra
# por defecto, mas alta, y su caja se quedaria con esa altura.
func _poner_en(n: Control, padre: Control, r: Rect2) -> void:
	padre.add_child(n)
	n.position = r.position
	n.size = r.size


# Los botones se buscan desde la escena con %Hueco0, %Reroll...
func _unico(n: Node) -> void:
	if owner != null:
		n.owner = owner
		n.unique_name_in_owner = true


# Un circulo difuminado blanco (se tine al dibujar): de dentro afuera, el
# alfa de cada corte.
func _degradado(cortes: Array[float], alfas: Array[float]) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(cortes)
	var colores := PackedColorArray()
	for a: float in alfas:
		colores.append(Color(1, 1, 1, a))
	g.colors = colores
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func montar(c: Combate) -> void:
	combate = c
	c.tienda.escaparate_cambiado.connect(refrescar)
	c.economia.oro_cambiado.connect(func(_b: String, _o: int) -> void: refrescar())
	c.economia.inventario_cambiado.connect(func(_b: String) -> void: refrescar())
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: _al_cambiar_turno())
	_tapado = false
	_al_cambiar_turno()


func _al_cambiar_turno() -> void:
	refrescar()
	if combate.turno.bando == bando:
		_cortinas.abrir()
	else:
		_cortinas.cerrar()


func refrescar() -> void:
	if combate == null or _tapado:
		return
	var mi_turno: bool = combate.turno.bando == bando and not combate.acabado
	for i: int in _huecos.size():
		var b: Button = _huecos[i]
		var id: String = combate.tienda.huecos[i]
		var def: PiezaDef = Catalogo.pieza(id) if id != "" else null
		(b.get_node("Cojin") as TextureRect).texture = COJINES[def.rareza if def != null else Rareza.COMUN]
		_de_pie(b, "Pieza", TableroVista.textura_de(Pieza.new(id, bando)) if def != null else null, ASIENTO, Vector2.ONE * ESCALA_PIEZA)
		var evento: Array = EVENTO.get(combate.tienda.evento_en(i), ["", Color.WHITE])
		_poner_letrero(b, evento[0], evento[1])
		_poner_precio(b, combate.tienda.precio(i) if def != null else -1, def != null and combate.tienda.precio(i) < def.precio)
		b.disabled = def == null or not mi_turno
		b.modulate = Color.WHITE if mi_turno else APAGADO
	for i: int in _sobres.size():
		var s: Button = _sobres[i]
		var sid: String = combate.tienda.sobres[i]
		var info: Array = SOBRES.get(sid, [sid, Rareza.COMUN])
		s.position.x = (PIEZAS_X[i] if combate.tienda.mercado else SOBRES_X[i]) + COLUMNA_SOBRE.position.x
		var tex: Texture2D = PanelTienda.textura_sobre(sid) if sid != "" else null
		var k: float = ALTO_SOBRE / tex.get_height() if tex != null else 1.0
		_de_pie(s, "Sobre", tex, SOBRE_ABAJO, Vector2(k * ESTRECHA_SOBRE, k))
		_poner_luz(s, String(info[1]), tex)
		_poner_precio(s, combate.tienda.precio_sobre(i) if sid != "" else -1,
			sid != "" and combate.tienda.precio_sobre(i) < Catalogo.sobre(sid).precio)
		s.tooltip_text = PanelTienda.nombre_sobre(sid) if sid != "" else ""
		s.disabled = sid == "" or not mi_turno
		s.modulate = Color.WHITE if mi_turno else APAGADO
	_pintar_trueque(mi_turno)
	(_precio_reroll.get_node("Cifra") as Label).text = str(combate.tienda.precio_reroll())
	_reroll.disabled = not mi_turno
	_reroll.modulate = Color.WHITE if mi_turno else APAGADO


# El trueque del mercado: lo que recibes, de pie, y debajo lo que entregas.
func _pintar_trueque(mi_turno: bool) -> void:
	var t: Dictionary = combate.tienda.trueque
	_trueque.visible = combate.tienda.mercado
	_trueque.disabled = t.is_empty() or not mi_turno
	_trueque.modulate = Color.WHITE if mi_turno else APAGADO
	(_trueque.get_node("Precio") as Control).visible = not t.is_empty()
	_de_pie(_trueque, "Pieza", TableroVista.textura_de(Pieza.new(t["recibes"], bando)) if not t.is_empty() else null, ASIENTO, Vector2.ONE * ESCALA_PIEZA)
	_trueque.tooltip_text = ""
	var quedan: int = Mercado.quedan(combate.turno.numero)
	(_trueque.get_node("Quedan") as Label).text = tr("ÚLTIMO TURNO") if quedan <= 1 else tr("QUEDAN %d TURNOS") % quedan
	if t.is_empty():
		return
	(_trueque.get_node("Precio/Cifra") as Label).text = "%dx" % t["cuantas"]
	var entrega: TextureRect = _trueque.get_node("Precio/Entrega")
	entrega.texture = FichaCombate.recortar(TableroVista.textura_de(Pieza.new(t["entregas"], bando)))
	entrega.custom_minimum_size = entrega.texture.get_size() * ALTO_ENTREGA / entrega.texture.get_height()
	_trueque.tooltip_text = tr("Entregas %d: %s") % [t["cuantas"], tr(Catalogo.pieza(t["entregas"]).nombre)]


# Pone el dibujo de una cosa de la vitrina de pie en base (el centro de
# abajo de lo que se ve de el, en su columna) a escala k, con su silueta y su
# sombra de contacto.
func _de_pie(b: Button, nombre: String, tex: Texture2D, base: Vector2, k: Vector2) -> void:
	var dibujo: TextureRect = b.get_node(nombre)
	var silueta: TextureRect = b.get_node("Silueta")
	var contacto: TextureRect = b.get_node("Contacto")
	dibujo.texture = tex
	silueta.texture = tex
	contacto.visible = tex != null
	if tex == null:
		return
	var visto: Rect2 = TableroVista.parte_visible(tex)
	dibujo.size = tex.get_size() * k
	dibujo.position = base - Vector2(visto.get_center().x, visto.end.y) * k
	silueta.size = dibujo.size
	silueta.position = dibujo.position + SILUETA_DESPLAZA
	var ancho: float = visto.size.x * k.x * 1.05
	contacto.size = Vector2(ancho, ancho * 0.24)
	contacto.position = base - contacto.size / 2.0


# El resplandor de un sobre raro: vez y media su lado, detras de su centro.
func _poner_luz(b: Button, r: String, tex: Texture2D) -> void:
	var luz: TextureRect = b.get_node("Luz")
	luz.visible = tex != null and LUZ.has(r)
	if not luz.visible:
		return
	var dibujo: TextureRect = b.get_node("Sobre")
	var lado: float = maxf(dibujo.size.x, dibujo.size.y) * 1.5
	luz.size = Vector2(lado, lado)
	luz.position = dibujo.position + dibujo.size / 2.0 - luz.size / 2.0
	luz.modulate = Color(LUZ[r] as Color, 0.75)


# En verde si esta rebajado.
func _poner_precio(b: Button, precio: int, rebajado: bool = false) -> void:
	var p: HBoxContainer = b.get_node("Precio")
	p.visible = precio >= 0
	var cifra: Label = p.get_node("Cifra")
	cifra.text = str(precio)
	cifra.add_theme_color_override("font_color", COLOR_OFERTA if rebajado else ArteCombate.CREMA)


# Donde estaba en la vitrina el sobre que se acaba de comprar (de ahi sale
# al abrirse), una vez.
func dibujo_comprado() -> Rect2:
	var r: Rect2 = _comprado
	_comprado = Rect2()
	return r


static func textura_sobre(id: String) -> Texture2D:
	var ruta: String = "res://assets/arte/sobres/%s.png" % id
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta) else null


static func nombre_sobre(id: String) -> String:
	return TranslationServer.translate("Sobre %s") % TranslationServer.translate(String(SOBRES.get(id, [id])[0]))


func _sonar_encima() -> void:
	Sonido.efecto("encima", "", 0.35)


func _encima_pieza(i: int) -> void:
	if combate != null and combate.tienda.huecos[i] != "":
		encima.emit("pieza", combate.tienda.huecos[i])


func _encima_sobre(i: int) -> void:
	if combate != null and combate.tienda.sobres[i] != "":
		encima.emit("sobre", combate.tienda.sobres[i])


func _comprar(i: int) -> void:
	if combate.turno.bando != bando or _tapado:
		return
	if not combate.economia.hay_hueco(bando):
		aviso.emit("INVENTARIO LLENO")
	else:
		var tipo: String = combate.tienda.huecos[i]
		if not combate.tienda.comprar(i, combate.economia, bando):
			aviso.emit(SIN_ORO)
		elif tipo != "":
			var r: String = Catalogo.pieza(tipo).rareza
			Sonido.efecto("comprar", "" if r == Rareza.COMUN else r)
			pieza_comprada.emit(tipo, _huecos[i].global_position + ASIENTO)


func _cambiar_en_mercado() -> void:
	if combate.turno.bando != bando or _tapado or combate.tienda.trueque.is_empty():
		return
	var tipo: String = combate.tienda.trueque["recibes"]
	var r: String = Catalogo.pieza(tipo).rareza
	var pega: String = combate.cambiar_en_mercado()
	if pega != "":
		aviso.emit(pega)
	else:
		trueque_realizado.emit()
		Sonido.efecto("comprar", "" if r == Rareza.COMUN else r)
		pieza_comprada.emit(tipo, _trueque.global_position + ASIENTO)


func _cambiar() -> void:
	if combate.turno.bando != bando or _tapado:
		return
	_tapado = true
	if not combate.tienda.reroll(combate.economia, bando, combate.turno.numero):
		_tapado = false
		aviso.emit(SIN_ORO)
	else:
		_cortinas.tapar(func() -> void:
			_tapado = false
			refrescar())
		Sonido.efecto("cambiar_tienda")
		# las flechas dan media vuelta
		var tw := create_tween()
		for f: int in [1, 2, 3, 0]:
			tw.tween_callback(func() -> void: _reroll.icon = REROLL[f])
			tw.tween_interval(0.05)


func boton_cambiar() -> Button:
	return _reroll


func _comprar_sobre(i: int) -> void:
	if combate.turno.bando != bando or _tapado:
		return
	if not (combate.economia.bandeja[bando] as Array).is_empty():
		aviso.emit("VACÍA LA BANDEJA ANTES DE ABRIR OTRO SOBRE")
	else:
		var sid: String = combate.tienda.sobres[i]
		_comprado = (_sobres[i].get_node("Sobre") as TextureRect).get_global_rect()
		if combate.comprar_sobre(i).is_empty():
			aviso.emit(SIN_ORO)
		else:
			Sonido.efecto("comprar_sobre", String(SOBRES.get(sid, ["", Rareza.COMUN])[1]))
