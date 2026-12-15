class_name VistaCamino
extends Control

# =========================================================
#  ELIGE TU CAMINO: los rivales que se ofrecen, sobre el mapa.
#
#  Arriba el titulo, el jefe que espera y cuanto falta (al pulsarlo, su
#  FichaJefe), y tus medallas. En el mapa, una ficha por rival, unidas por
#  un camino a tu rey, abajo. Cada parada muestra el campo con los dos
#  puntos de salida, el nombre, la amenaza, la dificultad y el premio.
#  Al pasar el raton salen las reglas del terreno, las favoritas y los
#  gambits. Cuando toca el jefe sale VistaJefe.
#  Se pulsa una ficha y CONFIRMAR. Si cerraste a mitad de un combate, en vez
#  de las fichas sale ese combate para volver a jugarlo.
# =========================================================

const FICHA := Vector2(228, 252)
const Y_FICHAS := 207.0
const SEPARACION := 300.0
const BASE := Vector2(576, 490)      # donde esta tu rey, abajo del mapa
const PLACA_JEFE := Rect2(408, 122, 336, 58)
const VERDE_CAMPO := Color("a8d672")
const NOMBRE_DIFICULTAD := {
	IARival.Dificultad.FACIL: "FÁCIL", IARival.Dificultad.NORMAL: "NORMAL", IARival.Dificultad.DIFICIL: "DIFÍCIL",
}

var enc: Encrucijada
var run: EstadoRun
var elegido: int = -1
var _encima: int = -1
var _camino: Camino
var _fichas: Array[Button] = []
var _confirmar: Button


func _init(p_enc: Encrucijada, p_run: EstadoRun) -> void:
	enc = p_enc
	run = p_run
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(ArteRun.pantalla(ArteRun.FONDO_VITRINA))
	ArteRun.imagen(self, ArteRun.MAPA, ArteRun.PANO_VITRINA, "Mapa")
	ArteRun.titulo(self, tr("ELIGE TU CAMINO"), _paso())
	_cartel_jefe()
	ArteRun.medallas(self)
	if not run.rival.is_empty():
		_combate_a_medias()
	else:
		_montar_fichas()
	_pie()


# Debajo del titulo: lo que falta para el jefe o, justo despues de vencer a
# uno, lo que te ha dado.
func _paso() -> String:
	if Encrucijada.jefe_vencido(run) != "":
		return Encrucijada.jefe_vencido(run)
	return tr("COMBATE %d DE %d ANTES DEL JEFE") % [run.combates + 1, run.combates_por_jefe()]


# El jefe que espera, en una placa en medio de la banda de arriba.
func _cartel_jefe() -> void:
	var jefe: ReyDef = Catalogo.rey(run.jefe)
	var falta: int = run.combates_por_jefe() - run.combates
	var linea: String = tr("TE ESPERA AHORA") if falta <= 0 else (tr("TE ESPERA TRAS 1 COMBATE") if falta == 1 else tr("TE ESPERA TRAS %d COMBATES") % falta)
	var c := ArteRun.cartel(self, "%s %s\n%s" % [tr("JEFE %d:") % run.nivel_jefe, tr(jefe.nombre).to_upper(), linea], PLACA_JEFE, 17, Ui.ORO)
	c.name = "Jefe"
	c.z_index = 1
	c.tooltip_text = Ui.nota(tr(jefe.pasiva_txt))
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.mouse_entered.connect(func() -> void:
		c.modulate = Ui.BRILLO
		Sonido.efecto("encima", "", 0.35))
	c.mouse_exited.connect(func() -> void: c.modulate = Color.WHITE)
	c.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			FichaJefe.abrir(self, run.jefe))


