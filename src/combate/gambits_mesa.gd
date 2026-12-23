class_name GambitsMesa
extends Control

# =========================================================
#  LOS GAMBITS DE UN BANDO, en la mesa: una columna de ranuras en forma de
#  hexagono (marfil las tuyas, pizarra las del rival), cada una en el centro
#  de un tablon y con su surco tallado de lado a lado: el tuyo, del borde de
#  la mesa al marco del tablero; el del rival, del marco a la tienda o a la
#  ficha. Con dos huecos se usan los dos de abajo; con el Soberano, los tres.
#
#  Cada ranura lleva el emblema de su gambit llenando su hueco
#  (Arte.gambit_hueco); el anulado por el Vidente va en gris. Con el raton
#  encima se enciende: halo de su color, ranura y surco mas claros y el
#  emblema algo mas grande. Los que saltan cada N turnos (Turbatio, Gelu...)
#  llevan debajo una plaquita tallada con un reloj de arena y los turnos que
#  les faltan (contar); el ultimo, en oro. En la partida libre, pulsar un hueco abre la
#  lista para elegir (cambiarlo empieza otra partida); en la run y en el
#  tutorial solo se mira.
# =========================================================

signal elegido(hueco: int, id: String)
signal encima(id: String, anulado: bool)   # para la ficha; "" = nada

const RANURA := {
	"blancas": preload("res://assets/arte/combate/ranura_tuya.png"),
	"negras": preload("res://assets/arte/combate/ranura_rival.png"),
}
# La silueta de la ranura difuminada, en blanco: se tine al dibujar (oscura
# la sombra en la madera; del color de su bando, el halo).
const SOMBRA := preload("res://assets/arte/combate/ranura_sombra.png")
const HALO := preload("res://assets/arte/combate/ranura_halo.png")
# De la sombra a la luz: el marfil de tus piezas y la pizarra de las del rival.
# La plaquita de los turnos que faltan, bajo el hueco.
const CONTADOR := Vector2(30, 13)
const CONTADOR_BAJO := 33.0        # del centro del hueco al de la plaquita
const ORO_CONTADOR := Color("ffcf4a")
const FUENTE := preload("res://assets/fuentes/rogchess_jersey.ttf")
const PALETA := {
	"blancas": [Color("1f1c12"), Color("655130"), Color("a7864f"), Color("d4b474"), Color("f4d99e"), Color("ffefc1")],
	"negras": [Color("0a0c0e"), Color("17191c"), Color("25272b"), Color("36393e"), Color("4e5258"), Color("6b6e73")],
}
const CENTRO_HUECO := Vector2(22.4, 28.8)   # el del hueco oscuro, desde la esquina de la ranura
const COLOR_SOMBRA := Color(0.04, 0.02, 0.01)
const APAGADO := Color(0.45, 0.45, 0.5, 0.8)
# El surco, de arriba abajo: labio, canal, la linea (bisel de arriba, brillo
# y bisel de abajo), penumbra, canal y labio. Los cortes, en fracciones de su
# alto.
const SURCO_ALTO := 9.0
const CORTES_SURCO: Array[float] = [0.0, 0.105, 0.316, 0.421, 0.5, 0.605, 0.737, 0.895, 1.0]
const LABIO_ARRIBA := Color("471b01")
const LABIO_ABAJO := Color("4f1d0a")
const CANAL := Color("160700")
const CANAL_MEDIO := Color("331200")
const BAJO_PANEL := 3.0     # lo que el surco del rival se mete bajo la tienda o la ficha
const ENCENDIDO := 0.12     # segundos en encenderse o apagarse con el raton
const CRECE := 0.07         # lo que crece el emblema encendido
const MAS_LUZ := 0.12       # lo que se aclara la ranura encendida

var bando: String = Bando.BLANCAS
var elegible: bool = false
# Las x de los lados del marco del tablero (MarcoTablero.lados): ahi acaban
# los surcos.
var lados_marco := Vector2(131, 665):
	set(v):
		lados_marco = v
		queue_redraw()
