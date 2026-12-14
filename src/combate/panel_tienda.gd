class_name PanelTienda
extends Control

# =========================================================
#  LA TIENDA DEL JUGADOR, en una vitrina: las tres piezas de pie sobre un
#  cojin del color de su rareza en la balda de arriba, los sobres en la de
#  abajo, cada precio en el canto de su balda y el cristal por encima de
#  todo. La rareza tambien la dice un resplandor detras de cada cosa. Arriba,
#  el titulo y el boton de cambiar el genero con su precio.
#
#  Compra en tiempo real, en tu turno, sin salir del combate (lo que separa
#  RogChess de un ajedrez normal). Los botones son zonas sin dibujo: Hueco0
#  a Hueco2 (piezas), los de Sobres y Reroll.
# =========================================================

signal aviso(texto: String)
signal encima(tipo: String, id: String)   # para la ficha; "" = nada

const VITRINA := preload("res://assets/arte/combate/vitrina.png")
const CRISTAL := preload("res://assets/arte/combate/cristal.png")
const BOLSA := preload("res://assets/arte/combate/bolsa.png")
const COJINES := {
	Rareza.COMUN: preload("res://assets/arte/combate/cojin_comun.png"),
	Rareza.RARA: preload("res://assets/arte/combate/cojin_rara.png"),
	Rareza.EPICA: preload("res://assets/arte/combate/cojin_epica.png"),
	Rareza.LEGENDARIA: preload("res://assets/arte/combate/cojin_legendaria.png"),
}
const REROLL: Array[Texture2D] = [
	preload("res://assets/arte/combate/reroll_1.png"), preload("res://assets/arte/combate/reroll_2.png"),
	preload("res://assets/arte/combate/reroll_3.png"), preload("res://assets/arte/combate/reroll_4.png"),
]
const LUZ := {Rareza.RARA: Color("4a8fd8"), Rareza.EPICA: Color("b166e0"), Rareza.LEGENDARIA: Color("f0b93a")}

# Nombre corto, rareza (la del marco y la luz) y dibujo de cada sobre.
const SOBRES := {
	"starter_pack": ["INICIAL", Rareza.COMUN], "stargazer": ["ESTRELLAS", Rareza.RARA],
	"blessed_ascencion": ["BENDITO", Rareza.EPICA], "crown_of_legends": ["CORONA", Rareza.LEGENDARIA],
	"chaos_pack": ["CAOS", Rareza.RARA], "curse_pack": ["MALDICIÓN", Rareza.RARA],
	"defense_pack": ["DEFENSA", Rareza.RARA], "gatcha_pack": ["SUERTE", Rareza.RARA],
	"gold_pack": ["ORO", Rareza.RARA], "mutation_pack": ["MUTACIÓN", Rareza.RARA],
	"platoon_pack": ["PELOTÓN", Rareza.RARA], "rush_pack": ["PRISA", Rareza.RARA],
}

# Medidas dentro de la vitrina (326x258).
const PIEZAS_X: Array[float] = [69.0, 163.0, 257.0]
const SOBRES_X: Array[float] = [92.5, 233.5]
const COLUMNA_PIEZA := Rect2(-44, 49, 88, 98)   # x relativa a su centro
const COLUMNA_SOBRE := Rect2(-52, 148, 104, 96)
const COJIN := Rect2(17, 52, 54, 29)            # dentro de la columna de la pieza
const PIEZA := Rect2(19, 2, 50, 64)
const SOBRE_ALTO := 58.0
const SOBRE_ABAJO := 78.0
const CANTO_PIEZAS := 84.0                     # donde va el precio, dentro de su columna
const CANTO_SOBRES := 81.0

var combate: Combate
var bando: String = Bando.BLANCAS
var _huecos: Array[Button] = []
var _sobres: Array[Button] = []
var _reroll: Button
var _precio_reroll: HBoxContainer
var _luz: GradientTexture2D


