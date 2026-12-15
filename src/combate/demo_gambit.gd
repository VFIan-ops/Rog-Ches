class_name DemoGambit
extends Control

# =========================================================
#  EL EJEMPLO DE UN GAMBIT, en la ficha: un tablerito de 5x5 donde se ve lo
#  que hace, en bucle. Tus piezas abajo (marfil), las del rival arriba.
#
#  Cada gambit tiene su guion en DEMOS: las piezas de salida y los pasos.
#  Un paso es [accion, ...]:
#     ["reloj", n]                el reloj de arena de los periodicos, con n
#     ["mover", desde, hasta]     si en 'hasta' hay pieza, la come
#     ["quitar", [casillas], tono]  revientan y se van
#     ["marcar", [casillas], tono]  la casilla se tine (hielo, veneno...)
#     ["brillo", [casillas], tono]  la casilla destella
#     ["texto", casilla, texto, tono]  un letrero que sube y se apaga
#     ["monedas", [casillas]]     un "+1" de oro en cada una
#     ["moneda", "CARA"]          la moneda de Alea, que gira
#     ["meteoro", casilla]        cae, revienta y deja el crater
#     ["barajar"]                 las piezas del rival cambian de sitio
#     ["disfraz", si]             las tuyas se ven como otras (Hypnosis)
#     ["cambiar", casilla, tipo]  la pieza sube a otra
#     ["espera", segundos]
#  Al acabar vuelve a empezar. Solo corre mientras se ve.
# =========================================================

const N := 5
const MARCO := 4.0
const CASILLA := 21.0
const PASO := 22.0
const CLARA := Color("e6c992")
const OSCURA := Color("c9a56f")
const JUNTAS := Color("2e2115")
const TONOS := {
	"oro": Color("ffd166"), "verde": Color("7ddc5a"), "rojo": Color("ff5a4e"),
	"azul": Color("9bd8ff"), "morado": Color("c58bff"), "crema": Color("f4ead2"),
	"hielo": Color(0.6, 0.85, 1.0, 0.55), "veneno": Color(0.5, 0.83, 0.29, 0.55),
	"sangre": Color(0.85, 0.15, 0.15, 0.5), "sacro": Color(1.0, 0.85, 0.35, 0.5),
	"crater": Color(0.12, 0.07, 0.05, 0.9), "oscura": Color(0.25, 0.08, 0.3, 0.75),
}
const DISFRACES: Array[String] = ["alfil", "torre", "caballo", "reina"]
const DURA := {
	"reloj": 0.7, "mover": 0.55, "quitar": 0.5, "marcar": 0.6, "brillo": 0.5,
	"texto": 0.9, "monedas": 0.8, "moneda": 1.0, "meteoro": 0.9, "barajar": 0.9,
	"disfraz": 1.0, "cambiar": 0.6,
}
const B := "b"
const R := "n"

