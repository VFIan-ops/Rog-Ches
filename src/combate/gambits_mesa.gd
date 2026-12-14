class_name GambitsMesa
extends Control

# =========================================================
#  LOS GAMBITS DE UN BANDO, en la mesa: una columna de huecos en forma de
#  hexagono (marfil los tuyos, pizarra los del rival) unidos por un surco.
#  Con dos huecos se usan los dos de abajo; con el Soberano, los tres.
#
#  Cada hueco lleva las iniciales de su gambit; el anulado por el Vidente va
#  en gris. En la partida libre, pulsar un hueco abre la lista para elegir
#  (cambiarlo empieza otra partida); en la run y en el tutorial solo se mira.
# =========================================================

signal elegido(hueco: int, id: String)
signal encima(id: String, anulado: bool)   # para la ficha; "" = nada

const RANURA := {
	"blancas": preload("res://assets/arte/combate/ranura_tuya.png"),
	"negras": preload("res://assets/arte/combate/ranura_rival.png"),
}
const TINTA := {"blancas": Color("2a1a10"), "negras": Color("fbeabf")}
const SURCO := Color(0.06, 0.03, 0.02, 0.55)
const SURCO_LUZ := Color(0.85, 0.65, 0.35, 0.18)
const APAGADO := Color(0.45, 0.45, 0.5, 0.8)

var bando: String = Bando.BLANCAS
var elegible: bool = false
var _huecos: Array[TextureButton] = []
var _ids: Array = []
var _anulados: Array = []
var _lista: PopupMenu
var _hueco_lista: int = -1


func _init(p_bando: String = Bando.BLANCAS) -> void:
	bando = p_bando
	name = "Gambits_" + p_bando
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x: Vector2 = Disposicion.SURCOS_X[p_bando]
	position = Vector2(x.x, Disposicion.TABLERO.position.y)
	size = Vector2(x.y - x.x, Disposicion.TABLERO.size.y)


func _ready() -> void:
	var tex: Texture2D = RANURA[bando]
	var cx: float = float(Disposicion.GAMBITS_X[bando]) - position.x
	for i: int in Gambits.HUECOS_SOBERANO:
		var b := TextureButton.new()
		b.name = "Hueco%d" % i
		b.texture_normal = tex
		b.focus_mode = Control.FOCUS_NONE
		b.size = tex.get_size()
		b.position = (Vector2(cx, Disposicion.GAMBITS_Y[i] - position.y) - b.size / 2.0).round()
		b.pressed.connect(_pulsar.bind(i))
		b.mouse_entered.connect(func() -> void: encima.emit(_id(i), _id(i) in _anulados))
		b.mouse_exited.connect(func() -> void: encima.emit("", false))
		var l := Label.new()
		l.name = "Iniciales"
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", TINTA[bando])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = b.size
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		add_child(b)
		_huecos.append(b)
	_lista = PopupMenu.new()
	_lista.add_theme_font_size_override("font_size", 14)
	_lista.add_item("—")
	_lista.set_item_metadata(0, "")
	for id: String in Gambits.IMPLEMENTADOS:
		_lista.add_item(Catalogo.gambit(id).nombre.to_upper())
		_lista.set_item_metadata(_lista.item_count - 1, id)
	_lista.index_pressed.connect(func(i: int) -> void:
		elegido.emit(_hueco_lista, String(_lista.get_item_metadata(i))))
	add_child(_lista)


# El surco que une los huecos, de arriba abajo de la columna.
func _draw() -> void:
	var cx: float = float(Disposicion.GAMBITS_X[bando]) - position.x
	var arriba: float = Disposicion.GAMBITS_Y[0] - position.y - 40.0
	var abajo: float = Disposicion.GAMBITS_Y[Disposicion.GAMBITS_Y.size() - 1] - position.y + 70.0
	draw_line(Vector2(cx, arriba), Vector2(cx, abajo), SURCO, 4.0)
	draw_line(Vector2(cx + 2, arriba), Vector2(cx + 2, abajo), SURCO_LUZ, 1.0)


# ids: lo que lleva cada hueco; huecos: cuantos hay (2, o 3 con el Soberano).
func poner(ids: Array, huecos: int, anulados: Array) -> void:
	_anulados = anulados
	# con dos huecos van abajo: el primero de la lista es el del centro
	var desde: int = _huecos.size() - huecos
	_ids = []
	for i: int in _huecos.size():
		_ids.append(String(ids[i - desde]) if i >= desde and i - desde < ids.size() else "")
	for i: int in _huecos.size():
		var b: TextureButton = _huecos[i]
		b.visible = i >= desde
		var id: String = _ids[i]
		(b.get_node("Iniciales") as Label).text = GambitsMesa.iniciales(id)
		b.modulate = APAGADO if id != "" and id in anulados else Color.WHITE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if elegible else Control.CURSOR_ARROW


# El hueco de la lista de gambits que corresponde al boton i.
func hueco_de(i: int) -> int:
	return i - (_huecos.size() - _visibles())


func _visibles() -> int:
	var n: int = 0
	for b: TextureButton in _huecos:
		if b.visible:
			n += 1
	return n


func _id(i: int) -> String:
	return String(_ids[i]) if i < _ids.size() else ""


func _pulsar(i: int) -> void:
	if not elegible:
		return
	_hueco_lista = hueco_de(i)
	var b: TextureButton = _huecos[i]
	_lista.position = Vector2i((b.global_position + Vector2(b.size.x + 6, 0)).round())
	if bando == Bando.NEGRAS:
		_lista.position.x -= int(b.size.x) + 200
	_lista.popup()


# "Tormenta de acero" -> "TA"; una sola palabra, sus dos primeras letras.
static func iniciales(id: String) -> String:
	if id == "":
		return ""
	var palabras: PackedStringArray = Catalogo.gambit(id).nombre.to_upper().split(" ", false)
	var grandes: Array[String] = []
	for p: String in palabras:
		if p.length() > 2:
			grandes.append(p)
	if grandes.size() >= 2:
		return grandes[0].left(1) + grandes[1].left(1)
	return (grandes[0] if not grandes.is_empty() else palabras[0]).left(2)
