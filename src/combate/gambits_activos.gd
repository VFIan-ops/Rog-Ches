class_name GambitsActivos
extends Control

# =========================================================
#  GAMBITS ACTIVOS: al empezar el combate, los tuyos y los del rival con lo
#  que hace cada uno. Se va solo, con ENTENDIDO o en cuanto juegas; mientras
#  haya una guia abierta, espera.
# =========================================================

signal cerrado

const ANCHO := 800.0
const ALTO_FICHA := 84.0
const PASO := 88.0
const X := {"blancas": 26.0, "negras": 414.0}
const ROJO := Color("f09a84")
const TENUE := Color("b7a48c")
const ENTRA := 0.22
const SALE := 0.35

var _placa: Control
var _edad: float = 0.0
var _dura: float


# null si nadie lleva ninguno.
static func mostrar(escena: CombateEscena) -> GambitsActivos:
	var c: Combate = escena.combate
	var de: Dictionary = {}
	var filas: int = 0
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		var lista: Array = (c.tablero.gambits.get(b, []) as Array) + (c.gambits_anulados[b] as Array)
		de[b] = lista
		filas = maxi(filas, lista.size())
	if filas == 0:
		return null
	var g := GambitsActivos.new()
	g.name = "GambitsActivos"
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	g._dura = 5.5 + filas * 0.65
	g._montar(c, de, filas)
	escena.hud.add_child(g)
	c.jugada_hecha.connect(g.cerrar.unbind(3))
	c.desplegada.connect(g.cerrar.unbind(2))
	Sonido.efecto("guia", "", 0.45)
	return g


func _montar(c: Combate, de: Dictionary, filas: int) -> void:
	var tam := Vector2(ANCHO, 138 + filas * PASO)
	_placa = ArteCombate.placa_madera(tam)
	_placa.name = "Placa"
	_placa.mouse_filter = Control.MOUSE_FILTER_STOP
	_placa.position = ((Disposicion.PANTALLA - tam) / 2.0).round()
	_placa.modulate.a = 0.0
	add_child(_placa)
	ArteRun.rotulo(_placa, tr("GAMBITS ACTIVOS"), Rect2(24, 14, ANCHO - 48, 40), 28, Ui.CREMA)
	for b: String in de:
		var tuyo: bool = b == Bando.BLANCAS
		var color: Color = Ui.ORO if tuyo else ROJO
		_rotulo(_placa, tr("TUS GAMBITS" if tuyo else "GAMBITS DEL RIVAL"), Rect2(X[b], 56, 360, 30), 17, color)
		var ids: Array = de[b]
		for i: int in ids.size():
			_ficha(String(ids[i]), Vector2(X[b], 90 + i * PASO), color, ids[i] in (c.gambits_anulados[b] as Array))
		if ids.is_empty():
			_rotulo(_placa, tr("SIN GAMBITS"), Rect2(X[b] + 10, 110, 330, 46), 16, TENUE)
	_rotulo(_placa, tr("SE CIERRA SOLO"), Rect2(28, tam.y - 40, 400, 26), 13, TENUE)
	var b := Button.new()
	b.name = "Cerrar"
	b.text = tr("ENTENDIDO")
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	ArteCombate.boton_placa(b, 30)
	b.position = Vector2(ANCHO - 190, tam.y - 43)
	b.size = Vector2(162, 30)
	b.pressed.connect(cerrar)
	_placa.add_child(b)


func _ficha(id: String, donde: Vector2, color: Color, anulado: bool) -> void:
	var def: GambitDef = Catalogo.gambit(id)
	var fondo := ColorRect.new()
	fondo.name = "Ficha_" + id
	fondo.position = donde
	fondo.size = Vector2(360, ALTO_FICHA)
	fondo.color = Color(0.05, 0.025, 0.01, 0.5)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placa.add_child(fondo)
	ArteRun.imagen(fondo, Arte.gambit(id), Rect2(8, 12, 48, 60), "Emblema")
	_rotulo(fondo, tr(def.nombre).to_upper(), Rect2(69, 4, 282, 26), 18, color)
	ArteCombate.texto_en(fondo, "ANULADO POR EL VIDENTE" if anulado else def.descripcion, Rect2(69, 29, 284, 52), 14, Ui.CREMA)
	if anulado:
		fondo.modulate = Color(0.65, 0.65, 0.65)


func _rotulo(padre: Control, texto: String, caja: Rect2, tam: int, color: Color) -> Label:
	var l := ArteRun.rotulo(padre, texto, caja, tam, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func cerrar() -> void:
	_edad = maxf(_edad, _dura - SALE)


func _process(delta: float) -> void:
	if not get_tree().get_nodes_in_group(Guia.GRUPO).is_empty():
		return
	_edad += delta
	_placa.modulate.a = minf(clampf(_edad / ENTRA, 0.0, 1.0), clampf((_dura - _edad) / SALE, 0.0, 1.0))
	if _edad >= _dura:
		set_process(false)
		cerrado.emit()
		queue_free()
