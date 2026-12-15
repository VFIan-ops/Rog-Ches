class_name EstadosVista
extends Node2D

# =========================================================
#  LO QUE LE PASA A CADA PIEZA, CON SU CUENTA ATRAS. Encima de las piezas
#  del tablero (TableroVista), en la esquina de abajo a la derecha de cada
#  una, una placa por estado con su icono y los turnos que le quedan,
#  apiladas hacia arriba:
#     veneno      frasco verde        sangrado   gota roja
#     hielo       copo azul           maldicion  ojo morado
#     bomba       bomba naranja
#  Cuando el numero baja, la placa se ilumina. En el ultimo turno del veneno
#  y del sangrado sale una calavera roja: muere al pasar la ronda.
#  Ademas, el veneno tine la pieza de verde y le pone un charco con
#  burbujas; el sangrado la tine de rojo y le caen gotas; el hielo echa
#  destellos (la losa y la pieza helada, HieloVista). Al ganar un estado
#  salpica.
#  Lo que tapa la niebla no se ensena.
# =========================================================

const FONDO := Color("18141c")
const SOMBRA := Color("07070c")
const CREMA := Color("fff4db")
const ROJO := Color("ff5a4a")
const C_SANGRE := Color("c62842")
const C_VENENO := Color("85cb41")
const TINTE := {"veneno": Color(0.74, 1.0, 0.66), "sangrado": Color(1.0, 0.72, 0.72)}
const ESTILO := {
	"veneno": Color("7be05a"), "sangrado": Color("f36672"), "hielo": Color("8fdcff"),
	"maldicion": Color("c77dff"), "bomba": Color("ffa25a"),
}
const ALTO := 12.0
const ANCHO := 24.0
const LETRA := 10

var vista: TableroVista
var _t: float = 0.0
var _goteo: float = 0.0
var _antes: Dictionary = {}    # Pieza -> {estado: turnos}
var _pop: Dictionary = {}      # Pieza -> {estado: 0..1}
var _gotas: Array = []         # [pos, vel, vida, tam, sangre]
var _tenidas: Dictionary = {}  # Sprite2D -> true


# Otra partida: se olvida lo que habia.
func reiniciar() -> void:
	_t = 0.0
	_antes.clear()
	_pop.clear()
	_gotas.clear()
	_tenidas.clear()


# Los estados de una pieza, en el orden en que se apilan: [[id, turnos]].
static func de(p: Pieza) -> Array:
	var out: Array = []
	if p.veneno > 0:
		out.append(["sangrado" if p.sangra else "veneno", p.veneno])
	if p.congelada > 0:
		out.append(["hielo", p.congelada])
	if p.maldita > 0:
		out.append(["maldicion", p.maldita])
	if p.bomba > 0:
		out.append(["bomba", p.bomba])
	return out


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	_t += delta
	var t: TableroEstado = vista.combate.tablero
	var ahora: Dictionary = {}
	var tenidas: Dictionary = {}
	_goteo -= delta
	var gotear: bool = _goteo <= 0.0
	if gotear:
		_goteo = randf_range(0.35, 0.7)
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for c: Vector2i in t.casillas_de(b):
			var p: Pieza = t.pieza_en(c)
			var lista: Array = de(p)
			if lista.is_empty() or vista.oculta(c):
				continue
			var estados: Dictionary = {}
			for e: Array in lista:
				estados[e[0]] = e[1]
			ahora[p] = estados
			_mirar_cambios(p, c, estados)
			var base: Vector2 = vista.origen(c) + Vector2(TableroVista.LADO / 2.0, TableroVista.LADO / 2.0)
			for id: String in ["veneno", "sangrado"]:
				if estados.has(id):
					var s: Sprite2D = vista.sprite_en(c)
					if s != null:
						s.self_modulate = TINTE[id]
						tenidas[s] = true
					if gotear:
						_gota(base, id == "sangrado")
	# las que ya no estan envenenadas vuelven a su color
	for s: Variant in _tenidas:
		if is_instance_valid(s) and not tenidas.has(s):
			(s as Sprite2D).self_modulate = Color.WHITE
	_tenidas = tenidas
	_antes = ahora
	for p: Variant in _pop.keys():
		if not ahora.has(p):
			_pop.erase(p)
			continue
		for id: String in (_pop[p] as Dictionary).keys():
			_pop[p][id] = maxf(0.0, float(_pop[p][id]) - delta * 2.4)
	for g: Array in _gotas:
		g[0] += g[1] * delta
		g[2] -= delta
	_gotas = _gotas.filter(func(g: Array) -> bool: return float(g[2]) > 0.0)
	queue_redraw()