const DEMOS := {
	"alea": {
		"piezas": [["rey", B, 2, 4], ["caballo", B, 1, 4], ["rey", R, 2, 0], ["peon", R, 4, 1]],
		"pasos": [["moneda", "CARA"], ["texto", [2, 2], "+1 MOVIMIENTO", "verde"],
			["mover", [1, 4], [2, 2]], ["mover", [2, 2], [4, 1]], ["espera", 0.5],
			["moneda", "CRUZ"], ["texto", [2, 2], "-5 ORO", "rojo"]],
	},
	"candidum": {
		"piezas": [["rey", B, 2, 4], ["torre", B, 0, 4], ["alfil", B, 1, 3], ["caballo", B, 4, 3],
			["rey", R, 2, 0], ["peon", R, 1, 1], ["peon", R, 3, 1]],
		"pasos": [["texto", [2, 2], "FIN DEL TURNO", "crema"], ["brillo", [[2, 4], [0, 4], [1, 3]], "oro"],
			["monedas", [[2, 4], [0, 4], [1, 3]]], ["texto", [2, 2], "+3 ORO", "oro"]],
	},
	"nigrum": {
		"piezas": [["rey", B, 1, 4], ["torre", B, 3, 4], ["alfil", B, 0, 3], ["caballo", B, 4, 4],
			["rey", R, 2, 0], ["peon", R, 1, 1], ["peon", R, 3, 1]],
		"pasos": [["texto", [2, 2], "FIN DEL TURNO", "crema"], ["brillo", [[1, 4], [3, 4], [0, 3]], "oro"],
			["monedas", [[1, 4], [3, 4], [0, 3]]], ["texto", [2, 2], "+3 ORO", "oro"]],
	},
	"exitum": {
		"piezas": [["caballo", B, 2, 2], ["rey", B, 2, 4], ["rey", R, 4, 0], ["torre", R, 2, 0],
			["peon", R, 1, 1], ["peon", R, 3, 2]],
		"pasos": [["mover", [2, 0], [2, 2]], ["texto", [2, 2], "¡EXITUM!", "rojo"],
			["quitar", [[2, 2], [1, 1], [3, 2]], "rojo"]],
	},
	"fulgur": {
		"piezas": [["alfil", B, 0, 4], ["rey", B, 4, 4], ["rey", R, 0, 0], ["peon", R, 2, 2], ["caballo", R, 4, 0]],
		"pasos": [["mover", [0, 4], [2, 2]], ["brillo", [[2, 2]], "azul"], ["texto", [2, 2], "+1 MOVIMIENTO", "verde"],
			["mover", [2, 2], [4, 0]]],
	},
	"gelu": {
		"piezas": [["rey", B, 2, 4], ["torre", B, 0, 4], ["rey", R, 2, 0], ["alfil", R, 1, 1],
			["caballo", R, 3, 1], ["peon", R, 4, 2]],
		"pasos": [["reloj", 2], ["reloj", 1], ["marcar", [[1, 1], [3, 1], [0, 2], [4, 2]], "hielo"],
			["texto", [2, 2], "¡CONGELADAS!", "azul"]],
	},
	"hypnosis": {
		"piezas": [["rey", B, 2, 4], ["peon", B, 1, 3], ["peon", B, 3, 3], ["caballo", B, 0, 4],
			["rey", R, 2, 0], ["torre", R, 0, 0], ["peon", R, 2, 1]],
		"pasos": [["disfraz", true], ["texto", [2, 2], "EL RIVAL VE OTRAS PIEZAS", "morado"],
			["espera", 0.8], ["disfraz", false]],
	},
	"instabilis": {
		"piezas": [["rey", B, 4, 4], ["peon", B, 2, 3], ["caballo", B, 0, 4], ["rey", R, 0, 0], ["torre", R, 2, 0]],
		"pasos": [["mover", [2, 0], [2, 3]], ["quitar", [[2, 3]], "morado"], ["texto", [2, 2], "¡SE DESHACE!", "morado"]],
	},
	"mercenarius": {
		"piezas": [["caballo", B, 1, 4], ["rey", B, 3, 4], ["rey", R, 2, 0], ["alfil", R, 2, 2]],
		"pasos": [["mover", [1, 4], [2, 2]], ["texto", [2, 2], "+20 ORO", "oro"]],
	},
	"meteor": {
		"piezas": [["rey", B, 2, 4], ["torre", B, 0, 3], ["rey", R, 1, 0], ["caballo", R, 3, 1]],
		"pasos": [["reloj", 2], ["reloj", 1], ["meteoro", [3, 1]], ["texto", [2, 2], "¡METEORITO!", "rojo"]],
	},
	"rex_moritur": {
		"piezas": [["rey", B, 2, 3], ["peon", B, 0, 4], ["caballo", B, 4, 4], ["reina", R, 2, 0], ["rey", R, 4, 0]],
		"pasos": [["mover", [2, 0], [2, 3]], ["texto", [2, 2], "TU REY CAE", "rojo"],
			["cambiar", [0, 4], "caballo"], ["cambiar", [4, 4], "torre"], ["texto", [2, 2], "+1 NIVEL Y +1 MOVIMIENTO", "oro"]],
	},
	"sacro": {
		"piezas": [["alfil", B, 0, 4], ["rey", B, 4, 4], ["rey", R, 0, 0], ["peon", R, 2, 2], ["caballo", R, 3, 0]],
		"pasos": [["mover", [0, 4], [2, 2]], ["marcar", [[2, 2]], "sacro"], ["texto", [2, 1], "VETADA AL RIVAL", "oro"]],
	},
	"sanguis": {
		"piezas": [["torre", B, 2, 4], ["rey", B, 4, 4], ["rey", R, 0, 0], ["peon", R, 2, 2],
			["caballo", R, 1, 1], ["alfil", R, 3, 2]],
		"pasos": [["mover", [2, 4], [2, 2]], ["marcar", [[1, 1], [3, 2]], "sangre"], ["texto", [2, 2], "¡SANGRAN!", "rojo"]],
	},
	"tabula_possesum": {
		"piezas": [["rey", B, 2, 4], ["alfil", B, 1, 3], ["rey", R, 2, 0], ["torre", R, 3, 1], ["peon", R, 1, 1]],
		"pasos": [["reloj", 2], ["reloj", 1], ["marcar", [[3, 1]], "oscura"], ["quitar", [[3, 1]], "morado"],
			["texto", [2, 2], "EL TABLERO DEVORA", "morado"]],
	},
	"tandem_conatus": {
		"piezas": [["rey", B, 2, 4], ["torre", B, 0, 3], ["caballo", B, 4, 4], ["rey", R, 2, 0],
			["peon", R, 1, 1], ["peon", R, 3, 1], ["alfil", R, 4, 0]],
		"pasos": [["texto", [2, 2], "3 PIEZAS: 2 MOVIMIENTOS", "verde"], ["mover", [0, 3], [0, 1]],
			["mover", [4, 4], [3, 2]]],
	},
	"toxicum": {
		"piezas": [["rey", B, 2, 4], ["torre", B, 0, 4], ["rey", R, 2, 0], ["caballo", R, 1, 1],
			["peon", R, 3, 1], ["alfil", R, 4, 2]],
		"pasos": [["reloj", 2], ["reloj", 1], ["marcar", [[1, 1], [3, 1], [4, 2], [0, 2], [2, 2], [3, 3]], "veneno"],
			["texto", [2, 2], "¡ENVENENADAS!", "verde"]],
	},
	"turbatio": {
		"piezas": [["rey", B, 2, 4], ["torre", B, 0, 4], ["caballo", B, 3, 3], ["rey", R, 2, 0],
			["alfil", R, 0, 1], ["caballo", R, 4, 1], ["peon", R, 2, 2]],
		"pasos": [["reloj", 2], ["reloj", 1], ["barajar"], ["texto", [2, 2], "¡BARAJADAS!", "morado"]],
	},
	"vidua": {
		"piezas": [["caballo", B, 2, 2], ["rey", B, 2, 4], ["rey", R, 0, 0], ["alfil", R, 4, 0]],
		"pasos": [["mover", [4, 0], [2, 2]], ["texto", [2, 3], "+15 ORO", "oro"]],
	},
	"vindicta": {
		"piezas": [["alfil", B, 2, 3], ["caballo", B, 1, 4], ["torre", B, 4, 4], ["rey", B, 3, 4],
			["rey", R, 0, 0], ["torre", R, 2, 0], ["peon", R, 4, 1]],
		"pasos": [["mover", [2, 0], [2, 3]], ["texto", [2, 2], "VINDICTA: +1 MOVIMIENTO", "verde"],
			["mover", [1, 4], [2, 2]], ["mover", [4, 4], [4, 1]]],
	},
	"vulnus": {
		"piezas": [["rey", B, 2, 4], ["torre", B, 0, 4], ["rey", R, 4, 0], ["caballo", R, 2, 1]],
		"pasos": [["marcar", [[2, 1]], "sangre"], ["brillo", [[2, 1]], "verde"], ["texto", [2, 2], "CURA", "verde"],
			["texto", [2, 2], "NO SE CURA", "rojo"]],
	},
}