var _paleta: Array[Color] = []
var _huecos: Array[TextureButton] = []
var _brillo: Array[float] = []   # de 0 (apagada) a 1 (encendida), por hueco
const DURACION_PULSO := 0.78
var _pulsos: Dictionary[String, float] = {}
var _encima: int = -1
var _ids: Array = []
var _anulados: Array = []
var _halo: Control
var _lista: PopupMenu
var _hueco_lista: int = -1
var _faltan: Array[int] = []    # por hueco: turnos para que salte (-1 = no cuenta)


func _init(p_bando: String = Bando.BLANCAS) -> void:
	bando = p_bando
	name = "Gambits_" + p_bando
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Disposicion.PANTALLA
	_paleta.assign(PALETA[p_bando])


func _ready() -> void:
	# El halo va entre las ranuras (se dibujan aqui) y los emblemas (en los
	# botones), sumando luz: alumbra la madera en vez de taparla.
	_halo = Control.new()
	_halo.name = "Halo"
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.material = suma
	_halo.draw.connect(_dibujar_halo)
	add_child(_halo)
	var tam: Vector2 = (RANURA[bando] as Texture2D).get_size()
	for i: int in Gambits.HUECOS_SOBERANO:
		var b := TextureButton.new()
		b.name = "Hueco%d" % i
		b.focus_mode = Control.FOCUS_NONE
		b.position = _esquina(i)
		b.size = tam
		b.pressed.connect(_pulsar.bind(i))
		b.mouse_entered.connect(_entrar.bind(i))
		b.mouse_exited.connect(_salir.bind(i))
		var moneda := TextureRect.new()
		moneda.name = "Moneda"
		moneda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		moneda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		moneda.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # reducida y creciendo
		b.add_child(moneda)
		add_child(b)
		_huecos.append(b)
		_brillo.append(0.0)
	set_process(false)
	_lista = PopupMenu.new()
	_lista.add_theme_font_size_override("font_size", 14)
	_lista.add_item("—")
	_lista.set_item_metadata(0, "")
	for id: String in Gambits.IMPLEMENTADOS:
		_lista.add_item(TranslationServer.translate(Catalogo.gambit(id).nombre).to_upper())
		_lista.set_item_metadata(_lista.item_count - 1, id)
	_lista.index_pressed.connect(func(i: int) -> void:
		elegido.emit(_hueco_lista, String(_lista.get_item_metadata(i))))
	add_child(_lista)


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
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if elegible else Control.CURSOR_ARROW
		var id: String = _ids[i]
		var moneda: TextureRect = b.get_node("Moneda")
		moneda.texture = Arte.gambit_hueco(id) if id != "" else null
		if moneda.texture != null:
			moneda.size = moneda.texture.get_size() / ArteCombate.DETALLE
			moneda.position = (CENTRO_HUECO - moneda.size / 2.0).round()
			moneda.pivot_offset = moneda.size / 2.0
		moneda.modulate = APAGADO if id in anulados else Color.WHITE
		moneda.scale = Vector2.ONE
	queue_redraw()
	_halo.queue_redraw()


# Los turnos que faltan a los periodicos de este bando (Gambits.PERIODO).
func contar(c: Combate) -> void:
	var antes: Array[int] = _faltan.duplicate()
	_faltan.clear()
	for i: int in _huecos.size():
		var id: String = _id(i)
		var vale: bool = _huecos[i].visible and id != "" and not id in _anulados
		_faltan.append(Gambits.turnos_para_disparo(c, bando, id) if vale else -1)
	if _faltan != antes:
		queue_redraw()


# El hueco de la lista de gambits que corresponde al boton i.
func hueco_de(i: int) -> int:
	return i - (_huecos.size() - _visibles())


# ------------------------------------------------------------ dibujo