func _montar_fichas() -> void:
	var ops: Array = run.opciones()
	var fila := Control.new()
	fila.name = "Rivales"
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camino = Camino.new()
	add_child(_camino)
	add_child(fila)
	for i: int in ops.size():
		var cx: float = BASE.x + (i - (ops.size() - 1) / 2.0) * SEPARACION
		var f := _ficha(ops[i], i)
		f.position = Vector2(roundf(cx - FICHA.x / 2.0), Y_FICHAS)
		fila.add_child(f)
		_fichas.append(f)
		_camino.paradas.append(f.get_rect())
	# tu rey, al pie del camino
	var base := PanelContainer.new()
	base.add_theme_stylebox_override("panel", ArteCombate.placa(46))
	base.size = Vector2(46, 46)
	base.position = BASE - Vector2(23, 10)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var rey := ArteRun.imagen(self, Encrucijada.textura_rey(run.rey, Bando.BLANCAS), Rect2(BASE - Vector2(16, 4), Vector2(32, 34)), "TuRey")
	rey.tooltip_text = Ui.nota(tr(Catalogo.rey(run.rey).nombre).to_upper())
	rey.mouse_filter = Control.MOUSE_FILTER_PASS
	_camino.jugador = BASE - Vector2(0, 10)
	_camino.jefe = Vector2(PLACA_JEFE.get_center().x, PLACA_JEFE.end.y)


# La ficha de un rival: es un boton entero.
func _ficha(r: Dictionary, i: int) -> Button:
	var b := Button.new()
	b.name = "Ficha%d" % i
	b.custom_minimum_size = FICHA
	b.size = FICHA
	b.focus_mode = Control.FOCUS_ALL
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.pressed.connect(elegir.bind(i))
	b.mouse_entered.connect(_marcar_encima.bind(i))
	b.mouse_exited.connect(_marcar_encima.bind(-1))
	b.focus_entered.connect(_marcar_encima.bind(i))
	b.focus_exited.connect(_marcar_encima.bind(-1))
	b.draw.connect(_dibujar_ficha.bind(b, i))

	var mapa := MiniCampo.new(r)
	mapa.name = "MiniCampo"
	mapa.position = Vector2((FICHA.x - MiniCampo.LADO) / 2.0, 13)
	b.add_child(mapa)
	ArteRun.rotulo(b, tr(String(r["nombre"])), Rect2(10, 128, 208, 21), 17, Ui.ORO, true)
	_calaveras(b, int(r["amenaza"]))

	var dificultad: String = tr("JUEGA EN %s") % tr(NOMBRE_DIFICULTAD[int(r["dificultad"])])
	ArteRun.rotulo(b, dificultad, Rect2(10, 172, 208, 17), 13, Ui.CREMA)
	var forma: String = String(r.get("forma", Forma.CUADRADO))
	var lado: int = int(r.get("lado", 8))
	var terreno: String = String(r.get("terreno", Terreno.LLANURA))
	var campo: String = "%s · %s" % [Terreno.nombre(terreno), Forma.texto(forma, lado, true)]
	ArteRun.rotulo(b, campo, Rect2(10, 193, 208, 18), 12, VERDE_CAMPO, true).name = "Terreno"

	var recompensa: String = Encrucijada.describir_premio(r.get("recompensa", {}))
	# En la placa el premio va en una linea. Su texto completo queda en el tooltip.
	var premio: String = recompensa.replace("\n", " · ")
	ArteRun.rotulo(b, premio, Rect2(10, 222, 208, 20), 11, Ui.CREMA, true)
	var nota: Array[String] = [campo, tr(Terreno.texto(terreno)), "", dificultad]
	for tipo: String in r["favoritas"]:
		var pieza: PiezaDef = Catalogo.pieza(tipo)
		if pieza != null:
			nota.append(tr(pieza.nombre))
	for id: String in r["gambits"]:
		var gambit: GambitDef = Catalogo.gambit(id)
		if gambit != null:
			nota.append("%s: %s" % [gambit.nombre, tr(gambit.descripcion)])
	if (r["gambits"] as Array).is_empty():
		nota.append(tr("SIN GAMBITS"))
	nota.append(recompensa)
	b.tooltip_text = Ui.nota("\n".join(nota))
	return b