var id: String = ""
var _piezas: Dictionary = {}     # Vector2i -> Sprite2D
var _marcas: Dictionary = {}     # Vector2i -> Color
var _reloj: int = 0
var _guion: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_empezar()
		else:
			_parar())


static func tiene(gambit: String) -> bool:
	return DEMOS.has(gambit)


# Cambia de gambit sin esperar a dejar de verse.
func poner(gambit: String) -> void:
	id = gambit
	_empezar()


func _parar() -> void:
	if _guion != null and _guion.is_valid():
		_guion.kill()
	_guion = null


# Vuelve a la salida y pone en marcha los pasos.
func _empezar() -> void:
	_parar()
	for s: Node in get_children():
		s.queue_free()
	_piezas.clear()
	_marcas.clear()
	_reloj = 0
	queue_redraw()
	if not DEMOS.has(id) or not is_inside_tree():
		return
	var demo: Dictionary = DEMOS[id]
	for p: Array in demo["piezas"]:
		_poner_pieza(Vector2i(p[2], p[3]), String(p[0]), Bando.BLANCAS if p[1] == B else Bando.NEGRAS)
	_guion = create_tween()
	_guion.tween_interval(0.6)
	for paso: Array in demo["pasos"]:
		_guion.tween_callback(_hacer.bind(paso))
		_guion.tween_interval(float(paso[1]) if paso[0] == "espera" else float(DURA[paso[0]]))
	_guion.tween_interval(1.2)
	_guion.tween_callback(func() -> void: _empezar.call_deferred())


