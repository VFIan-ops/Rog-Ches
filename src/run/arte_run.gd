class_name ArteRun
extends RefCounted

# =========================================================
#  EL ARTE DE LAS PANTALLAS DE LA RUN y las piezas con que se montan.
#
#  Todas miden 1152x640 y siguen el mismo esquema: una banda de arriba con
#  el titulo (y las medallas a la derecha), un pano en medio y una banda de
#  abajo con los botones. VITRINA es el fondo del camino y de la tienda de
#  medallas (pano burdeos grande) y PREMIO el de la recompensa y el
#  resumen (pano mas bajo, banda de abajo mas alta). El equipo inicial va
#  sobre el SALON, madera oscura con tallas.
# =========================================================

const FONDO_VITRINA := preload("res://assets/arte/run/fondo_vitrina.webp")
const FONDO_PREMIO := preload("res://assets/arte/run/fondo_premio.webp")
const FONDO_SALON := preload("res://assets/arte/run/fondo_salon.webp")
const MAPA := preload("res://assets/arte/run/mapa.webp")
const FICHA_RIVAL := preload("res://assets/arte/run/ficha_rival.png")
const SOPORTE := preload("res://assets/arte/run/soporte.png")
const EXPOSITOR := preload("res://assets/arte/run/expositor.png")
const MAQUINA := preload("res://assets/arte/run/maquina.png")
const MAQUINA_TIRADA := preload("res://assets/arte/run/maquina_tirada.png")
const CAJA_CERRADA := preload("res://assets/arte/run/caja_cerrada.png")
const CAJA_ABIERTA := preload("res://assets/arte/run/caja_abierta.png")
const COFRE := preload("res://assets/arte/run/cofre.png")
const CALAVERA := preload("res://assets/arte/run/calavera.png")
const ESTRELLA := preload("res://assets/arte/run/estrella.png")

const PANO_VITRINA := Rect2(45, 138, 1063, 372)
const PANO_PREMIO := Rect2(50, 162, 1052, 304)
const PIE_VITRINA := 576.0      # centro vertical de la banda de abajo
const PIE_PREMIO := 545.0
const ROJO_JEFE := Color(1, 0.45, 0.4)


# Una pantalla vacia con su fondo, para colgarle lo demas.
static func pantalla(fondo: Texture2D) -> Control:
	var p := Control.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := TextureRect.new()
	f.name = "Fondo"
	f.texture = fondo
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_SCALE
	f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(f)
	return p


# El titulo de la banda de arriba y, debajo, una linea mas pequena.
static func titulo(padre: Control, texto: String, sub: String = "") -> void:
	var t := rotulo(padre, texto, Rect2(64, 22 if sub != "" else 36, 620, 46), 40, Ui.CREMA)
	t.name = "Titulo"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if sub != "":
		var s := rotulo(padre, sub, Rect2(66, 74, 860, 24), 16, Ui.ORO)
		s.name = "Subtitulo"
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


# Las medallas que tienes, en una placa arriba a la derecha.
static func medallas(padre: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "TusMedallas"
	p.add_theme_stylebox_override("panel", ArteCombate.placa(48))
	p.position = Vector2(966, 40)
	p.custom_minimum_size = Vector2(140, 48)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fila := Ui.medallas(Progreso.medallas, 22)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(fila)
	padre.add_child(p)
	return p


static func imagen(padre: Control, tex: Texture2D, caja: Rect2, nombre: String = "") -> TextureRect:
	var t := icono(tex, caja.size)
	if nombre != "":
		t.name = nombre
	t.position = caja.position
	padre.add_child(t)
	return t


# Un dibujo suelto de esa medida, sin padre (para meterlo en una fila). Con
# 'nota', la nota sale al pasar el raton. El modo de expandir va antes que la
# medida: si no, una textura mas grande que la caja impone la suya.
static func icono(tex: Texture2D, tam: Vector2, nota: String = "") -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture = tex
	t.custom_minimum_size = tam
	t.size = tam
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.tooltip_text = nota
	t.mouse_filter = Control.MOUSE_FILTER_PASS if nota != "" else Control.MOUSE_FILTER_IGNORE
	return t


# Un texto centrado en su caja (con envolver, en varias lineas).
static func rotulo(padre: Control, texto: String, caja: Rect2, tam: int, color: Color, envolver: bool = false) -> Label:
	var l := Ui.texto(texto, tam, color, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if envolver:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -4)
	l.position = caja.position
	l.size = caja.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(l)
	return l


# Un boton del tema centrado en (x, y).
static func boton(padre: Control, texto: String, accion: Callable, nombre: String, centro: Vector2, ancho: float = 220.0) -> Button:
	var b := Ui.boton(texto, accion, nombre)
	b.custom_minimum_size = Vector2(ancho, 46)
	b.size = b.custom_minimum_size
	b.position = (centro - b.size / 2.0).round()
	padre.add_child(b)
	return b


# Una placa oscura con su texto, para avisos y carteles.
static func cartel(padre: Control, texto: String, caja: Rect2, tam: int = 16, color: Color = Ui.CREMA) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ArteCombate.placa(caja.size.y))
	p.position = caja.position
	p.size = caja.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Ui.texto(texto, tam, color, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -4)
	p.add_child(l)
	padre.add_child(p)
	return p


# El dibujo de lo que sea (pieza, carta, gambit o rey) a la medida 'lado':
# las piezas y las cartas en su casilla de rareza (la carta, su lamina; el
# texto entero va en la nota), los gambits con su moneda y los reyes de
# cuerpo entero.
static func dibujo(tipo: String, id: String, lado: float) -> Control:
	match tipo:
		"pieza", "carta":
			var c := CasillaRareza.new()
			var tam: Vector2 = CasillaRareza.TAM * (lado / CasillaRareza.TAM.y)
			c.custom_minimum_size = tam.round()
			c.size = c.custom_minimum_size
			if tipo == "pieza":
				c.poner(Catalogo.pieza(id).rareza, TableroVista.textura_de(Pieza.new(id, Bando.BLANCAS)))
			else:
				c.poner(Catalogo.carta(id).rareza, Arte.carta(id), "lamina")
			return c
		"gambit":
			return icono(Arte.gambit(id), Vector2(lado * 0.8, lado))
	return icono(Encrucijada.textura_rey(id, Bando.BLANCAS), Vector2(lado * 0.7, lado))


# Nombre, rareza (o "GAMBIT", "REY") y descripcion de cualquier cosa.
static func ficha(tipo: String, id: String) -> Dictionary:
	match tipo:
		"pieza":
			var p: PiezaDef = Catalogo.pieza(id)
			return {"nombre": p.nombre, "rareza": p.rareza, "texto": p.descripcion}
		"carta":
			var c: CartaDef = Catalogo.carta(id)
			return {"nombre": c.nombre, "rareza": c.rareza, "texto": c.texto}
		"gambit":
			var g: GambitDef = Catalogo.gambit(id)
			return {"nombre": g.nombre, "rareza": "", "texto": g.descripcion}
	var r: ReyDef = Catalogo.rey(id)
	return {"nombre": r.nombre, "rareza": "", "texto": "%s\n%s" % [TranslationServer.translate(r.movimiento_txt), TranslationServer.translate(r.pasiva_txt)]}
