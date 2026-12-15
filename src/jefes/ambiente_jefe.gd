class_name AmbienteJefe
extends Node2D

# =========================================================
#  LA SALA DEL JEFE EN EL COMBATE: la mesa, el marco del tablero, las
#  casillas, las placas y la vitrina cogen los colores de su escenario
#  (EscenariosJefes); los gambits de cada bando van sobre un tapete de su
#  tela, el marco lleva sus cantoneras y junto a sus gambits esta su objeto
#  (AtrezoJefe), que se mueve cuando el rey hace lo suyo.
#
#  Va debajo del marco y del tablero, encima de la mesa.
# =========================================================

enum Acabado { MESA, MARCO, PLACA, VITRINA }

const SHADER := preload("res://src/jefes/shaders/acabado_jefe.gdshader")
const TAPETES: Array[Rect2] = [Rect2(24, 215, 91, 358), Rect2(682, 80, 114, 494)]
const LADO_CANTONERA := 44.0
const DENTRO_CANTONERA := 13.0
const ESPERA_CORONA := 0.6

var id: String
var escena: CombateEscena
var atrezo: AtrezoJefe
var _acabados: Dictionary = {}


func _init(p_id: String, p_escena: CombateEscena) -> void:
	id = p_id
	escena = p_escena
	name = "AmbienteJefe"


func _ready() -> void:
	(escena.get_node("Fondo") as TextureRect).material = _acabado(Acabado.MESA)
	escena.marco.material = _acabado(Acabado.MARCO)
	escena.tablero.tex_clara = EscenariosJefes.casilla(TableroVista.TEX_CLARA, EscenariosJefes.color(id, "clara"))
	escena.tablero.tex_oscura = EscenariosJefes.casilla(TableroVista.TEX_OSCURA, EscenariosJefes.color(id, "oscura"))
	_vestir(escena.hud)
	atrezo = _objeto()
	if atrezo != null:
		atrezo.name = "Atrezo"
		add_child(atrezo)
		atrezo.montar(self, EscenariosJefes.objeto(id))


# El Verdugo y el Caballero no llevan: en su sitio va el medidor de su pasiva
# (MedidorPasiva).
func _objeto() -> AtrezoJefe:
	match id:
		"alquimista":
			return AlambiqueAlquimista.new()
		"avaro":
			return CofreAvaro.new()
		"baluarte":
			return EscudoBaluarte.new()
		"emperador":
			return EscarchaEmperador.new()
		"enjambre":
			return AranasEnjambre.new()
		"fortaleza":
			return TornoFortaleza.new()
		"heresiarca":
			return TomoHeresiarca.new()
		"horda":
			return HogueraHorda.new()
		"jinete":
			return MapaJinete.new()
		"monarca":
			return CoronaMonarca.new()
		"nigromante":
			return LapidaNigromante.new()
		"vidente":
			return PlanisferioVidente.new()
	return null


# Con cada partida nueva: el combate es otro y el marco puede haber cambiado
# de tamano.
func escuchar(combate: Combate) -> void:
	_poner_cantoneras()
	if atrezo == null:
		return
	combate.rey_actua.connect(func(bando: String, casilla: Vector2i) -> void:
		if bando == Bando.NEGRAS:
			atrezo.saltar(casilla))
	if id == "monarca":
		get_tree().create_timer(ESPERA_CORONA, false).timeout.connect(atrezo.saltar)


# ------------------------------------------------------------ lo que miran los objetos

func centro_de(casilla: Vector2i) -> Vector2:
	return escena.centro_casilla(casilla)


func casilla_rey() -> Vector2i:
	return escena.combate.tablero.rey_de(Bando.NEGRAS)


func caja_marco() -> Rect2:
	return Rect2(escena.marco.position, escena.marco.size)


func hay_torre_en_guardia() -> bool:
	var t: TableroEstado = escena.combate.tablero
	for c: Vector2i in t.casillas_de(Bando.NEGRAS):
		var p: Pieza = t.pieza_en(c)
		if p.protegida and (p.tipo in Reyes.TORRES or p.tipo == "caballo_torre"):
			return true
	return false


