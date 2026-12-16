class_name VistaJefe
extends Control

# =========================================================
#  LLEGA EL JEFE: su presentacion, en su sala, justo antes de pelear. El rey
#  cae de golpe en su pedestal; a su lado, lo primero, su pasiva (la regla
#  que te puede costar la partida), como se mueve y, debajo, su ejercito:
#  las piezas que mas va a comprar, sus gambits y lo que deja al caer.
#  Suben pavesas del color de la sala y el boton de luchar late en rojo.
#
#  La primera vez que se ve suena su cortinilla (Encrucijada).
# =========================================================

const TRONO := Rect2(43, 157, 274, 393)
const REGLAS := Rect2(325, 157, 596, 226)
const MOVIMIENTOS := Rect2(929, 157, 178, 226)
const EJERCITO := Rect2(325, 391, 782, 159)
const MARGEN := 24.0
const ALTO_REY := 300.0
const SUELO := 500.0
const PAVESAS := 26
const CAIDA := 70.0
const ROJO := Color("ff3a24")
const BOTON := Vector2(836, 592)
const VINETA := preload("res://src/jefes/shaders/vineta.gdshader")

var enc: Encrucijada
var jefe: Dictionary
var rey: ReyDef
var acento: Color
var _escena: Control                 # lo que tiembla en la entrada
var _retrato: TextureRect
var _resplandor: TextureRect
var _pavesas: Pavesas
var _t: float = 0.0


func _init(p_enc: Encrucijada, run: EstadoRun) -> void:
	enc = p_enc
	jefe = run.opciones()[0]
	rey = Catalogo.rey(String(jefe["rey"]))
	acento = EscenariosJefes.color_nivel(rey.nivel)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_escena = ArteRun.pantalla(EscenariosJefes.sala(rey.id))
	_escena.name = "Sala"
	(_escena.get_node("Fondo") as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_escena)
	var vineta := ColorRect.new()
	vineta.set_anchors_preset(Control.PRESET_FULL_RECT)
	vineta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vineta.material = ShaderMaterial.new()
	(vineta.material as ShaderMaterial).shader = VINETA
	_escena.add_child(vineta)
	_pavesas = Pavesas.new(EscenariosJefes.color(rey.id, "luz"), PAVESAS)
	_escena.add_child(_pavesas)
	_cabecera()
	_trono()
	_reglas()
	_ejercito()
	_pie()


func _cabecera() -> void:
	PanelJefe.amenaza(_escena, rey, Rect2(60, 18, 170, 42))
	var sala := ArteCombate.texto_en(_escena, EscenariosJefes.nombre(rey.id), Rect2(244, 26, 420, 26), 18, EscenariosJefes.color(rey.id, "luz"))
	sala.name = "NombreSala"
	ArteCombate.texto_en(_escena, rey.nombre, Rect2(60, 60, 800, 54), 40, Ui.CREMA).name = "Titulo"
	var terreno: String = String(jefe.get("terreno", Terreno.LLANURA))
	var campo := ArteCombate.texto_en(_escena, "%s  ·  %s  ·  %s" % [Terreno.nombre(terreno),
		Forma.texto(String(jefe.get("forma", Forma.CUADRADO)), int(jefe.get("lado", 8)), true),
		tr("JUEGA EN %s") % tr(VistaCamino.NOMBRE_DIFICULTAD[int(jefe["dificultad"])])], Rect2(62, 118, 900, 22), 15, VistaCamino.VERDE_CAMPO)
	campo.name = "Campo"
	campo.tooltip_text = Ui.nota(tr(Terreno.texto(terreno)))
	campo.mouse_filter = Control.MOUSE_FILTER_PASS


func _trono() -> void:
	PanelJefe.crear(_escena, TRONO, "Trono", EscenariosJefes.color(rey.id, "luz"))
	var pies := Vector2(TRONO.get_center().x, SUELO)
	_retrato = PanelJefe.retrato(_escena, rey.id, pies, ALTO_REY)
	PanelJefe.raya(_escena, Rect2(pies.x - 110, SUELO - 4, 220, 22), acento)
	ArteCombate.texto_en(_escena, PanelJefe.oro(rey), Rect2(TRONO.position.x + MARGEN, SUELO + 16, TRONO.size.x - MARGEN * 2, 24), 14, PanelJefe.SUAVE, true)


func _reglas() -> void:
	PanelJefe.crear(_escena, REGLAS, "Reglas")
	var x: float = REGLAS.position.x + MARGEN
	var ancho: float = REGLAS.size.x - MARGEN * 2
	ArteCombate.texto_en(_escena, "Pasiva", Rect2(x, 174, ancho, 24), 18, acento)
	ArteCombate.texto_en(_escena, rey.pasiva_txt, Rect2(x, 200, ancho, 64), 18, Ui.CREMA).name = "Pasiva"
	PanelJefe.raya(_escena, Rect2(x, 264, ancho, 12), acento)
	ArteCombate.texto_en(_escena, "Movimiento", Rect2(x, 280, ancho, 24), 18, acento)
	ArteCombate.texto_en(_escena, rey.movimiento_txt, Rect2(x, 306, ancho, 60), 17, PanelJefe.SUAVE).name = "Movimiento"
	PanelJefe.crear(_escena, MOVIMIENTOS, "PanelMovimientos")
	PanelJefe.movimientos(_escena, rey, Rect2(MOVIMIENTOS.position + Vector2(10, 22), MOVIMIENTOS.size - Vector2(20, 40)))


