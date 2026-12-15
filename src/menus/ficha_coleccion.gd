class_name FichaColeccion
extends Control

# =========================================================
#  LA FICHA DE LA COLECCION: arriba a la derecha, lo que hace aquello por lo
#  que pasa el raton. El nombre en su placa, la rareza en su cinta, el
#  tablero de movimientos (verde mueve, rojo captura sin poder moverse) y el
#  texto en un pergamino; de un gambit, su moneda y su ejemplo en marcha; de
#  una carta, su cara entera (mejorada, si el rey de tu run la mejora); de un
#  rey, ademas, las cartas que mejora. Abajo del todo, si es tuyo o como conseguirlo.
# =========================================================

const NOMBRE := Rect2(774, 104, 318, 34)
const CINTA := Rect2(855, 141, 156, 23)
const ESTADO := Rect2(774, 443, 318, 26)
const DIBUJO := Rect2(786, 168, 130, 112)
const REJILLA := Vector2(950, 166)      # junto al dibujo (reyes y gambits)
const LADO_REJILLA := 118.0
const REJILLA_GRANDE := Rect2(852, 169, 162, 162)
const ESCALA_CARTA := 0.575
const INTERLINEA := -5


func poner(tipo: String, id: String) -> void:
	for n: Node in get_children():
		remove_child(n)
		n.queue_free()
	if id == "":
		return
	match tipo:
		"rey":
			_rey(Catalogo.rey(id))
		"pieza":
			_pieza(Catalogo.pieza(id))
		"carta":
			_carta(Catalogo.carta(id))
		"gambit":
			_gambit(Catalogo.gambit(id))
	var tuyo: bool = Coleccion.estado(tipo, id) != "bloqueado"
	var l := _texto(Coleccion.nota(tipo, id), ESTADO, 11, ArteColeccion.ORO if tuyo else ArteColeccion.AVISO, true)
	l.name = "Estado"


func _carta(def: CartaDef) -> void:
	var run: EstadoRun = EstadoRun.actual
	var rey_run: String = run.rey if run != null and run.activa else ""
	var reyes: Array[ReyDef] = []
	for id_rey: String in Catalogo.todos("reyes"):
		var rey: ReyDef = Catalogo.rey(id_rey)
		if def.mejora_con(rey):
			reyes.append(rey)

	var cara := CaraCarta.new(ESCALA_CARTA if reyes.is_empty() else 0.50)
	cara.name = "Cara"
	cara.poner(def.id, rey_run)
	cara.position = Vector2(roundf(NOMBRE.get_center().x - cara.size.x / 2.0), 107)
	add_child(cara)
	if reyes.is_empty():
		return

	var selector := OptionButton.new()
	selector.name = "Sinergias"
	selector.position = Vector2(786, 407)
	selector.size = Vector2(294, 32)
	selector.add_theme_font_size_override("font_size", 12)
	selector.fit_to_longest_item = false
	selector.add_item(tr("Carta base · Ver sinergias"))
	selector.set_item_metadata(0, "")
	for rey: ReyDef in reyes:
		var texto: String = tr("Activa · %s" if rey.id == rey_run else "Vista previa · %s") % tr(rey.nombre)
		var icono: Texture2D = Arte.sinergia(rey.id)
		if icono == null:
			selector.add_item(texto)
		else:
			selector.add_icon_item(icono, texto)
		var indice: int = selector.item_count - 1
		selector.set_item_metadata(indice, rey.id)
		if rey.id == rey_run:
			selector.select(indice)
	selector.item_selected.connect(func(indice: int) -> void:
		cara.poner(def.id, String(selector.get_item_metadata(indice))))
	add_child(selector)


func _rey(r: ReyDef) -> void:
	_titulo(tr(r.nombre))
	_texto(tr("Rey de nivel %d") % r.nivel + "  ·  " + tr("%d de oro   +%d por turno") % [r.oro_inicial, r.oro_turno],
		Rect2(774, 140, 318, 22), 11, ArteColeccion.ORO, true)
	add_child(ArteColeccion.icono(FichaCombate.recortar(Coleccion.textura("rey", r.id)), DIBUJO))
	var rejilla := _rejilla(FichaCombate.patron("rey", r), null)
	rejilla.position = REJILLA
	add_child(ArteColeccion.pergamino(Rect2(764, 290, 338, 152)))
	if not r.sinergia_activa:
		_apartado("Movimiento", r.movimiento_txt, 298, 50)
		_apartado("Pasiva", r.pasiva_txt, 365, 50)
		return
	_apartado("Movimiento", r.movimiento_txt, 293, 24)
	_apartado("Pasiva", r.pasiva_txt, 326, 36)
	var cartas: PackedStringArray = []
	for carta: String in r.sinergia_cartas:
		cartas.append(tr(Catalogo.carta(carta).nombre))
	_apartado(tr("Sinergia: %s") % tr(r.sinergia_nombre), tr("Mejora %s.") % ", ".join(cartas), 376, 54)
	add_child(ArteColeccion.icono(Arte.sinergia(r.id), Rect2(1066, 374, 20, 20)))