func _init() -> void:
	position = Disposicion.TIENDA.position
	size = Disposicion.TIENDA.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_luz = _textura_luz()
	var fondo := TextureRect.new()
	fondo.texture = VITRINA
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var bolsa := TextureRect.new()
	bolsa.texture = BOLSA
	bolsa.position = Vector2(12, 3)
	bolsa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bolsa)
	var titulo := ArteCombate.texto("TIENDA", 20)
	titulo.position = Vector2(36, 0)
	add_child(titulo)
	_reroll = Button.new()
	_reroll.name = "Reroll"
	_reroll.icon = REROLL[0]
	_reroll.flat = true
	_reroll.focus_mode = Control.FOCUS_NONE
	_reroll.position = Vector2(size.x - 78, -2)
	_reroll.size = Vector2(28, 28)
	_reroll.pressed.connect(_cambiar)
	_reroll.mouse_entered.connect(_sonar_encima)
	add_child(_reroll)
	_unico(_reroll)
	Tecla.en(_reroll, "cambiar_tienda", Tecla.IZQUIERDA)
	_precio_reroll = ArteCombate.precio(10, 14)
	_precio_reroll.position = Vector2(size.x - 48, 4)
	_precio_reroll.size = Vector2(40, 18)
	add_child(_precio_reroll)
	for i: int in PIEZAS_X.size():
		var b := _columna("Hueco%d" % i, COLUMNA_PIEZA, PIEZAS_X[i])
		b.add_child(_capa("Luz", Rect2(COJIN.get_center() - Vector2(40, 52), Vector2(80, 80)), _luz))
		b.add_child(_capa("Cojin", COJIN, null))
		b.add_child(_capa("Pieza", PIEZA, null))
		_precio_en(b, CANTO_PIEZAS)
		b.pressed.connect(_comprar.bind(i))
		b.mouse_entered.connect(func() -> void: _encima_pieza(i))
		_huecos.append(b)
	var sobres := Control.new()
	sobres.name = "Sobres"
	sobres.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sobres)
	for i: int in mini(SOBRES_X.size(), Tienda.HUECOS_SOBRE):
		var b := _columna("Sobre%d" % i, COLUMNA_SOBRE, SOBRES_X[i], sobres)
		var alto: float = SOBRE_ALTO
		b.add_child(_capa("Luz", Rect2(Vector2(COLUMNA_SOBRE.size.x / 2.0 - 40, SOBRE_ABAJO - alto / 2.0 - 40), Vector2(80, 80)), _luz))
		b.add_child(_capa("Sobre", Rect2(COLUMNA_SOBRE.size.x / 2.0 - 25, SOBRE_ABAJO - alto, 50, alto), null))
		_precio_en(b, CANTO_SOBRES)
		b.pressed.connect(_comprar_sobre.bind(i))
		b.mouse_entered.connect(func() -> void: _encima_sobre(i))
		_sobres.append(b)
	var cristal := TextureRect.new()
	cristal.texture = CRISTAL
	cristal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cristal)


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
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _precio_en(b: Button, y: float) -> void:
	var p := ArteCombate.precio(10, 14)
	p.position = Vector2(0, y - 9)
	p.size = Vector2(b.size.x, 18)
	b.add_child(p)


# Los botones se buscan desde la escena con %Hueco0, %Reroll...
func _unico(n: Node) -> void:
	if owner != null:
		n.owner = owner
		n.unique_name_in_owner = true


func _textura_luz() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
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
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: refrescar())
	refrescar()