# ------------------------------------------------------------ dibujo

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), JUNTAS)
	for x: int in N:
		for y: int in N:
			var c := Vector2i(x, y)
			var r := _rect(c)
			draw_rect(r, CLARA if (x + y) % 2 == 0 else OSCURA)
			if _marcas.has(c):
				draw_rect(r, _marcas[c])
	if _reloj > 0:
		_dibujar_reloj()


func _dibujar_reloj() -> void:
	var r := Rect2(size.x - 34, 3, 30, 13)
	draw_rect(r.grow(1.0), Color("4f1d0a"))
	draw_rect(r, Color("160700"))
	var tinta: Color = TONOS["oro"] if _reloj <= 1 else Color("ffefc1")
	var c := Vector2(r.position.x + 7.0, r.get_center().y)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-3, -4), c + Vector2(3, -4), c]), tinta)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-3, 4), c + Vector2(3, 4), c]), tinta)
	var f: Font = ArteCombate.FUENTE
	draw_string(f, Vector2(r.position.x + 17, c.y + f.get_ascent(11) / 2.0 - 0.5), str(_reloj), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, tinta)


func _rect(c: Vector2i) -> Rect2:
	return Rect2(Vector2(MARCO, MARCO) + Vector2(c) * PASO, Vector2(CASILLA, CASILLA))


func _centro(c: Vector2i) -> Vector2:
	return _rect(c).get_center()


# El sprite se apoya en el fondo de su casilla.
func _sitio(c: Vector2i) -> Vector2:
	return _rect(c).position + Vector2(CASILLA / 2.0, CASILLA - 1.0)


func _poner_pieza(c: Vector2i, tipo: String, bando: String) -> void:
	var s := Sprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.set_meta("tipo", tipo)
	s.set_meta("bando", bando)
	_vestir(s, tipo, bando)
	s.position = _sitio(c)
	add_child(s)
	_piezas[c] = s


func _vestir(s: Sprite2D, tipo: String, bando: String) -> void:
	var tex: Texture2D = TableroVista.textura_de(Pieza.new(tipo, bando))
	s.texture = tex
	if tex == null:
		return
	var visto: Rect2 = TableroVista.parte_visible(tex)
	s.region_enabled = true
	s.region_rect = visto
	s.centered = true
	var k: float = minf((CASILLA - 2.0) / visto.size.y, (CASILLA - 2.0) / visto.size.x)
	s.scale = Vector2.ONE * k
	s.offset = Vector2(0, -visto.size.y / 2.0)


# ------------------------------------------------------------ pasos

func _hacer(paso: Array) -> void:
	match String(paso[0]):
		"reloj":
			_reloj = int(paso[1])
			queue_redraw()
		"mover":
			_mover(_casilla(paso[1]), _casilla(paso[2]))
		"quitar":
			for c: Vector2i in _casillas(paso[1]):
				_quitar(c, TONOS[paso[2]])
		"marcar":
			for c: Vector2i in _casillas(paso[1]):
				_marcas[c] = TONOS[paso[2]]
				Fx.destello(self, _rect(c), Color(TONOS[paso[2]], 0.9), 0.4)
			queue_redraw()
		"brillo":
			for c: Vector2i in _casillas(paso[1]):
				Fx.destello(self, _rect(c), Color(TONOS[paso[2]], 0.8), 0.45)
		"texto":
			_letrero(_centro(_casilla(paso[1])), tr(String(paso[2])), TONOS[paso[3]])
		"monedas":
			for c: Vector2i in _casillas(paso[1]):
				_letrero(_centro(c) - Vector2(0, 6), "+1", TONOS["oro"], 10)
		"moneda":
			_moneda(tr(String(paso[1])))
		"meteoro":
			_meteoro(_casilla(paso[1]))
		"barajar":
			_barajar()
		"disfraz":
			_disfrazar(bool(paso[1]))
		"cambiar":
			var s: Sprite2D = _piezas.get(_casilla(paso[1]), null)
			if s != null:
				_vestir(s, String(paso[2]), String(s.get_meta("bando")))
				Fx.anillo(self, _centro(_casilla(paso[1])), TONOS["oro"], 14.0, 2.0, 0.4)


func _casilla(v: Variant) -> Vector2i:
	var a: Array = v
	return Vector2i(int(a[0]), int(a[1]))


func _casillas(v: Variant) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for a: Variant in v:
		out.append(_casilla(a))
	return out