func _calaveras(padre: Control, n: int) -> void:
	var x0: float = FICHA.x / 2.0 - n * 9.0
	for k: int in n:
		var c := ArteRun.imagen(padre, ArteRun.CALAVERA, Rect2(x0 + k * 18, 150, 16, 17))
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _dibujar_ficha(boton: Button, i: int) -> void:
	var borde := Color("d5ad76")
	if i == elegido:
		borde = Color("ffd16e")
	elif i == _encima:
		borde = Color("f2d6a8")
	var caja := Rect2(Vector2.ZERO, FICHA)
	boton.draw_colored_polygon(_bisel(Rect2(Vector2(0, 4), FICHA).grow(2), 8), Color(0.08, 0.05, 0.03, 0.85))
	boton.draw_colored_polygon(_bisel(caja, 8), borde.darkened(0.55))
	boton.draw_colored_polygon(_bisel(caja.grow(-1), 7), borde)
	boton.draw_colored_polygon(_bisel(caja.grow(-3), 6), Color("190f0c"))
	boton.draw_colored_polygon(_bisel(caja.grow(-5), 5), Color("332218"))
	var expositor := Rect2(10, 9, FICHA.x - 20, 118)
	boton.draw_colored_polygon(_bisel(expositor, 5), Color("2a1b13"))
	boton.draw_line(Vector2(18, 127), Vector2(FICHA.x - 18, 127), Color("7a5331"))
	for x: float in [18.0, FICHA.x - 18.0]:
		for y: float in [17.0, 120.0]:
			boton.draw_rect(Rect2(x - 1, y - 1, 3, 3), Color("65452d"))
			boton.draw_rect(Rect2(x - 1, y - 1, 1, 1), borde.darkened(0.2))
	boton.draw_colored_polygon(_bisel(Rect2(9, FICHA.y - 30, FICHA.x - 18, 21), 3), Color("231811"))
	if i == elegido or i == _encima:
		for x: float in [16.0, FICHA.x - 16.0]:
			boton.draw_colored_polygon(_bisel(Rect2(x - 3, 132, 6, 6), 3), borde)


static func _bisel(caja: Rect2, corte: float) -> PackedVector2Array:
	var a: Vector2 = caja.position
	var b: Vector2 = caja.end
	return PackedVector2Array([
		a + Vector2(corte, 0), Vector2(b.x - corte, a.y),
		Vector2(b.x, a.y + corte), b - Vector2(0, corte),
		b - Vector2(corte, 0), Vector2(a.x + corte, b.y),
		Vector2(a.x, b.y - corte), a + Vector2(0, corte),
	])


func _marcar_encima(i: int) -> void:
	_encima = i
	_refrescar_rutas()


func _refrescar_rutas() -> void:
	for ficha: Button in _fichas:
		ficha.queue_redraw()
	_camino.elegido = elegido
	_camino.encima = _encima
	_camino.queue_redraw()

func elegir(i: int) -> void:
	elegido = i
	_refrescar_rutas()
	if _confirmar != null:
		_confirmar.disabled = false


# Lo dejaste a mitad de un combate, o antes de empezarlo.
func _combate_a_medias() -> void:
	var nota: String = "AÚN NO HA EMPEZADO" if run.partida.is_empty() else "SIGUE DONDE LO DEJASTE"
	var c := ArteRun.cartel(self, tr("TIENES UN COMBATE A MEDIAS CONTRA %s") % tr(String(run.rival["nombre"])).to_upper() + "\n" + tr(nota), Rect2(296, 250, 560, 90), 20)
	c.name = "AMedias"
	ArteRun.boton(self, "VOLVER AL COMBATE", enc.volver_al_combate, "VolverCombate", Vector2(576, 390), 280)


func _pie() -> void:
	var y: float = ArteRun.PIE_VITRINA
	ArteRun.boton(self, "MENÚ", enc.ir_al_menu, "Menu", Vector2(150, y), 150)
	enc.boton_abandonar(self, Vector2(372, y))
	if run.rival.is_empty():
		_confirmar = ArteRun.boton(self, "CONFIRMAR", func() -> void: enc.luchar(elegido), "Luchar", Vector2(700, y), 260)
		_confirmar.disabled = elegido < 0
	# la tienda de medallas se abre al vencer a un jefe
	if not run.ultimo.is_empty() and String(run.ultimo["jefe"]) != "":
		ArteRun.boton(self, "TIENDA DE MEDALLAS", enc.abrir_tienda, "Tienda", Vector2(966, y), 240)