func refrescar() -> void:
	if combate == null:
		return
	var mi_turno: bool = combate.turno.bando == bando and not combate.acabado
	var apagado := Color(0.72, 0.7, 0.7)
	for i: int in _huecos.size():
		var b: Button = _huecos[i]
		var id: String = combate.tienda.huecos[i]
		var def: PiezaDef = Catalogo.pieza(id) if id != "" else null
		var r: String = def.rareza if def != null else Rareza.COMUN
		(b.get_node("Cojin") as TextureRect).texture = COJINES[r]
		(b.get_node("Pieza") as TextureRect).texture = TableroVista.textura_de(Pieza.new(id, bando)) if def != null else null
		_poner_luz(b, r, def != null)
		_poner_precio(b, def.precio if def != null else -1)
		b.disabled = def == null or not mi_turno
		b.modulate = Color.WHITE if mi_turno else apagado
	for i: int in _sobres.size():
		var s: Button = _sobres[i]
		var sid: String = combate.tienda.sobres[i]
		var info: Array = SOBRES.get(sid, [sid, Rareza.COMUN])
		(s.get_node("Sobre") as TextureRect).texture = PanelTienda.textura_sobre(sid) if sid != "" else null
		_poner_luz(s, String(info[1]), sid != "")
		_poner_precio(s, combate.tienda.precio_sobre(i) if sid != "" else -1)
		s.tooltip_text = tr("SOBRE") + " " + tr(String(info[0])) if sid != "" else ""
		s.disabled = sid == "" or not mi_turno
		s.modulate = Color.WHITE if mi_turno else apagado
	(_precio_reroll.get_node("Cifra") as Label).text = str(combate.tienda.precio_reroll())
	_reroll.disabled = not mi_turno
	_reroll.modulate = Color.WHITE if mi_turno else apagado


func _poner_luz(b: Button, r: String, hay: bool) -> void:
	var luz: TextureRect = b.get_node("Luz")
	luz.visible = hay and LUZ.has(r)
	luz.modulate = LUZ.get(r, Color.WHITE)


func _poner_precio(b: Button, precio: int) -> void:
	var p: HBoxContainer = b.get_node("Precio")
	p.visible = precio >= 0
	(p.get_node("Cifra") as Label).text = str(precio)


static func textura_sobre(id: String) -> Texture2D:
	var ruta: String = "res://assets/arte/sobres/%s.png" % id
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta) else null


static func nombre_sobre(id: String) -> String:
	return "%s %s" % [TranslationServer.translate("SOBRE"), TranslationServer.translate(String(SOBRES.get(id, [id])[0]))]


func _sonar_encima() -> void:
	Sonido.efecto("encima", "", 0.35)


func _encima_pieza(i: int) -> void:
	if combate != null and combate.tienda.huecos[i] != "":
		encima.emit("pieza", combate.tienda.huecos[i])


func _encima_sobre(i: int) -> void:
	if combate != null and combate.tienda.sobres[i] != "":
		encima.emit("sobre", combate.tienda.sobres[i])


func _comprar(i: int) -> void:
	if combate.turno.bando != bando:
		return
	if not combate.economia.hay_hueco(bando):
		aviso.emit("INVENTARIO LLENO")
	else:
		var tipo: String = combate.tienda.huecos[i]
		if not combate.tienda.comprar(i, combate.economia, bando):
			aviso.emit("NO TIENES ORO SUFICIENTE")
		elif tipo != "":
			var r: String = Catalogo.pieza(tipo).rareza
			Sonido.efecto("comprar", "" if r == Rareza.COMUN else r)


func _cambiar() -> void:
	if combate.turno.bando != bando:
		return
	if not combate.tienda.reroll(combate.economia, bando, combate.turno.numero):
		aviso.emit("NO TIENES ORO SUFICIENTE")
	else:
		Sonido.efecto("cambiar_tienda")
		# las flechas dan media vuelta
		var tw := create_tween()
		for f: int in [1, 2, 3, 0]:
			tw.tween_callback(func() -> void: _reroll.icon = REROLL[f])
			tw.tween_interval(0.05)


func boton_cambiar() -> Button:
	return _reroll


func _comprar_sobre(i: int) -> void:
	if combate.turno.bando != bando:
		return
	if not combate.economia.hay_hueco_carta(bando):
		aviso.emit("NO TE CABEN MÁS CARTAS")
	else:
		var sid: String = combate.tienda.sobres[i]
		if combate.comprar_sobre(i).is_empty():
			aviso.emit("NO TIENES ORO SUFICIENTE")
		else:
			Sonido.efecto("comprar_sobre", String(SOBRES.get(sid, ["", Rareza.COMUN])[1]))
