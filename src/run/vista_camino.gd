class_name VistaCamino
extends Control

# =========================================================
#  ELIGE TU CAMINO: los rivales que se ofrecen, sobre el mapa.
#
#  Arriba el titulo, el jefe que espera y cuanto falta, y tus medallas. En
#  el mapa, una ficha por rival (3, o el jefe solo cuando le toca), unidas
#  por un camino a tu rey, abajo. Cada ficha: su rey (a su izquierda el mapa
#  de su campo y a su derecha la medida del tablero), nombre, amenaza (en
#  calaveras), como juega, su terreno, sus piezas favoritas, sus gambits y
#  el premio.
#  Se pulsa una ficha y CONFIRMAR. Si cerraste a mitad de un combate, en vez
#  de las fichas sale ese combate para volver a jugarlo.
# =========================================================

const FICHA := Vector2(220, 302)
const Y_FICHAS := 146.0
const SEPARACION := 300.0
const BASE := Vector2(576, 488)      # donde esta tu rey, abajo del mapa
const VERDE_CAMPO := Color("a8d672")
const NOMBRE_DIFICULTAD := {
	IARival.Dificultad.FACIL: "FÁCIL", IARival.Dificultad.NORMAL: "NORMAL", IARival.Dificultad.DIFICIL: "DIFÍCIL",
}

var enc: Encrucijada
var run: EstadoRun
var elegido: int = -1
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
	if _jefe_vencido() != "":
		return _jefe_vencido()
	if run.toca_jefe():
		return tr("¡TOCA EL JEFE!")
	return tr("COMBATE %d DE %d ANTES DEL JEFE") % [run.combates + 1, run.combates_por_jefe()]


# El jefe que espera, en una placa en medio de la banda de arriba.
func _cartel_jefe() -> void:
	var jefe: ReyDef = Catalogo.rey(run.jefe)
	var falta: int = run.combates_por_jefe() - run.combates
	var linea: String = tr("TE ESPERA AHORA") if falta <= 0 else (tr("TE ESPERA TRAS 1 COMBATE") if falta == 1 else tr("TE ESPERA TRAS %d COMBATES") % falta)
	var c := ArteRun.cartel(self, "%s %s\n%s" % [tr("JEFE %d:") % run.nivel_jefe, tr(jefe.nombre).to_upper(), linea], Rect2(560, 36, 380, 58), 17, Ui.ORO)
	c.name = "Jefe"
	c.tooltip_text = tr(jefe.pasiva_txt)
	c.mouse_filter = Control.MOUSE_FILTER_PASS


func _montar_fichas() -> void:
	var ops: Array = run.opciones()
	var fila := Control.new()
	fila.name = "Rivales"
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var camino := Camino.new()
	add_child(camino)
	add_child(fila)
	for i: int in ops.size():
		var cx: float = BASE.x + (i - (ops.size() - 1) / 2.0) * SEPARACION
		var f := _ficha(ops[i], i)
		f.position = Vector2(roundf(cx - FICHA.x / 2.0), Y_FICHAS)
		fila.add_child(f)
		_fichas.append(f)
		camino.desde.append(Vector2(cx, Y_FICHAS + FICHA.y - 6))
	# tu rey, al pie del camino
	var base := PanelContainer.new()
	base.add_theme_stylebox_override("panel", ArteCombate.placa(46))
	base.size = Vector2(46, 46)
	base.position = BASE - Vector2(23, 10)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var rey := ArteRun.imagen(self, Encrucijada.textura_rey(run.rey, Bando.BLANCAS), Rect2(BASE - Vector2(16, 4), Vector2(32, 34)), "TuRey")
	rey.tooltip_text = tr(Catalogo.rey(run.rey).nombre).to_upper()
	rey.mouse_filter = Control.MOUSE_FILTER_PASS
	camino.hasta = BASE + Vector2(0, -10)
	if ops.size() == 1:
		elegir(0)