# Un estado nuevo salpica; un numero que baja hace saltar su placa.
func _mirar_cambios(p: Pieza, c: Vector2i, estados: Dictionary) -> void:
	var previo: Dictionary = _antes.get(p, {})
	if not _pop.has(p):
		_pop[p] = {}
	var centro: Vector2 = vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0
	for id: String in estados:
		if not previo.has(id):
			if _t > 0.2:   # lo que ya estaba al montar no salpica
				_salpicar(centro, id)
			_pop[p][id] = 1.0
		elif int(previo[id]) != int(estados[id]):
			_pop[p][id] = 1.0


func _salpicar(centro: Vector2, id: String) -> void:
	match id:
		"sangrado":
			for i: int in 10:
				var ang: float = randf_range(-PI * 0.9, -PI * 0.1)
				_gotas.append([centro + Vector2(0, -8), Vector2.from_angle(ang) * randf_range(40, 90) + Vector2(0, 30), 0.6, randf_range(2.0, 3.5), true])
			Fx.anillo(vista.capa_fx, centro, C_SANGRE, 30.0, 3.0, 0.45)
		"veneno":
			for i: int in 8:
				_gotas.append([centro + Vector2(randf_range(-12, 12), 14), Vector2(randf_range(-10, 10), randf_range(-50, -30)), 0.7, randf_range(2.0, 3.0), false])
			Fx.anillo(vista.capa_fx, centro, C_VENENO, 30.0, 3.0, 0.45)
		"hielo":
			pass   # la escarcha de la casilla ya lo dice (HieloVista)
		_:
			Fx.anillo(vista.capa_fx, centro, ESTILO[id], 28.0, 3.0, 0.4)


# Gotas de sangre que caen despacio; burbujas que suben del charco.
func _gota(base: Vector2, sangre: bool) -> void:
	if sangre:
		_gotas.append([base + Vector2(randf_range(-10, 10), -4), Vector2(0, randf_range(16, 26)), 0.9, randf_range(2.0, 3.0), true])
	else:
		_gotas.append([base + Vector2(randf_range(-12, 12), 18), Vector2(randf_range(-4, 4), randf_range(-26, -16)), 1.0, randf_range(2.0, 3.0), false])


# ------------------------------------------------------------ dibujo

func _draw() -> void:
	if vista == null or vista.combate == null:
		return
	var t: TableroEstado = vista.combate.tablero
	for p: Variant in _antes:
		var c: Vector2i = t.casilla_de(p)
		if c == Vector2i(-1, -1):
			continue
		var estados: Dictionary = _antes[p]
		var centro: Vector2 = vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0
		if estados.has("veneno"):
			_charco(centro)
		if estados.has("hielo"):
			_escarcha(centro)
	for g: Array in _gotas:
		_particula(Vector2(g[0]).round(), roundf(float(g[3])), bool(g[4]), minf(1.0, float(g[2]) * 3.0))
	for p: Variant in _antes:
		var c2: Vector2i = t.casilla_de(p)
		if c2 == Vector2i(-1, -1):
			continue
		var esquina: Vector2 = vista.origen(c2) + Vector2(TableroVista.LADO - 2.0, TableroVista.LADO - 2.0)
		var i: int = 0
		for e: Array in de(p):
			_placa(String(e[0]), int(e[1]), esquina - Vector2(0, i * (ALTO + 2.0)), float((_pop.get(p, {}) as Dictionary).get(e[0], 0.0)))
			i += 1