# Las rutas van desde tu rey hasta los rivales y de ahi al jefe.
class Camino extends Control:
	const TINTA := Color("6b4828")
	const ORO := Color("ffd16e")
	const LUZ := Color("e6c187")

	var paradas: Array[Rect2] = []
	var jugador: Vector2
	var jefe: Vector2
	var elegido: int = -1
	var encima: int = -1

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var orden: Array[int] = []
		for i: int in paradas.size():
			if i != elegido and i != encima:
				orden.append(i)
		if encima >= 0 and encima != elegido:
			orden.append(encima)
		if elegido >= 0:
			orden.append(elegido)
		for i: int in orden:
			var p: Rect2 = paradas[i]
			var color: Color = ORO if i == elegido else (LUZ if i == encima else TINTA)
			var ancho: float = 4.0 if i == elegido else 3.0
			var fin := Vector2(p.get_center().x, p.end.y)
			var mitad: float = (jugador.y + fin.y) / 2.0
			var control_a := Vector2(jugador.x, mitad)
			var control_b := Vector2(fin.x, mitad)
			var trazo := PackedVector2Array()
			for k: int in 23:
				trazo.append(jugador.bezier_interpolate(control_a, control_b, fin, k / 22.0))
			draw_polyline(trazo, Color("402617"), ancho + 2.0, true)
			draw_polyline(trazo, color, ancho, true)
			var arriba := Vector2(p.get_center().x, p.position.y)
			var entrada: Vector2 = jefe + Vector2((i - (paradas.size() - 1) / 2.0) * 40.0, 0)
			draw_dashed_line(arriba, entrada, Color("402617"), 4.0, 7.0, true, true)
			draw_dashed_line(arriba, entrada, color, 2.0, 7.0, true, true)

# El campo del rival en pequeno: casillas, huecos, terreno, la zona del
# volcan y la niebla (velada, para que se vea lo de debajo).
class MiniCampo extends Control:
	const LADO := 110.0
	const CLARA := Color("e9c58a")
	const OSCURA := Color("7d4d29")

	var _t: TableroEstado

	func _init(rival: Dictionary) -> void:
		_t = Montajes.campo(rival)
		size = Vector2(LADO, LADO)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var celda: float = floorf(LADO / maxf(_t.ancho, _t.alto))
		var base := ((Vector2(LADO, LADO) - Vector2(_t.ancho, _t.alto) * celda) / 2.0).round()
		var marco := Rect2(base, Vector2(_t.ancho, _t.alto) * celda)
		draw_rect(marco.grow(4), Color("a27648"))
		draw_rect(marco.grow(3), Color("18100d"))
		var campo: Dictionary = ArteCampo.casillas(_t)
		var parejas: Dictionary = ArteCampo.parejas(_t)
		for y: int in _t.alto:
			for x: int in _t.ancho:
				var c := Vector2i(x, y)
				var r := Rect2(base + Vector2(x, y) * celda, Vector2(celda, celda))
				if not _t.dentro(c):
					draw_rect(r, Color("2a1c17"))
					continue
				draw_rect(r, CLARA if (x + y) % 2 == 0 else OSCURA)
				if campo.has(c):
					ArteCampo.pintar(self, r, campo[c], c, ArteCampo.orillas(campo, c), int(parejas.get(c, 0)))
				elif Terreno.en_volcan(_t, c):
					ArteCampo.pintar(self, r, "volcan", c)
				if _t.niebla.has(c):
					draw_rect(r, Color(ArteCampo.NIEBLA, 0.7))

		var rey_blanco: Vector2i = _t.rey_de(Bando.BLANCAS)
		var visibles: Dictionary = Terreno.visibles(_t, Bando.BLANCAS)
		for bando: String in [Bando.BLANCAS, Bando.NEGRAS]:
			var casilla: Vector2i = rey_blanco if bando == Bando.BLANCAS else _t.rey_de(bando)
			if not _t.dentro(casilla) or (bando == Bando.NEGRAS and _t.niebla.has(casilla) and not visibles.has(casilla)):
				continue
			var centro: Vector2 = base + (Vector2(casilla) + Vector2(0.5, 0.5)) * celda
			var blanco: bool = bando == Bando.BLANCAS
			draw_circle(centro, celda * 0.34, Color("fff6e0") if blanco else Color("161214"))
			draw_arc(centro, celda * 0.34, 0.0, TAU, 16, Color("2a1a10") if blanco else Color("fff2d6"), 1.0, true)