# ------------------------------------------------------------ los colores

func _acabado(modo: Acabado) -> ShaderMaterial:
	if not _acabados.has(modo):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("modo", modo)
		m.set_shader_parameter("luz_sala", EscenariosJefes.color(id, "luz"))
		for que: String in ["madera", "metal", "tela"]:
			m.set_shader_parameter(que, EscenariosJefes.color(id, que))
		_acabados[modo] = m
	return _acabados[modo]


# Las placas oscuras de doble filo (barra, ficha, inventario, PASAR TURNO),
# la vitrina y la bolsa de la tienda. Lo que llevan dentro no cambia.
func _vestir(nodo: Node) -> void:
	for n: Node in nodo.get_children():
		if n is TextureRect and (n as TextureRect).texture == PanelTienda.VITRINA:
			(n as TextureRect).material = _acabado(Acabado.VITRINA)
		elif n is Panel and _es_placa((n as Panel).get_theme_stylebox("panel")):
			(n as Panel).material = _acabado(Acabado.PLACA)
		elif n is Button and _es_placa((n as Button).get_theme_stylebox("normal")):
			(n as Button).material = _acabado(Acabado.PLACA)
		_vestir(n)


func _es_placa(estilo: StyleBox) -> bool:
	return estilo is StyleBoxTexture and (estilo as StyleBoxTexture).texture == ArteCombate.PLACA


# ------------------------------------------------------------ el marco y los tapetes

func _poner_cantoneras() -> void:
	for n: Node in escena.marco.get_children():
		n.queue_free()
	var tex: Texture2D = EscenariosJefes.cantonera(id)
	var tam: Vector2 = escena.marco.size
	for i: int in 4:
		var derecha: bool = i % 2 == 1
		var abajo: bool = i >= 2
		var s := Sprite2D.new()
		s.name = "Cantonera%d" % i
		s.texture = tex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.flip_h = derecha
		s.flip_v = abajo
		s.scale = Vector2.ONE * LADO_CANTONERA / tex.get_width()
		s.position = Vector2(tam.x - DENTRO_CANTONERA if derecha else DENTRO_CANTONERA,
			tam.y - DENTRO_CANTONERA if abajo else DENTRO_CANTONERA)
		escena.marco.add_child(s)


func _draw() -> void:
	for caja: Rect2 in TAPETES:
		_tapete(caja)


func _tapete(caja: Rect2) -> void:
	var tela: Color = EscenariosJefes.color(id, "tela")
	var metal: Color = EscenariosJefes.color(id, "metal")
	var centro: Vector2 = caja.get_center()
	var medio: float = caja.size.x * 0.5
	var a: Vector2 = caja.position
	var b: Vector2 = caja.end
	var borde := PackedVector2Array([
		Vector2(a.x + 8, a.y), Vector2(b.x - 8, a.y), Vector2(b.x, a.y + 8), Vector2(b.x, b.y - 20),
		Vector2(centro.x + medio * 0.48, b.y - 12), Vector2(centro.x, b.y), Vector2(centro.x - medio * 0.48, b.y - 12),
		Vector2(a.x, b.y - 20), Vector2(a.x, a.y + 8)])
	draw_colored_polygon(Transform2D(0.0, Vector2(3, 5)) * borde, Color(0.025, 0.014, 0.011, 0.7))
	draw_colored_polygon(borde, Color(tela, 0.77))
	var costura := PackedVector2Array()
	for p: Vector2 in borde:
		costura.append(centro + (p - centro) * Vector2(0.91, 0.97))
	costura.append(costura[0])
	draw_polyline(costura, Color(metal, 0.44), 1.0)
	for lado: int in [-1, 1]:
		var x: float = centro.x + lado * (medio - 10.0)
		draw_line(Vector2(x, a.y + 15), Vector2(x, b.y - 26), Color(metal, 0.18), 1.0)
		for i: int in 5:
			var y: float = b.y - 37.0 - i * 7.0
			draw_line(Vector2(x - 2, y + 2), Vector2(x + 2, y - 2), Color(metal, 0.38), 1.0)