func _charco(centro: Vector2) -> void:
	var base: float = centro.y + 23.0
	var latido: float = 0.5 + 0.5 * sin(_t * 3.2)
	for i: int in 5:
		var ancho: float = roundf(60.0 * (0.46 - 0.065 * absf(i - 2.0)))
		var origen := Vector2(roundf(centro.x - ancho * 0.5 + (i - 2)), base + (i - 3))
		draw_rect(Rect2(origen, Vector2(ancho, 1)), Color("253316", 0.88))
		draw_rect(Rect2(origen + Vector2(2, 0), Vector2(ancho - 4, 1)), Color(C_VENENO, 0.28 + 0.18 * latido))


func _escarcha(centro: Vector2) -> void:
	for i: int in 4:
		var fase: float = fposmod(_t * 0.8 + i * 0.29, 1.0)
		var lado: float = -1.0 if i % 2 == 0 else 1.0
		var pos: Vector2 = (centro + Vector2(lado * (15.0 + i), lerpf(14.0, -13.0, fase))).round()
		var luz: float = sin(fase * PI)
		var tono := Color("a6e5ff", luz * luz * 0.8)
		draw_rect(Rect2(pos - Vector2(1, 0), Vector2(3, 1)), tono)
		draw_rect(Rect2(pos - Vector2(0, 1), Vector2(1, 3)), tono)


func _particula(centro: Vector2, tam: float, sangre: bool, alfa: float) -> void:
	var origen: Vector2 = (centro - Vector2.ONE * tam * 0.5).round()
	if sangre:
		draw_rect(Rect2(origen + Vector2(0, 1), Vector2(tam, tam + 1)), Color("360d1a", alfa))
		draw_rect(Rect2(origen + Vector2(1, 0), Vector2(tam - 1, tam + 1)), Color(C_SANGRE, alfa))
	else:
		draw_rect(Rect2(origen, Vector2(tam, tam)), Color("263927", alfa))
		draw_rect(Rect2(origen + Vector2(1, 0), Vector2(tam - 2, 1)), Color(C_VENENO, alfa))
		draw_rect(Rect2(origen + Vector2(0, 1), Vector2(1, 1)), Color("d9f58c", alfa))


# La placa: bisel del color del estado, el icono a la izquierda y los
# turnos a la derecha. 'esquina' es la de abajo a la derecha.
func _placa(id: String, n: int, esquina: Vector2, pop: float) -> void:
	var ultimo: bool = (id == "veneno" or id == "sangrado") and n <= 1
	var col: Color = ROJO if ultimo else ESTILO.get(id, Color.WHITE)
	var brillo: float = maxf(pop, (0.5 + 0.5 * sin(_t * 7.0)) * 0.55 if ultimo else 0.0)
	var texto: String = str(maxi(0, n))
	var fuente: Font = TableroVista.FUENTE
	var medida: Vector2 = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA)
	var icono: float = roundf(ALTO * 0.94)
	var w: float = maxf(ANCHO, ceilf(icono + medida.x + 4.0))
	var r := Rect2(esquina - Vector2(w, ALTO), Vector2(w, ALTO))
	_bisel(r.grow(1.0).grow_side(SIDE_BOTTOM, 1.0), Color(SOMBRA, 0.9))
	_bisel(r, col.darkened(0.34).lerp(CREMA, brillo * 0.56))
	draw_rect(r.grow(-1.0), FONDO.lerp(col, brillo * 0.18))
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(icono, ALTO - 2.0)), FONDO.lerp(col, 0.23 + brillo * 0.2))
	var c: Vector2 = (r.position + Vector2(1.0 + icono * 0.5, ALTO * 0.5)).round()
	var tinta: Color = col.lerp(CREMA, brillo * 0.38)
	if ultimo:
		_calavera(c, ALTO * 0.74, tinta)
	else:
		_icono(id, c, ALTO * 0.7, tinta)
	var x: float = r.position.x + icono + 1.0 + (w - icono - 2.0 - medida.x) * 0.5
	var y: float = r.position.y + (ALTO - medida.y) * 0.5 + fuente.get_ascent(LETRA)
	draw_string(fuente, Vector2(x, y).round(), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, tinta if ultimo else CREMA)