func _pieza(p: PiezaDef) -> void:
	_titulo(tr(p.nombre))
	add_child(ArteColeccion.cinta_rareza(p.rareza, CINTA))
	var rejilla := _rejilla(FichaCombate.patron(p.id), Coleccion.textura("pieza", p.id))
	rejilla.position = REJILLA_GRANDE.position
	rejilla.scale = Vector2.ONE * REJILLA_GRANDE.size.x / LADO_REJILLA
	_leyenda()
	add_child(ArteColeccion.pergamino(Rect2(764, 335, 338, 107)))
	_parrafo(p.descripcion, Rect2(782, 343, 302, 91), 12)


func _gambit(g: GambitDef) -> void:
	_titulo(tr(g.nombre))
	var caja: Rect2 = DIBUJO
	if DemoGambit.tiene(g.id):
		var demo := DemoGambit.new()
		demo.name = "Ejemplo"
		demo.id = g.id
		demo.position = REJILLA - Vector2(0, 8)
		demo.size = Vector2.ONE * LADO_REJILLA
		add_child(demo)
		demo.poner(g.id)
		caja.position.y -= 8
	else:
		caja.position.x = NOMBRE.get_center().x - caja.size.x / 2.0
	add_child(ArteColeccion.icono(Coleccion.textura("gambit", g.id), caja))
	add_child(ArteColeccion.pergamino(Rect2(764, 300, 338, 140)))
	_parrafo(g.descripcion, Rect2(782, 310, 302, 120), 14)


# ------------------------------------------------------------ partes

func _titulo(nombre: String) -> void:
	add_child(ArteColeccion.dibujo(ArteColeccion.TITULO, NOMBRE))
	_texto(nombre, NOMBRE, 17, ArteColeccion.CREMA, true)


func _rejilla(patron: Array, pieza: Texture2D) -> FichaCombate.Rejilla:
	var r := FichaCombate.Rejilla.new()
	r.name = "Movimientos"
	r.size = Vector2.ONE * LADO_REJILLA
	r.piezas(patron[0], patron[1])
	add_child(r)
	if pieza != null:
		r.add_child(ArteColeccion.icono(FichaCombate.recortar(pieza), Rect2(Vector2.ONE * (LADO_REJILLA - 13.0) / 2.0, Vector2.ONE * 13.0)))
	return r


# A los lados del tablero: que es cada color.
func _leyenda() -> void:
	for par: Array in [[FichaCombate.MUEVE, "mueve", 778.0], [FichaCombate.CAPTURA, "captura", 1026.0]]:
		var cuadro := ColorRect.new()
		cuadro.color = par[0]
		cuadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cuadro.position = Vector2(par[2], 246)
		cuadro.size = Vector2(8, 8)
		add_child(cuadro)
		_texto(tr(par[1]), Rect2(float(par[2]) + 12, 239, 56, 20), 10, ArteColeccion.TENUE)


func _apartado(titulo: String, texto: String, y: float, alto: float) -> void:
	_texto(tr(titulo), Rect2(782, y, 302, 18), 13, ArteColeccion.TINTA_ORO)
	_parrafo(texto, Rect2(782, y + 17, 302, alto), 12)


# Texto de tinta en el pergamino; si no cabe, baja de letra.
func _parrafo(texto: String, caja: Rect2, tam: int) -> void:
	var l := _texto(tr(texto), caja, tam, ArteColeccion.TINTA)
	l.name = "Descripcion"
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", INTERLINEA)
	while tam > 9 and _alto(texto, caja.size.x, tam) > caja.size.y:
		tam -= 1
		l.add_theme_font_size_override("font_size", tam)
	l.size = caja.size


func _alto(texto: String, ancho: float, tam: int) -> float:
	var fuente: Font = ArteCombate.FUENTE
	var alto_linea: float = fuente.get_height(tam)
	var lineas: float = roundf(fuente.get_multiline_string_size(tr(texto), HORIZONTAL_ALIGNMENT_LEFT, ancho, tam).y / alto_linea)
	return lineas * (alto_linea + INTERLINEA) - INTERLINEA   # la ultima linea, entera


func _texto(t: String, caja: Rect2, tam: int, color: Color, centrado: bool = false) -> Label:
	var l := ArteColeccion.rotulo(t, caja, tam, color, centrado)
	l.add_theme_constant_override("line_spacing", 0)
	add_child(l)
	return l
