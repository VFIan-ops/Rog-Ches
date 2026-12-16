class_name CeldaColeccion
extends Button

# =========================================================
#  UNA CASILLA DE LA COLECCION, con el soporte de cada cosa:
#     rey      placa de madera con su retrato y su nombre
#     pieza    el marco de su rareza (CasillaRareza)
#     carta    su cara a escala reducida (CaraCarta)
#     gambit   un marco cuadrado con su moneda
#  Lo bloqueado va apagado y con candado; lo que es tuyo para siempre lleva
#  una banda burdeos en la esquina. marcar() le pone la senal de elegido:
#  la corona del rey con el que juegas, la estrella de una favorita o el
#  visto de un gambit que llevas. Crece un poco al pasar el raton.
# =========================================================

const TAM := {
	"rey": Vector2(112, 122), "pieza": Vector2(76, 83),
	"carta": Vector2(72, 108), "gambit": Vector2(105, 99),
}
const ESCALA_CARTA := 0.1875
const MADERA := Color("a58c6b")         # la placa de un rey sin elegir
const MADERA_LUZ := Color("ffdf95")
const FILO_SINERGIA := Color("bcf9ed")
const RESPLANDOR_SINERGIA := Color(0.27, 0.91, 0.85, 0.72)
const CRECE := 1.07

var tipo: String
var id: String
var _madera: CanvasItem
var _filo: Panel


func _init(p_tipo: String, p_id: String, estado: String, rey: String = "") -> void:
	tipo = p_tipo
	id = p_id
	name = p_id
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = TAM[tipo]
	size = TAM[tipo]
	pivot_offset = size / 2.0
	for e: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(e, StyleBoxEmpty.new())
	var bloqueada: bool = estado == "bloqueado"
	match tipo:
		"rey":
			_montar_rey(bloqueada)
		"pieza":
			_montar_pieza(bloqueada)
		"carta":
			_montar_carta(bloqueada, rey)
		"gambit":
			_montar_gambit(bloqueada)
	if estado == "tuyo" and tipo != "rey":
		var banda := ArteColeccion.dibujo(ArteColeccion.banda(), Rect2(Vector2.ZERO, ArteColeccion.banda().get_size()))
		banda.name = "Permanente"
		banda.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(banda)
	if bloqueada:
		var caja := Rect2(size / 2.0 - Vector2(10, 15), Vector2(20, 30))
		if tipo == "rey":
			caja = Rect2(size.x - 24, 8, 14, 21)
		elif tipo == "carta":
			caja.position.y = 36      # sobre la ilustracion, sin tapar el nombre
		var candado := ArteColeccion.icono(ArteColeccion.CANDADO, caja)
		candado.name = "Candado"
		add_child(candado)
	mouse_entered.connect(_crecer.bind(CRECE))
	mouse_exited.connect(_crecer.bind(1.0))


func _montar_rey(bloqueada: bool) -> void:
	_madera = ArteColeccion.placa(Rect2(Vector2.ZERO, size))
	_madera.modulate = MADERA
	add_child(_madera)
	var retrato := ArteColeccion.icono(FichaCombate.recortar(Coleccion.textura("rey", id)), Rect2(24, 10, 64, 70))
	retrato.modulate = ArteColeccion.APAGADO if bloqueada else Color.WHITE
	add_child(retrato)
	var nombre: String = CeldaColeccion.nombre_corto(tr(Catalogo.rey(id).nombre))
	var tam: int = 12
	while tam > 8 and ArteCombate.FUENTE.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 96.0:
		tam -= 1
	var l := ArteColeccion.rotulo(nombre, Rect2(8, 83, 96, 30), tam,
		ArteColeccion.TENUE.darkened(0.25) if bloqueada else Color("fdf3e3"), true)
	add_child(l)


func _montar_pieza(bloqueada: bool) -> void:
	var c := CasillaRareza.new()
	c.custom_minimum_size = size
	c.size = size
	c.apagada = bloqueada
	c.poner(Coleccion.rareza_de("pieza", id), Coleccion.textura("pieza", id))
	add_child(c)
	_montar_filo()


func _montar_carta(bloqueada: bool, rey: String) -> void:
	var c := CaraCarta.new(ESCALA_CARTA)
	c.poner(id, rey)
	c.modulate = ArteColeccion.APAGADO if bloqueada else Color.WHITE
	add_child(c)
	if not bloqueada and Catalogo.carta(id).mejora_con(Catalogo.rey(rey)):
		_montar_brillo_sinergia()
	_montar_filo()


func _montar_brillo_sinergia() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.draw_center = false
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(4)
	estilo.border_color = FILO_SINERGIA
	estilo.shadow_color = RESPLANDOR_SINERGIA
	estilo.shadow_size = 5
	var brillo := Panel.new()
	brillo.name = "BrilloSinergia"
	brillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brillo.show_behind_parent = true
	brillo.position = Vector2(-1, -1)
	brillo.size = size + Vector2(2, 2)
	brillo.add_theme_stylebox_override("panel", estilo)
	add_child(brillo)


func _montar_gambit(bloqueada: bool) -> void:
	add_child(ArteColeccion.dibujo(ArteColeccion.MARCO_GAMBIT, Rect2(Vector2.ZERO, size)))
	var moneda := ArteColeccion.icono(Coleccion.textura("gambit", id), Rect2(Vector2.ZERO, size).grow(-14))
	moneda.modulate = ArteColeccion.APAGADO if bloqueada else Color.WHITE
	add_child(moneda)
	_montar_filo()


# El filo de oro de la que ensena la ficha.
func _montar_filo() -> void:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = ArteColeccion.ORO
	s.set_border_width_all(2)
	_filo = Panel.new()
	_filo.add_theme_stylebox_override("panel", s)
	_filo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filo.position = Vector2(-2, -2)
	_filo.size = size + Vector2(4, 4)
	_filo.visible = false
	add_child(_filo)


# La ensena la ficha.
func senalar(si: bool) -> void:
	if _madera != null:
		_madera.modulate = MADERA_LUZ if si else MADERA
	if _filo != null:
		_filo.visible = si


func marcar(nombre: String, tex: Texture2D) -> void:
	var lado: float = 22.0 if tipo == "pieza" else 28.0
	var marca := ArteColeccion.icono(tex, Rect2(size.x - lado - 6, 6, lado, lado))
	if tipo == "carta":
		marca.size = Vector2(20, 20)
		marca.position = Vector2(45, 24)
		marca.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marca.name = nombre
	add_child(marca)


func _crecer(hasta: float) -> void:
	z_index = 1 if hasta > 1.0 else 0
	create_tween().tween_property(self, "scale", Vector2.ONE * hasta, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# Sin "Rey", "de la"... que no cabe: "Rey de la Fortaleza" es "Fortaleza".
static func nombre_corto(nombre: String) -> String:
	var corto: String = nombre.trim_prefix("Rey ").trim_suffix(" King")
	for sobra: String in ["de la ", "del ", "de "]:
		corto = corto.trim_prefix(sobra)
	return corto.left(1).to_upper() + corto.substr(1)