func _bisel(r: Rect2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		r.position + Vector2(1, 0), Vector2(r.end.x - 1, r.position.y),
		Vector2(r.end.x, r.position.y + 1), r.end - Vector2(0, 1),
		r.end - Vector2(1, 0), Vector2(r.position.x + 1, r.end.y),
		Vector2(r.position.x, r.end.y - 1), r.position + Vector2(0, 1),
	]), color)


func _icono(id: String, c: Vector2, s: float, col: Color) -> void:
	var hueco := Color(FONDO, col.a)
	match id:
		"veneno":
			# frasco de cuello estrecho
			draw_rect(Rect2(c + Vector2(-s * 0.28, -s * 0.46), Vector2(s * 0.56, s * 0.18)), col)
			draw_rect(Rect2(c + Vector2(-s * 0.16, -s * 0.28), Vector2(s * 0.32, s * 0.28)), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.16, -s * 0.06),
				c + Vector2(s * 0.16, -s * 0.06), c + Vector2(s * 0.41, s * 0.19),
				c + Vector2(s * 0.32, s * 0.48), c + Vector2(-s * 0.32, s * 0.48),
				c + Vector2(-s * 0.41, s * 0.19)]), col)
		"sangrado":
			# gota: punta arriba y panza redonda
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.62), c + Vector2(s * 0.30, -s * 0.05),
				c + Vector2(0, s * 0.10), c + Vector2(-s * 0.30, -s * 0.05)]), col)
			draw_circle(c + Vector2(0, s * 0.14), s * 0.34, col)
		"hielo":
			# copo: cruz y aspa
			var g: float = maxf(1.0, s * 0.16)
			draw_rect(Rect2(c + Vector2(-g * 0.5, -s * 0.55), Vector2(g, s * 1.1)), col)
			draw_rect(Rect2(c + Vector2(-s * 0.55, -g * 0.5), Vector2(s * 1.1, g)), col)
			draw_line(c + Vector2(-s * 0.4, -s * 0.4), c + Vector2(s * 0.4, s * 0.4), col, g)
			draw_line(c + Vector2(-s * 0.4, s * 0.4), c + Vector2(s * 0.4, -s * 0.4), col, g)
		"maldicion":
			# ojo: almendra y pupila
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, 0), c + Vector2(0, -s * 0.35),
				c + Vector2(s * 0.6, 0), c + Vector2(0, s * 0.35)]), col)
			draw_rect(Rect2(c - Vector2(s * 0.16, s * 0.16), Vector2(s * 0.32, s * 0.32)), hueco)
		"bomba":
			# bola con mecha
			draw_circle(c + Vector2(-s * 0.08, s * 0.12), s * 0.42, col)
			draw_line(c + Vector2(s * 0.18, -s * 0.2), c + Vector2(s * 0.42, -s * 0.5), col, maxf(1.0, s * 0.14))
		_:
			draw_rect(Rect2(c - Vector2(s * 0.3, s * 0.3), Vector2(s * 0.6, s * 0.6)), col)


func _calavera(c: Vector2, s: float, col: Color) -> void:
	draw_rect(Rect2(c + Vector2(-s * 0.45, -s * 0.5), Vector2(s * 0.9, s * 0.62)), col)
	draw_rect(Rect2(c + Vector2(-s * 0.28, s * 0.12), Vector2(s * 0.56, s * 0.3)), col)
	var hueco := Color(FONDO, col.a)
	draw_rect(Rect2(c + Vector2(-s * 0.3, -s * 0.28), Vector2(s * 0.22, s * 0.22)), hueco)
	draw_rect(Rect2(c + Vector2(s * 0.08, -s * 0.28), Vector2(s * 0.22, s * 0.22)), hueco)