# Primero todos los surcos; encima, cada ranura con su sombra en la madera y
# las cunas donde su surco llega a ella.
func _draw() -> void:
	var tex: Texture2D = RANURA[bando]
	for i: int in _huecos.size():
		if _huecos[i].visible:
			for tramo: Vector2 in _tramos(i):
				_surco(tramo.x, tramo.y, Disposicion.GAMBITS_Y[i], _brillo[i])
	for i: int in _huecos.size():
		if not _huecos[i].visible:
			continue
		var esquina: Vector2 = _esquina(i)
		var y: float = Disposicion.GAMBITS_Y[i]
		draw_texture(SOMBRA, esquina - (SOMBRA.get_size() - tex.get_size()) / 2.0, COLOR_SOMBRA)
		_cuna(esquina.x, y, 1.0, _brillo[i])
		_cuna(esquina.x + tex.get_width(), y, -1.0, _brillo[i])
		var luz: float = 1.0 + MAS_LUZ * _brillo[i]
		draw_texture(tex, esquina, Color(luz, luz, luz))
		if i < _faltan.size() and _faltan[i] > 0:
			_contador(Vector2(Disposicion.GAMBITS_X[bando], y + CONTADOR_BAJO), _faltan[i])


# La plaquita tallada: labio con luz abajo, canal oscuro, el reloj de arena
# a la izquierda y la cifra a la derecha.
func _contador(centro: Vector2, n: int) -> void:
	var r := Rect2((centro - CONTADOR / 2.0).round(), CONTADOR)
	draw_rect(r.grow(1.0), LABIO_ABAJO)
	draw_rect(r, CANAL)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color(0, 0, 0, 0.55))
	var tinta: Color = ORO_CONTADOR if n <= 1 else _paleta[5]
	var reloj := Vector2(r.position.x + 7.0, centro.y)
	draw_colored_polygon(PackedVector2Array([reloj + Vector2(-3, -4), reloj + Vector2(3, -4), reloj]), tinta)
	draw_colored_polygon(PackedVector2Array([reloj + Vector2(-3, 4), reloj + Vector2(3, 4), reloj]), tinta)
	var txt: String = str(n)
	var tam: int = 11
	var ancho: float = FUENTE.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var x: float = r.position.x + 13.0 + (r.size.x - 13.0 - ancho) / 2.0
	draw_string(FUENTE, Vector2(x, centro.y + FUENTE.get_ascent(tam) / 2.0 - 0.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, tinta)


func _dibujar_halo() -> void:
	var tex: Texture2D = RANURA[bando]
	for i: int in _huecos.size():
		var pulso := _pulso(i)
		if pulso > 0.0:
			var centro := _esquina(i) + CENTRO_HUECO
			var tono := Color("ffce54") if bando == Bando.BLANCAS else Color("cda5ff")
			var avance := 1.0 - float(_pulsos[_id(i)]) / DURACION_PULSO
			for j: int in 6:
				var dir := Vector2.from_angle(PI / 6 + j * PI / 3)
				var p := centro + dir * (18 + 13 * avance)
				_halo.draw_line(p, p + dir * 6 * pulso, Color(tono, pulso), 2)
			_halo.draw_texture(HALO, centro - HALO.get_size() * 0.5, Color(tono, pulso))
		if _huecos[i].visible and _brillo[i] > 0.0:
			var donde: Vector2 = _esquina(i) - (HALO.get_size() - tex.get_size()) / 2.0
			_halo.draw_texture(HALO, donde, Color(_paleta[5], 0.9 * ease(_brillo[i], -2.0)))


# La esquina de la ranura i, con su hueco en el centro de su tablon.
func _esquina(i: int) -> Vector2:
	return (Vector2(Disposicion.GAMBITS_X[bando], Disposicion.GAMBITS_Y[i]) - CENTRO_HUECO).round()


# Los dos tramos del surco de la ranura i, (desde, hasta) en x: de lo que
# tiene a su izquierda hasta ella y de ella a lo que tiene a su derecha. Los
# dos se meten 1 px bajo la ranura.
func _tramos(i: int) -> Array[Vector2]:
	var izq: float = _esquina(i).x
	var der: float = izq + (RANURA[bando] as Texture2D).get_width()
	var desde: float = Disposicion.SURCO_DESDE_X
	var hasta: float = lados_marco.x
	if bando == Bando.NEGRAS:
		var y: float = Disposicion.GAMBITS_Y[i]
		var tienda: Rect2 = Disposicion.TIENDA
		var panel: Rect2 = tienda if y >= tienda.position.y and y <= tienda.end.y else Disposicion.FICHA
		desde = lados_marco.y
		hasta = panel.position.x + BAJO_PANEL
	var tramos: Array[Vector2] = []
	for t: Vector2 in [Vector2(desde, izq + 1.0), Vector2(der - 1.0, hasta)]:
		if t.y > t.x:
			tramos.append(t)
	return tramos


func _surco(x0: float, x1: float, y: float, b: float) -> void:
	var linea: Array[Color] = _linea(b)
	var colores: Array[Color] = [LABIO_ARRIBA, CANAL, linea[0], linea[1], linea[2], CANAL_MEDIO, CANAL, LABIO_ABAJO]
	var arriba: float = y - SURCO_ALTO / 2.0
	for k: int in colores.size():
		var y0: float = arriba + SURCO_ALTO * CORTES_SURCO[k]
		var y1: float = arriba + SURCO_ALTO * CORTES_SURCO[k + 1]
		draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), colores[k])