# La ficha de un rival: es un boton entero.
func _ficha(r: Dictionary, i: int) -> Button:
	var jefe: bool = bool(r["es_jefe"])
	var b := Button.new()
	b.name = "Ficha%d" % i
	b.custom_minimum_size = FICHA
	b.size = FICHA
	b.focus_mode = Control.FOCUS_NONE
	for estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.pressed.connect(elegir.bind(i))
	b.mouse_entered.connect(func() -> void: if elegido != i: b.modulate = Ui.BRILLO)
	b.mouse_exited.connect(func() -> void: if elegido != i: b.modulate = Color.WHITE)
	ArteRun.imagen(b, ArteRun.FICHA_RIVAL, Rect2(Vector2.ZERO, FICHA))
	var rey := ArteRun.imagen(b, Encrucijada.textura_rey(String(r["rey"]), Bando.NEGRAS), Rect2(82, 14, 56, 60))
	rey.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# el campo: el mapa, la medida y el terreno (con su regla al pasar el raton)
	var mapa := MiniCampo.new(r)
	mapa.position = Vector2(24, 20)
	b.add_child(mapa)
	var forma: String = String(r.get("forma", Forma.CUADRADO))
	var lado: int = int(r.get("lado", 8))
	ArteRun.rotulo(b, Forma.texto(Forma.CUADRADO, lado) if forma == "octogono" else Forma.texto(forma, lado), Rect2(140, 20, 48, 48), 15, Ui.CREMA)
	var terreno: String = String(r.get("terreno", Terreno.LLANURA))
	b.tooltip_text = "%s · %s\n%s" % [Terreno.nombre(terreno), Forma.texto(forma, lado, true), tr(Terreno.texto(terreno))]
	ArteRun.rotulo(b, tr(String(r["nombre"])).to_upper(), Rect2(16, 74, 188, 30), 19, ArteRun.ROJO_JEFE if jefe else Ui.ORO, true)
	_calaveras(b, int(r["amenaza"]), jefe)
	ArteRun.rotulo(b, tr("JUEGA EN %s") % tr(NOMBRE_DIFICULTAD[int(r["dificultad"])]), Rect2(16, 124, 188, 16), 13, Ui.CREMA)
	ArteRun.rotulo(b, Terreno.nombre(terreno), Rect2(16, 140, 188, 16), 12, VERDE_CAMPO).name = "Terreno"
	var favoritas: Array[Control] = []
	for p: String in r["favoritas"]:
		favoritas.append(ArteRun.icono(TableroVista.textura_de(Pieza.new(p, Bando.NEGRAS)), Vector2(28, 34), tr(Catalogo.pieza(p).nombre).to_upper()))
	_fila(b, favoritas, 160, 34)
	if (r["gambits"] as Array).is_empty():
		ArteRun.rotulo(b, tr("SIN GAMBITS"), Rect2(16, 198, 188, 26), 13, Color(Ui.CREMA, 0.55))
	else:
		var gambits: Array[Control] = []
		for g: String in r["gambits"]:
			var gd: GambitDef = Catalogo.gambit(g)
			gambits.append(ArteRun.icono(Arte.gambit(g), Vector2(24, 30), "%s\n%s" % [gd.nombre.to_upper(), tr(gd.descripcion)]))
		_fila(b, gambits, 196, 30)
	# el premio, en la madera de abajo
	var premio := ArteRun.rotulo(b, Encrucijada.describir_premio(r.get("recompensa", {})), Rect2(18, 222, 184, 48), 13, Ui.CREMA, true)
	premio.add_theme_constant_override("line_spacing", -8)   # tres lineas caben en la madera
	return b


func _calaveras(padre: Control, n: int, jefe: bool) -> void:
	var x0: float = 110 - n * 12
	for k: int in n:
		var c := ArteRun.imagen(padre, ArteRun.CALAVERA, Rect2(x0 + k * 24, 104, 18, 18))
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if jefe:
			c.modulate = ArteRun.ROJO_JEFE


# Una fila centrada de dibujos pequenos (favoritas o gambits).
func _fila(padre: Control, dibujos: Array[Control], y: float, alto: float) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.position = Vector2(16, y)
	fila.size = Vector2(188, alto)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(fila)
	for d: Control in dibujos:
		fila.add_child(d)


func elegir(i: int) -> void:
	elegido = i
	for k: int in _fichas.size():
		_fichas[k].modulate = Ui.MARCADO if k == i else Color.WHITE
		_fichas[k].position.y = Y_FICHAS - (8 if k == i else 0)
	if _confirmar != null:
		_confirmar.disabled = false