func _mover(desde: Vector2i, hasta: Vector2i) -> void:
	var s: Sprite2D = _piezas.get(desde, null)
	if s == null:
		return
	_piezas.erase(desde)
	var comida: Sprite2D = _piezas.get(hasta, null)
	_piezas[hasta] = s
	move_child(s, -1)
	var tw := s.create_tween()
	tw.tween_property(s, "position", _sitio(hasta), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if comida != null:
		tw.tween_callback(func() -> void:
			Fx.estallido(self, _centro(hasta), TONOS["crema"], 8, 60.0)
			comida.queue_free())


func _quitar(c: Vector2i, color: Color) -> void:
	var s: Sprite2D = _piezas.get(c, null)
	_piezas.erase(c)
	Fx.estallido(self, _centro(c), color, 10, 70.0)
	if s != null:
		var tw := s.create_tween()
		tw.tween_property(s, "modulate", Color(color, 0.0), 0.35)
		tw.tween_callback(s.queue_free)


func _letrero(centro: Vector2, texto: String, color: Color, tam: int = 11) -> void:
	var l: Label = ArteCombate.rotulo(texto, tam, color, 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
	var ancho: float = 30.0 if tam < 11 else size.x - 8.0
	l.size = Vector2(ancho, 32)
	l.position = (Vector2(centro.x - ancho / 2.0 if tam < 11 else 4.0, centro.y - 16.0)).round()
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 8.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.tween_callback(l.queue_free)


# La moneda de Alea: un disco de oro que gira y ensena su cara.
func _moneda(cara: String) -> void:
	var disco := Panel.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("d9a640")
	estilo.border_color = Color("fff0b3")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(14)
	disco.add_theme_stylebox_override("panel", estilo)
	disco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disco.size = Vector2(28, 28)
	disco.position = size / 2.0 - disco.size / 2.0
	disco.pivot_offset = disco.size / 2.0
	add_child(disco)
	var tw := disco.create_tween()
	for i: int in 3:
		tw.tween_property(disco, "scale:x", 0.1, 0.08)
		tw.tween_property(disco, "scale:x", 1.0, 0.08)
	tw.tween_callback(func() -> void: _letrero(size / 2.0 + Vector2(0, 22), cara, TONOS["oro"]))
	tw.tween_interval(0.25)
	tw.tween_property(disco, "modulate:a", 0.0, 0.2)
	tw.tween_callback(disco.queue_free)


func _meteoro(c: Vector2i) -> void:
	var bola := ColorRect.new()
	bola.color = Color("ff8a3d")
	bola.size = Vector2(7, 7)
	bola.position = _centro(c) + Vector2(18, -60)
	add_child(bola)
	var tw := bola.create_tween()
	tw.tween_property(bola, "position", _centro(c) - bola.size / 2.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		bola.queue_free()
		_quitar(c, Color("ff8a3d"))
		Fx.anillo(self, _centro(c), Color("ff8a3d"), 16.0, 2.0, 0.4)
		_marcas[c] = TONOS["crater"]
		queue_redraw())


# Las piezas del rival (menos el rey) se dan el sitio unas a otras, con un
# destello morado en cada una.
func _barajar() -> void:
	var sitios: Array[Vector2i] = []
	for c: Vector2i in _piezas:
		var s: Sprite2D = _piezas[c]
		if s.get_meta("bando") == Bando.NEGRAS and s.get_meta("tipo") != "rey":
			sitios.append(c)
	if sitios.size() < 2:
		return
	var sprites: Array[Sprite2D] = []
	for c: Vector2i in sitios:
		sprites.append(_piezas[c])
	for i: int in sitios.size():
		var s: Sprite2D = sprites[i]
		var a: Vector2i = sitios[(i + 1) % sitios.size()]
		_piezas[a] = s
		Fx.anillo(self, _centro(sitios[i]), TONOS["morado"], 12.0, 2.0, 0.35)
		var tw := s.create_tween()
		tw.tween_property(s, "modulate:a", 0.0, 0.15)
		tw.tween_callback(func() -> void: s.position = _sitio(a))
		tw.tween_property(s, "modulate:a", 1.0, 0.2)


func _disfrazar(puesto: bool) -> void:
	var i: int = 0
	for c: Vector2i in _piezas:
		var s: Sprite2D = _piezas[c]
		if s.get_meta("bando") != Bando.BLANCAS or s.get_meta("tipo") == "rey":
			continue
		var tipo: String = DISFRACES[i % DISFRACES.size()] if puesto else String(s.get_meta("tipo"))
		_vestir(s, tipo, Bando.BLANCAS)
		s.modulate = Color(1.0, 0.8, 1.2) if puesto else Color.WHITE
		Fx.anillo(self, _centro(c), TONOS["morado"], 12.0, 2.0, 0.35)
		i += 1