# Donde el surco llega a la ranura, la linea se abre en una cuna hasta su
# borde. hacia: 1 si la ranura queda a la derecha del borde, -1 si a la
# izquierda.
func _cuna(x_borde: float, y: float, hacia: float, b: float) -> void:
	var linea: Array[Color] = _linea(b)
	var punta := Vector2(x_borde - hacia * SURCO_ALTO * 0.45, y)
	var arriba := Vector2(x_borde + hacia, y - SURCO_ALTO * 0.38)
	var abajo := Vector2(x_borde + hacia, y + SURCO_ALTO * 0.38)
	draw_colored_polygon(PackedVector2Array([punta, arriba, abajo]), linea[2])
	draw_line(punta, arriba, linea[1], SURCO_ALTO * 0.09, true)
	draw_line(punta, abajo, linea[0], SURCO_ALTO * 0.09, true)


# La linea del surco (bisel de arriba, brillo y bisel de abajo), mas clara
# con la ranura encendida.
func _linea(b: float) -> Array[Color]:
	return [_paleta[2].lerp(_paleta[3], b), _paleta[4].lerp(_paleta[5], b), _paleta[3].lerp(_paleta[4], b)]


# ------------------------------------------------------------ raton

# Los efectos del primer turno llegan antes de que se llenen los huecos.
# Guardamos el id para que el destello siga al emblema correcto.
func activar(id: String) -> void:
	_pulsos[id] = DURACION_PULSO
	set_process(true)


func apagar() -> void:
	_pulsos.clear()
	set_process(true)


func _pulso(i: int) -> float:
	var queda: float = _pulsos.get(_id(i), 0.0)
	return smoothstep(0.0, 0.66, queda) * smoothstep(0.0, 0.10, DURACION_PULSO - queda)


func _entrar(i: int) -> void:
	_encima = i
	set_process(true)
	encima.emit(_id(i), _id(i) in _anulados)


func _salir(i: int) -> void:
	if _encima == i:
		_encima = -1
	set_process(true)
	encima.emit("", false)


# Enciende poco a poco la ranura con el raton encima (si lleva gambit, o si
# se puede elegir uno) y apaga las demas.
func _process(delta: float) -> void:
	for id: String in _pulsos.keys():
		_pulsos[id] -= delta
		if _pulsos[id] <= 0.0:
			_pulsos.erase(id)
	var quieto: bool = _pulsos.is_empty()
	for i: int in _huecos.size():
		var meta: float = 1.0 if i == _encima and (_id(i) != "" or elegible) else 0.0
		_brillo[i] = move_toward(_brillo[i], meta, delta / ENCENDIDO)
		quieto = quieto and _brillo[i] == meta
		var moneda := _huecos[i].get_node("Moneda") as TextureRect
		var pulso := _pulso(i)
		moneda.scale = Vector2.ONE * (1.0 + CRECE * ease(_brillo[i], -2.0) + pulso * 0.17)
		var luz := 1.0 + 0.48 * pulso
		moneda.self_modulate = Color(luz, luz, luz)
	queue_redraw()
	_halo.queue_redraw()
	if quieto:
		set_process(false)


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