func _ejercito() -> void:
	PanelJefe.crear(_escena, EJERCITO, "Ejercito")
	var piezas: Array[Control] = []
	for p: String in jefe["favoritas"]:
		var d := ArteRun.dibujo("pieza", p, 64)
		d.tooltip_text = Ui.nota(tr(Catalogo.pieza(p).nombre).to_upper() + "\n" + tr(Catalogo.pieza(p).descripcion))
		piezas.append(d)
	_bloque("Piezas favoritas", 20, piezas)
	var gambits: Array[Control] = []
	for g: String in jefe["gambits"]:
		var def: GambitDef = Catalogo.gambit(g)
		gambits.append(ArteRun.icono(Arte.gambit(g), Vector2(48, 60), "%s\n%s" % [TranslationServer.translate(def.nombre).to_upper(), tr(def.descripcion)]))
	_bloque("Gambits", 320, gambits)
	var suyo := ArteRun.icono(Encrucijada.textura_rey(rey.id, Bando.BLANCAS), Vector2(44, 64), tr("SU REY"))
	var medallas := Ui.medallas(int((jefe["recompensa"] as Dictionary).get("medallas", 0)), 26)
	medallas.alignment = BoxContainer.ALIGNMENT_CENTER
	_bloque("Recompensa", 546, [suyo, medallas] as Array[Control])


func _bloque(titulo: String, x: float, dibujos: Array[Control]) -> void:
	ArteCombate.texto_en(_escena, titulo, Rect2(EJERCITO.position + Vector2(x, 18), Vector2(230, 22)), 16, acento)
	var fila := HBoxContainer.new()
	fila.name = "Fila" + titulo.get_slice(" ", 0)
	fila.add_theme_constant_override("separation", 8)
	fila.position = EJERCITO.position + Vector2(x, 54)
	fila.size = Vector2(230, 70)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for d: Control in dibujos:
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fila.add_child(d)
	_escena.add_child(fila)


func _pie() -> void:
	_resplandor = TextureRect.new()
	_resplandor.texture = AtrezoJefe.halo()
	_resplandor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_resplandor.size = Vector2(460, 120)
	_resplandor.position = BOTON - _resplandor.size / 2.0
	_resplandor.modulate = ROJO
	_resplandor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_resplandor)
	ArteRun.boton(self, "MENÚ", enc.ir_al_menu, "Menu", Vector2(134, BOTON.y), 150)
	enc.boton_abandonar(self, Vector2(356, BOTON.y))
	ArteRun.boton(self, "LUCHAR CONTRA EL JEFE", enc.luchar.bind(0), "Luchar", BOTON, 300)


# ------------------------------------------------------------ la entrada

func _process(delta: float) -> void:
	_t += delta
	_resplandor.modulate.a = 0.5 + 0.28 * sin(_t * 3.2)
	_retrato.scale = Vector2.ONE * (1.0 + 0.008 * sin(_t * 1.1))


# El rey cae en su pedestal, con un fogonazo, y la sala tiembla.
func entrar() -> void:
	_escena.modulate.a = 0.0
	_retrato.modulate.a = 0.0
	var destino: float = _retrato.position.y
	_retrato.position.y = destino - CAIDA
	var tw := create_tween().set_parallel()
	tw.tween_property(_escena, "modulate:a", 1.0, 0.18)
	tw.tween_property(_retrato, "modulate:a", 1.0, 0.18).set_delay(0.1)
	tw.tween_property(_retrato, "position:y", destino, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.1)
	tw.chain().tween_callback(_golpe)


func _golpe() -> void:
	_retrato.modulate = Color(4, 4, 4)
	create_tween().tween_property(_retrato, "modulate", Color.WHITE, 0.28)
	var tw := create_tween()
	for i: int in 7:
		var f: float = 9.0 * (1.0 - i / 7.0)
		tw.tween_property(_escena, "position", Vector2(randf_range(-f, f), randf_range(-f, f)), 0.043)
	tw.tween_property(_escena, "position", Vector2.ZERO, 0.05)


# Cuadraditos del color de la sala que suben despacio.
class Pavesas extends Control:
	var _color: Color
	var _lista: Array[Dictionary] = []
	var _t: float = 0.0

	func _init(color: Color, cuantas: int) -> void:
		_color = color
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i: int in cuantas:
			_lista.append({"p": Vector2(randf_range(40, 1112), randf_range(0, 640)), "v": randf_range(8, 26),
				"lado": float(2 + i % 3), "a": randf_range(0.15, 0.55)})

	func _process(delta: float) -> void:
		_t += delta
		for i: int in _lista.size():
			var p: Vector2 = _lista[i]["p"] + Vector2(sin(_t * 0.8 + i) * 6.0, -float(_lista[i]["v"])) * delta
			_lista[i]["p"] = Vector2(randf_range(40, 1112), 640 + randf_range(0, 60)) if p.y < -8.0 else p
		queue_redraw()

	func _draw() -> void:
		for d: Dictionary in _lista:
			draw_rect(Rect2(d["p"], Vector2.ONE * float(d["lado"])), Color(_color, d["a"]))