# Cerraste a mitad de un combate: se vuelve a jugar, contra el mismo.
func _combate_a_medias() -> void:
	var c := ArteRun.cartel(self, tr("TIENES UN COMBATE A MEDIAS CONTRA %s") % tr(String(run.rival["nombre"])).to_upper() + "\n" + tr("EMPIEZA DE NUEVO, CONTRA EL MISMO RIVAL"), Rect2(296, 250, 560, 90), 20)
	c.name = "AMedias"
	ArteRun.boton(self, "VOLVER AL COMBATE", enc.volver_al_combate, "VolverCombate", Vector2(576, 390), 280)


func _jefe_vencido() -> String:
	if run.ultimo.is_empty() or String(run.ultimo["jefe"]) == "":
		return ""
	var aviso: String = tr("HAS VENCIDO A %s") % tr(Catalogo.rey(String(run.ultimo["jefe"])).nombre).to_upper()
	if String(run.ultimo["desbloqueado"]) != "":
		aviso += ". " + tr("REY DESBLOQUEADO")
	if int(run.ultimo.get("medallas", 0)) > 0:
		aviso += ". " + Encrucijada.txt_medallas(int(run.ultimo["medallas"]), true)
	return aviso


func _pie() -> void:
	var y: float = ArteRun.PIE_VITRINA
	ArteRun.boton(self, "MENÚ", enc.ir_al_menu, "Menu", Vector2(150, y), 150)
	var aband := ArteRun.boton(self, "¿SEGURO? PULSA OTRA VEZ" if enc.confirmando_abandono else "ABANDONAR RUN", enc.abandonar, "Abandonar", Vector2(372, y), 270)
	if enc.confirmando_abandono:
		aband.add_theme_color_override("font_color", Color(1, 0.5, 0.45))
	if run.rival.is_empty():
		_confirmar = ArteRun.boton(self, "LUCHAR CONTRA EL JEFE" if run.toca_jefe() else "CONFIRMAR", func() -> void: enc.luchar(elegido), "Luchar", Vector2(700, y), 260)
		_confirmar.disabled = elegido < 0
	# la tienda de medallas se abre al vencer a un jefe
	if not run.ultimo.is_empty() and String(run.ultimo["jefe"]) != "":
		ArteRun.boton(self, "TIENDA DE MEDALLAS", enc.abrir_tienda, "Tienda", Vector2(966, y), 240)


# Las lineas de puntos de cada ficha a tu rey.
class Camino extends Control:
	const TINTA := Color(0.33, 0.2, 0.1, 0.85)

	var desde: Array[Vector2] = []
	var hasta: Vector2

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for p: Vector2 in desde:
			var codo := Vector2(p.x, hasta.y - 14)
			draw_dashed_line(p, codo, TINTA, 3.0, 8.0)
			draw_dashed_line(codo, Vector2(hasta.x, codo.y), TINTA, 3.0, 8.0)
		draw_dashed_line(Vector2(hasta.x, hasta.y - 14), hasta, TINTA, 3.0, 8.0)


# El campo del rival en pequeno: casillas, huecos, terreno, la zona del
# volcan y la niebla (velada, para que se vea lo de debajo).
class MiniCampo extends Control:
	const LADO := 52.0
	const CLARA := Color("e7c793")
	const OSCURA := Color("8a5a35")

	var _t: TableroEstado

	func _init(rival: Dictionary) -> void:
		_t = Montajes.campo(rival)
		size = Vector2(LADO, LADO)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var celda: float = floorf(LADO / maxf(_t.ancho, _t.alto))
		var base := ((Vector2(LADO, LADO) - Vector2(_t.ancho, _t.alto) * celda) / 2.0).round()
		var campo: Dictionary = ArteCampo.casillas(_t)
		var parejas: Dictionary = ArteCampo.parejas(_t)
		for y: int in _t.alto:
			for x: int in _t.ancho:
				var c := Vector2i(x, y)
				if not _t.dentro(c):
					continue
				var r := Rect2(base + Vector2(x, y) * celda, Vector2(celda, celda))
				draw_rect(r, CLARA if (x + y) % 2 == 0 else OSCURA)
				if campo.has(c):
					ArteCampo.pintar(self, r, campo[c], c, ArteCampo.orillas(campo, c), int(parejas.get(c, 0)))
				elif Terreno.en_volcan(_t, c):
					ArteCampo.pintar(self, r, "volcan", c)
				if _t.niebla.has(c):
					draw_rect(r, Color(ArteCampo.NIEBLA, 0.7))
