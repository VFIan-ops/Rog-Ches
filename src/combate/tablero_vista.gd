class_name TableroVista
extends Node2D

# =========================================================
#  Dibuja un TableroEstado y recoge los clics. No decide nada: pregunta a
#  Combate que jugadas valen y le pasa la elegida.
#
#  Las casillas y la tormenta se pintan en _draw. Las jugadas se animan
#  en una capa comun entre el terreno y las piezas.
#  Las piezas son Sprite2D hijos, para poder animarlas; van en un nodo con
#  y_sort para que, al cruzarse en una animacion, la de delante tape a la de
#  detras. Cada pieza cabe en su casilla: apoya cerca del borde de abajo y,
#  si es de las altas (el rey, los reyes de clase...), se encoge lo justo
#  para no asomar por arriba (_encajar). Debajo de las piezas van el hielo
#  de las congeladas (HieloVista), el aura de la rosa de los vientos
#  (RosaVista) y las cadenas del grillete (CadenasVista);
#  encima, otra capa ("Marcas") con escudos, contadores y los objetivos de
#  las acciones de habilidad, los hilos del marionetista (HilosVista) y las
#  placas de estado (EstadosVista).
# =========================================================

signal pieza_seleccionada(casilla: Vector2i)
signal pieza_quieta(casilla: Vector2i, motivo: String)   # tuya, pero no puede hacer nada
signal apretada(casilla: Vector2i)   # el raton baja sobre una pieza tuya: puede ser un arrastre
signal despliegue_cancelado   # clic fuera de las casillas marcadas
signal carta_cancelada       # clic fuera de las piezas que pide la carta
signal carta_no_vale(motivo: String)   # esa pieza no, y hay que decir por que
signal carta_pide_segundo    # Duelo, Intercambio...: ya tiene la primera casilla
signal encima(casilla: Vector2i)   # el raton pasa a otra casilla (SIN_CASILLA = fuera)

const LADO := 60
const Hacha := preload("res://src/combate/fx_hacha.gd")
const ESCALA_PIEZA := 0.52          # tamano de las piezas, si caben en su casilla
const SUELO := 4.0                  # de la base de la pieza al borde de abajo de la casilla
const TECHO := 2.0                  # lo que queda, como poco, sobre la pieza mas alta
const DURACION_JUGADA := 0.18
const SIN_CASILLA := Vector2i(-1, -1)
const SIN_CAIDA := Vector2.INF

const TEX_CLARA := preload("res://assets/arte/tablero/casilla_clara.png")
const TEX_OSCURA := preload("res://assets/arte/tablero/casilla_oscura.png")
const TEX_CRATER := preload("res://assets/arte/tablero/gambit_crater.png")

const COLOR_BLOQUEADA := Color(0.16, 0.08, 0.22, 1.0)   # tormenta: morado oscuro
const COLOR_AVISO := Color(0.72, 0.45, 1.0)              # el morado de la tormenta
const COLOR_SELECCION := Color(1.0, 0.85, 0.3)
const COLOR_ULTIMA := Color(1.0, 0.95, 0.6, 0.18)
const COLOR_SANGRE := Color(0.85, 0.15, 0.15)
const COLOR_ORO := Color(0.98, 0.8, 0.25)
const COLOR_RECOMPENSA := Color(0.95, 0.55, 0.15)
const COLOR_INMUNE := Color(0.95, 0.95, 0.7, 0.8)
const COLOR_BOMBA := Color(0.96, 0.64, 0.39)
const COLOR_EJECUTAR := Color(1.0, 0.25, 0.22)
const Fortaleza := preload("res://src/combate/fx_fortaleza.gd")
const COLOR_DISPARO := Color(0.45, 0.8, 1.0)
const COLOR_ALQUIMIA := Color("b6f07a")
const COLOR_CARTA := Color(0.75, 0.55, 1.0)
# La manada: los zarpazos de cada lobo, segun cuantos lobos tiene su bando
# (1-2 crema, 3 rojo: hacen sangrar, 4 o mas oro: saltan en diagonal).
const COLOR_ZARPAZO: Array[Color] = [Color("e9dfc8"), Color("e9dfc8"), Color("e9dfc8"), Color("e0444f"), Color("ffd166")]
const ZARPAZO_APAGADO := Color(0.06, 0.05, 0.05, 0.55)
const ZARPAZO_BORDE := Color(0.08, 0.05, 0.04, 0.95)
const FUENTE := preload("res://assets/fuentes/rogchess_jersey.ttf")

## Quien puede tocar piezas con el raton. Vacio = nadie (turno de la IA).
var bandos_humanos: Array[String] = [Bando.BLANCAS]

# Las casillas; contra un jefe, con los colores de su sala (AmbienteJefe).
var tex_clara: Texture2D = TEX_CLARA
var tex_oscura: Texture2D = TEX_OSCURA

var combate: Combate
var seleccion: Vector2i = SIN_CASILLA:
	set(casilla):
		if seleccion == casilla:
			return
		_elevar(sprite_en(seleccion), false)
		seleccion = casilla
		_elevar(sprite_en(seleccion), true)
var _jugadas: Array[Vector2i] = []
var _ultima: Array[Vector2i] = []
var _fotograma_jugada: int = -1   # cuando se movio: el resbalon llega en el mismo
## Hueco del inventario que se va a desplegar (-1 = ninguno).
var despliegue: int = -1
var _casillas_despliegue: Array[Vector2i] = []
var _silueta: Texture2D
var _indicadores: MarcasCasilla
var _sprites: Dictionary = {}       # Vector2i -> Sprite2D
var _capa_piezas: Node2D
var _capa_marcas: Node2D
var capa_fx: Node2D   # efectos visuales, encima de todo
var suelo: Node2D     # y los que van justo debajo de las piezas
var cae_desde := SIN_CAIDA   # la pieza que se despliega ahora viene de la mano, desde ahi
var _meteoritos_en_vuelo: Dictionary[Vector2i, FxMeteor] = {}
var bombas: BombasVista     # las que llevan atadas
var estados: EstadosVista   # las placas de estado de cada pieza
var hielo: HieloVista       # la losa y el hielo de las congeladas, debajo
var gambits: GambitsVista   # lo que hacen los gambits en el suelo, debajo
var rosa: RosaVista         # el aura de la rosa de los vientos y lo que gira
var cadenas: CadenasVista   # las del grillete, por detras de las piezas
var hilos: HilosVista       # los del marionetista y sus carretes, encima
var golpes: GolpesVista     # los que matan sin moverse: tajos y flechas
var jaque: JaqueVista       # aviso dentro de la casilla del rey
var _tarde: Dictionary = {}  # casilla -> segundos que tarda en caer la que coman ahi
var _mecha: float = 0.0       # lo que tarda en verse la explosion que provoque la carta de ahora
var _cambio_tarde: Dictionary[Vector2i, float] = {}   # lo mismo, para cambiar de dibujo
var _barajadas: Array[Vector2i] = []   # las que Turbatio quita y pone ahora mismo
var _bocas: Array[Vector2i] = []       # donde Tabula se traga o devuelve una pieza ahora mismo
var _acciones: Dictionary = {}           # casilla -> accion de la pieza elegida
var _marioneta: Vector2i = SIN_CASILLA   # pieza rival elegida con los hilos
# Modo carta: la carta del hueco 'carta' espera a que toques una
# de estas piezas.
var carta: int = -1
var _objetivos_carta: Array[Vector2i] = []
var _primero_carta: Vector2i = SIN_CASILLA   # primera casilla de las cartas de dos
var _encima: Vector2i = SIN_CASILLA
# Terreno: el color de cada pareja de portales y, con niebla, lo que ve el
# jugador (se rehace cuando cambian las piezas: _firma).
var _parejas: Dictionary = {}
var _visibles: Dictionary = {}
var _bruma: Dictionary = {}    # casilla -> opacidad de su niebla (entra y sale suave)
var _reloj_bruma: int = 0
var _firma: int = 0


func _ready() -> void:
	hielo = HieloVista.new()
	hielo.name = "Hielo"
	hielo.vista = self
	add_child(hielo)
	gambits = GambitsVista.new()
	gambits.name = "Gambits"
	gambits.vista = self
	add_child(gambits)
	rosa = RosaVista.new()
	rosa.name = "Rosa"
	rosa.vista = self
	add_child(rosa)
	cadenas = CadenasVista.new()
	cadenas.name = "Cadenas"
	cadenas.vista = self
	add_child(cadenas)
	_indicadores = MarcasCasilla.new()
	_indicadores.name = "Jugadas"
	_indicadores.draw.connect(_dibujar_jugadas)
	add_child(_indicadores)
	_indicadores.activar(false)
	suelo = Node2D.new()
	suelo.name = "Suelo"
	add_child(suelo)
	_capa_piezas = Node2D.new()
	_capa_piezas.name = "Piezas"
	_capa_piezas.y_sort_enabled = true
	add_child(_capa_piezas)
	_capa_marcas = Node2D.new()
	_capa_marcas.name = "Marcas"
	_capa_marcas.z_index = 1
	_capa_marcas.draw.connect(_dibujar_marcas)
	add_child(_capa_marcas)
	golpes = GolpesVista.new()
	golpes.name = "Golpes"
	golpes.vista = self
	add_child(golpes)
	jaque = JaqueVista.new()
	jaque.name = "Jaque"
	jaque.z_index = 1
	jaque.vista = self
	add_child(jaque)
	hilos = HilosVista.new()
	hilos.name = "Hilos"
	hilos.z_index = 1
	hilos.vista = self
	add_child(hilos)
	bombas = BombasVista.new()
	bombas.name = "Bombas"
	bombas.z_index = 1
	bombas.vista = self
	add_child(bombas)
	estados = EstadosVista.new()
	estados.name = "Estados"
	estados.z_index = 1
	estados.vista = self
	add_child(estados)
	capa_fx = Node2D.new()
	capa_fx.name = "Fx"
	capa_fx.z_index = 2
	add_child(capa_fx)


func montar(c: Combate) -> void:
	combate = c
	_bruma.clear()
	estados.reiniciar()
	bombas.reiniciar()
	hielo.reiniciar()
	c.onda_helada.connect(hielo.onda)
	rosa.reiniciar()
	cadenas.reiniciar()
	hilos.montar(c)
	golpes.montar(c)
	gambits.montar(c)
	_tarde.clear()
	_meteoritos_en_vuelo.clear()
	seleccion = SIN_CASILLA
	_jugadas.clear()
	_ultima.clear()
	despliegue = -1
	_casillas_despliegue.clear()
	_silueta = null
	_indicadores.activar(false)
	carta = -1
	_objetivos_carta.clear()
	for s: Node in _capa_piezas.get_children():
		_capa_piezas.remove_child(s)
		s.queue_free()
	_sprites.clear()
	var t: TableroEstado = c.tablero
	for bando: String in [Bando.BLANCAS, Bando.NEGRAS]:
		for casilla: Vector2i in t.casillas_de(bando):
			_crear_sprite(casilla, t.pieza_en(casilla))
	t.explosion.connect(_al_explotar)
	t.pieza_capturada.connect(_al_capturar)
	t.pieza_movida.connect(_al_mover)
	t.pieza_retirada.connect(_al_retirar)
	t.pieza_puesta.connect(_al_poner)
	c.coronada.connect(_al_coronar)
	c.cambiada.connect(_al_coronar.bind(false))
	c.estado_cambiado.connect(_repintar)
	c.rey_actua.connect(_al_proteger)
	c.rey_actua.connect(_al_evolucionar)
	c.accion_hecha.connect(func(_d: Vector2i, _o: Vector2i, _t: String) -> void: _deseleccionar())
	c.jugada_hecha.connect(_tras_jugada)
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: cancelar_seleccion())
	c.tormenta.anillo_caido.connect(_al_caer_anillo)
	c.meteorito.connect(_al_caer_meteorito)
	c.barajando.connect(_al_barajar)
	c.erupcion.connect(_al_erupcionar)
	_parejas = ArteCampo.parejas(c.tablero)
	_firma = 0
	for n: Node in capa_fx.get_children():
		capa_fx.remove_child(n)
		n.queue_free()
	queue_redraw()


func tamano() -> Vector2:
	if combate == null:
		return Vector2(8, 8) * LADO
	return Vector2(combate.tablero.ancho, combate.tablero.alto) * LADO


func casilla_en(local: Vector2) -> Vector2i:
	return Vector2i(floori(local.x / LADO), floori(local.y / LADO))


# Con niebla: la casilla esta tapada para el jugador (lo que haya encima no
# se ve ni se explica).
func oculta(c: Vector2i) -> bool:
	if combate == null or combate.tablero.niebla.is_empty():
		return false
	_mirar_niebla()
	return not _visibles.has(c)


# Rehace lo visible si las piezas han cambiado, y esconde las rivales tapadas.
func _mirar_niebla() -> void:
	var t: TableroEstado = combate.tablero
	var firma: int = hash([t.casillas_de(Bando.BLANCAS), t.casillas_de(Bando.NEGRAS), combate.turno.numero])
	if firma == _firma:
		return
	_firma = firma
	_visibles = Terreno.visibles(t, Bando.BLANCAS)
	for c: Vector2i in _sprites:
		(_sprites[c] as Sprite2D).visible = _visibles.has(c)


func origen(c: Vector2i) -> Vector2:
	return Vector2(c) * LADO


# Las casillas a las que la pieza elegida puede hacer 'accion' (encadenar...).
func objetivos(accion: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in _acciones:
		if _acciones[c] == accion:
			out.append(c)
	return out


# La marioneta elegida por el marionetista (SIN_CASILLA si aun no).
func marioneta() -> Vector2i:
	return _marioneta


func sprite_en(c: Vector2i) -> Sprite2D:
	return _sprites.get(c, null) as Sprite2D


# Modo despliegue: marca donde puede ir la pieza del hueco 'indice' del
# inventario. -1 lo apaga.
func preparar_despliegue(indice: int) -> void:
	despliegue = indice
	_casillas_despliegue = combate.casillas_despliegue(indice) if (indice >= 0 and combate != null) else ([] as Array[Vector2i])
	_silueta = null
	if indice >= 0:
		_deseleccionar()
	if not _casillas_despliegue.is_empty():
		var bando: String = combate.turno.bando
		var tipo: String = combate.economia.items(bando)[indice]
		_silueta = textura_de(Pieza.new(tipo, bando))
	_indicadores.activar(seleccion != SIN_CASILLA or _silueta != null)


func casillas_despliegue() -> Array[Vector2i]:
	return _casillas_despliegue


# Modo carta: marca las piezas que valen para la carta del hueco 'indice'.
# -1 lo apaga.
func preparar_carta(indice: int) -> void:
	carta = indice
	_primero_carta = SIN_CASILLA
	_objetivos_carta = combate.objetivos_carta(indice) if (indice >= 0 and combate != null) else ([] as Array[Vector2i])
	if indice >= 0:
		_deseleccionar()
	queue_redraw()


func objetivos_carta() -> Array[Vector2i]:
	return _objetivos_carta


func objetivo_hacha(c: Vector2i) -> bool:
	return seleccion != SIN_CASILLA and _acciones.get(c, "") == Reyes.GOLPE \
		and combate.tablero.pieza_en(seleccion) != null and combate.tablero.pieza_en(seleccion).es_rey()


func usar_hacha(c: Vector2i) -> bool:
	if not objetivo_hacha(c) or combate.acabado or combate.turno.bando not in bandos_humanos:
		return false
	return combate.hacer_accion(seleccion, c)


# Lo que hace un clic en esa casilla. Publico para las pruebas.
func pulsar(c: Vector2i) -> void:
	if combate == null or combate.acabado:
		return
	if not combate.turno.bando in bandos_humanos:
		return
	if carta >= 0:
		var indice: int = carta
		var validas: Array[Vector2i] = _objetivos_carta
		var primero: Vector2i = _primero_carta
		var id: String = combate.economia.cartas[combate.turno.bando][indice]
		if primero == SIN_CASILLA and id in Cartas.SEGUNDO and c in validas:
			# primera de dos: ahora se marcan las que valen de segunda
			_primero_carta = c
			_objetivos_carta = combate.objetivos_carta2(indice, c)
			queue_redraw()
			carta_pide_segundo.emit()
			return
		if primero == SIN_CASILLA and not c in validas:
			var motivo: String = Cartas.por_que_no_vale(combate, combate.turno.bando, id, c)
			if motivo != "":
				negar(c)
				carta_no_vale.emit(motivo)
				return
		preparar_carta(-1)
		var ok: bool = c in validas
		if ok:
			ok = combate.usar_carta(indice, primero, c) if primero != SIN_CASILLA else combate.usar_carta(indice, c)
		if not ok:
			carta_cancelada.emit()
		return
	if despliegue >= 0:
		var indice: int = despliegue
		var validas: Array[Vector2i] = _casillas_despliegue
		preparar_despliegue(-1)
		if not (c in validas and combate.desplegar(indice, c)):
			despliegue_cancelado.emit()
		return
	if seleccion != SIN_CASILLA and c in _jugadas:
		var desde: Vector2i = seleccion
		var presa: Vector2i = _marioneta
		_deseleccionar()
		if presa != SIN_CASILLA:
			combate.usar_hilos(desde, presa, c)
		else:
			combate.jugar(desde, c)
		seguir_cadena()
		return
	if seleccion != SIN_CASILLA and _acciones.has(c) and _marioneta == SIN_CASILLA:
		if objetivo_hacha(c):
			negar(c)
			return
		if _acciones[c] == Habilidades.HILOS:
			# primer clic: la marioneta; el segundo, a donde va
			_marioneta = c
			_jugadas = combate.destinos_hilos(seleccion, c)
			_repintar()
		else:
			var desde2: Vector2i = seleccion
			_deseleccionar()
			combate.hacer_accion(desde2, c)
		return
	if combate.cadena != SIN_CASILLA:
		# fuera de los saltos: se acaba la cadena del peon chino
		_deseleccionar()
		combate.terminar_cadena()
		return
	var p: Pieza = combate.tablero.pieza_en(c)
	if p != null and p.bando == combate.turno.bando and c != seleccion:
		var motivo: String = Habilidades.por_que_quieta(combate, p)
		if motivo != "":
			_deseleccionar()
			negar(c)
			pieza_quieta.emit(c, motivo)
			return
		_jugadas = combate.jugadas(c)
		_acciones = combate.acciones(c)
		_marioneta = SIN_CASILLA
		seleccion = c
		_indicadores.activar(true)
		pieza_seleccionada.emit(c)
		_repintar()
		return
	_deseleccionar()


# "Esa no": la pieza de c dice que no con la cabeza, su casilla se enciende
# en rojo y laten las tuyas que si pueden moverse.
func negar(c: Vector2i) -> void:
	Fx.destello(capa_fx, Rect2(origen(c), Vector2.ONE * LADO), Color(COLOR_SANGRE, 0.45), 0.4)
	var s: Sprite2D = sprite_en(c)
	if s != null:
		var base: Vector2 = pos_pieza(c)
		var tw := s.create_tween()
		for dx: float in [5.0, -5.0, 3.5, -3.5, 1.5]:
			tw.tween_property(s, "position", base + Vector2(dx, 0), 0.045)
		tw.tween_property(s, "position", base, 0.04)
		s.modulate = Color(1.0, 0.55, 0.55)
		s.create_tween().tween_property(s, "modulate", Color.WHITE, 0.4)
	for q: Vector2i in combate.tablero.casillas_de(combate.turno.bando):
		if q != c and (not combate.jugadas(q).is_empty() or not combate.acciones(q).is_empty()):
			latir(q)


# Un golpe de corazon: crece, se ilumina y vuelve a su tamano.
func latir(c: Vector2i) -> void:
	var s: Sprite2D = sprite_en(c)
	if s == null or s.texture == null:
		return
	Fx.parar_rebote(s)
	var e: Vector2 = Vector2.ONE * escala_para(parte_visible(s.texture).size)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", e * 1.14, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate", Color(1.35, 1.3, 1.1), 0.12)
	tw.tween_property(s, "scale", e, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(s, "modulate", Color.WHITE, 0.16)


# Tras una jugada del peon chino que puede seguir saltando, queda elegido.
func _tras_jugada(_d: Vector2i, _h: Vector2i, _p: Pieza) -> void:
	_repintar()
	# jaque: onda roja en el rey amenazado y un temblor pequeno
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		var rey: Vector2i = combate.tablero.rey_de(b)
		if rey != SIN_CASILLA and Movimientos.en_jaque(combate.tablero, b):
			Fx.anillo(capa_fx, _centro_de(rey), COLOR_SANGRE, 42.0, 5.0, 0.6)
			Fx.temblor(self, 3.0)


func seguir_cadena() -> void:
	if combate.cadena != SIN_CASILLA and combate.turno.bando in bandos_humanos:
		seleccion = combate.cadena
		_indicadores.activar(true)
		_jugadas = combate.jugadas(seleccion)
		_acciones = {}
		_marioneta = SIN_CASILLA
	_repintar()


func _repintar() -> void:
	queue_redraw()
	if _capa_marcas != null:
		_capa_marcas.queue_redraw()
		_indicadores.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and combate != null:
		mirar(casilla_en(a_local((e as InputEventMouseMotion).position)))
		return
	var b := e as InputEventMouseButton
	if b == null or not b.pressed:
		return
	if b.button_index == MOUSE_BUTTON_RIGHT:
		if usar_hacha(casilla_en(a_local(b.position))):
			get_viewport().set_input_as_handled()
			return
		_deseleccionar()
		if despliegue >= 0:
			preparar_despliegue(-1)
			despliegue_cancelado.emit()
		return
	if b.button_index != MOUSE_BUTTON_LEFT or combate == null:
		return
	var c: Vector2i = casilla_en(a_local(b.position))
	if combate.tablero.dentro(c):
		pulsar(c)
		get_viewport().set_input_as_handled()
		if seleccion == c or _es_tuya(c):
			apretada.emit(c)


func _es_tuya(c: Vector2i) -> bool:
	var p: Pieza = combate.tablero.pieza_en(c)
	return p != null and p.bando == combate.turno.bando and p.bando in bandos_humanos \
		and carta < 0 and despliegue < 0 and Habilidades.por_que_quieta(combate, p) == ""


# El raton esta sobre esa casilla (fuera del tablero, sobre ninguna).
func mirar(c: Vector2i) -> void:
	if not combate.tablero.dentro(c):
		c = SIN_CASILLA
	if c == _encima:
		return
	_encima = c
	if not _jugadas.is_empty() or despliegue >= 0:
		_indicadores.queue_redraw()
	encima.emit(c)


# Un punto de la pantalla, en las medidas del tablero.
func a_local(punto: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * punto


# Si soltar ahi la pieza elegida hace algo.
func vale_soltar(c: Vector2i) -> bool:
	return c in _jugadas or _acciones.has(c)


func captura_en(c: Vector2i) -> bool:
	if not c in _jugadas or _marioneta != SIN_CASILLA:
		return false
	var victima: Vector2i = Movimientos.casilla_comida(combate.tablero, seleccion, c)
	return combate.tablero.hay_pieza(victima) and not oculta(victima)


func rareza_en(c: Vector2i) -> String:
	var def: PiezaDef = Catalogo.pieza(combate.tablero.pieza_en(c).tipo)
	return def.rareza if def != null else Rareza.COMUN


# La que se despliega ya se ve en la mano: en la casilla, solo su silueta.
func con_pieza_en_mano(si: bool) -> void:
	_indicadores.en_mano = si
	_indicadores.queue_redraw()


# Deja la pieza elegida; la cadena del peon chino la sigue teniendo.
func dejar_pieza() -> void:
	if combate.cadena == SIN_CASILLA:
		_deseleccionar()


func cancelar_seleccion() -> void:
	preparar_carta(-1)
	_deseleccionar()


func _deseleccionar() -> void:
	seleccion = SIN_CASILLA
	_indicadores.activar(_silueta != null)
	_jugadas.clear()
	_acciones = {}
	_marioneta = SIN_CASILLA
	_repintar()


func _process(_delta: float) -> void:
	# Solo hace falta repintar seguido mientras parpadea el aviso de tormenta.
	if combate != null and (combate.tormenta.activa or carta >= 0 or _terreno_vivo()):
		queue_redraw()
	if _capa_marcas != null:
		_capa_marcas.queue_redraw()   # los estados siguen a las piezas que se mueven


# La niebla de una casilla: tapada, casi opaca; con niebla pero a la vista
# (una pieza tuya cerca), translucida; sin niebla, nada. Pasa de una a otra
# en BRUMA_ENTRA segundos.
const BRUMA_ENTRA := 0.3
const BRUMA_VISTA := 0.3


func _pintar_bruma(r: Rect2, c: Vector2i, tiempo: float, paso: float) -> void:
	var grupo: int = _grupo_bruma(c)
	var meta: float = [0.0, BRUMA_VISTA, 1.0][grupo]
	var alfa: float = move_toward(float(_bruma.get(c, 0.0)), meta, paso / BRUMA_ENTRA)
	_bruma[c] = alfa
	if alfa <= 0.0:
		return
	var orillas: int = 0
	var lados: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for i: int in 4:
		if _grupo_bruma(c + lados[i]) != grupo:
			orillas |= 1 << i
	ArteCampo.niebla(self, r, c, orillas, alfa, tiempo)


# 0 sin niebla (o fuera), 1 con niebla a la vista, 2 tapada.
func _grupo_bruma(c: Vector2i) -> int:
	var t: TableroEstado = combate.tablero
	if not t.dentro(c) or t.esta_bloqueada(c):
		return 0
	if not _visibles.has(c):
		return 2
	return 1 if t.niebla.has(c) else 0


# Portales, volcan y niebla se mueven: hay que repintar seguido.
func _terreno_vivo() -> bool:
	var t: TableroEstado = combate.tablero
	return not (t.portales.is_empty() and t.calientes.is_empty() and t.niebla.is_empty())


func _draw() -> void:
	if combate == null:
		return
	var t: TableroEstado = combate.tablero
	var latido: float = 0.35 + 0.25 * sin(Time.get_ticks_msec() / 180.0)
	var tiempo: float = Time.get_ticks_msec() / 1000.0
	var campo: Dictionary = ArteCampo.casillas(t)
	var con_niebla: bool = not t.niebla.is_empty()
	var paso: float = 0.0
	if con_niebla:
		_mirar_niebla()
		paso = clampf((Time.get_ticks_msec() - _reloj_bruma) / 1000.0, 0.0, 0.1)
		_reloj_bruma = Time.get_ticks_msec()
	for y: int in t.alto:
		for x: int in t.ancho:
			var c := Vector2i(x, y)
			if not t.dentro(c):
				continue   # hueco: no hay casilla
			var r := Rect2(origen(c), Vector2(LADO, LADO))
			if t.esta_bloqueada(c) and not _meteoritos_en_vuelo.has(c):
				if t.crateres.has(c):
					draw_texture_rect(TEX_CRATER, r, false)
				else:
					draw_rect(r, COLOR_BLOQUEADA)
				continue
			draw_texture_rect(tex_clara if (x + y) % 2 == 0 else tex_oscura, r, false)
			if campo.has(c):
				ArteCampo.pintar(self, r, campo[c], c, ArteCampo.orillas(campo, c), int(_parejas.get(c, 0)), tiempo)
			elif Terreno.en_volcan(t, c):
				ArteCampo.zona(self, r)
			if con_niebla:
				_pintar_bruma(r, c, tiempo, paso)
			if combate.tormenta.activa and Tormenta.anillo_de(t, c) == combate.tormenta.siguiente_anillo:
				draw_rect(r, Color(COLOR_AVISO, latido))
	for c: Vector2i in _ultima:
		if not oculta(c):
			draw_rect(Rect2(origen(c), Vector2(LADO, LADO)), COLOR_ULTIMA)
	if _primero_carta != SIN_CASILLA:
		draw_rect(Rect2(origen(_primero_carta) + Vector2(2, 2), Vector2(LADO - 4, LADO - 4)), COLOR_CARTA, false, 4.0)
	for c: Vector2i in _objetivos_carta:
		var r := Rect2(origen(c), Vector2(LADO, LADO))
		draw_rect(r, Color(COLOR_CARTA, 0.18 + latido * 0.3))
		draw_rect(r.grow(-3), COLOR_CARTA, false, 2.0)


func _dibujar_jugadas() -> void:
	if _silueta != null:
		for c: Vector2i in _casillas_despliegue:
			_indicadores.despliegue(_centro_de(c), _silueta, c == _encima)
		return
	if seleccion == SIN_CASILLA:
		return
	_indicadores.seleccion(_centro_de(seleccion))
	var t: TableroEstado = combate.tablero
	for c: Vector2i in _jugadas:
		var victima: Vector2i = Movimientos.casilla_comida(t, seleccion, c) if _marioneta == SIN_CASILLA else c
		if t.hay_pieza(victima) and not oculta(victima):
			_indicadores.captura(_centro_de(c), c == _encima)
		else:
			_indicadores.movimiento(_centro_de(c), c == _encima, (c.x + c.y) % 2 == 0)


# Estados y acciones, encima de las piezas.
func _dibujar_marcas() -> void:
	if combate == null:
		return
	var t: TableroEstado = combate.tablero
	var lienzo: Node2D = _capa_marcas
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		var manada: int = Movimientos.manada(t, b)
		for c: Vector2i in t.casillas_de(b):
			if oculta(c):
				continue
			var p: Pieza = t.pieza_en(c)
			var r := Rect2(origen(c), Vector2(LADO, LADO))
			if p.tipo == "lobo":
				_zarpazos(lienzo, origen(c) + Vector2(5, LADO - 4), manada)
			if p.protegida:
				Fortaleza.escudo(lienzo, _centro_de(c) + Fortaleza.SELLO, 1.0)
			# marcas de las cartas: pieza de oro, recompensa, inmune
			if p.de_oro:
				lienzo.draw_circle(origen(c) + Vector2(10, 10), 6.0, COLOR_ORO)
			if p.recompensa:
				lienzo.draw_rect(r.grow(-1), COLOR_RECOMPENSA, false, 2.0)
				_texto(lienzo, "$", origen(c) + Vector2(10, LADO - 10), COLOR_RECOMPENSA)
			# veneno, sangrado, hielo y maldicion llevan su placa con los
			# turnos que les quedan (EstadosVista); la bomba, los suyos
			if p.mercenario > 0:
				_texto(lienzo, "M%d" % p.mercenario, origen(c) + Vector2(14, LADO - 10), COLOR_ORO)
			if p.inmune and not p.es_objeto():
				lienzo.draw_arc(_centro_de(c), LADO * 0.46, 0.0, TAU, 32, COLOR_INMUNE, 2.0)
			# la carga del marionetista son sus carretes (HilosVista)
			if Habilidades.APRENDICES.has(p.tipo) and p.capturas > 0:
				_texto(lienzo, "%d/%d" % [p.capturas, Habilidades.APRENDIZ_CAPTURAS], origen(c) + Vector2(LADO - 14, LADO - 8), COLOR_SELECCION)
	# objetivos de las acciones de la pieza elegida (los hilos los dibuja
	# HilosVista, y las cadenas CadenasVista)
	if _marioneta != SIN_CASILLA:
		return
	for c: Vector2i in _acciones:
		var centro: Vector2 = _centro_de(c)
		match _acciones[c]:
			Habilidades.EJECUTAR, Reyes.GOLPE:
				if objetivo_hacha(c):
					Hacha.dibujar(lienzo, centro + Vector2(17, -16), 0.72, 0.9)
					continue
				lienzo.draw_line(centro + Vector2(-14, -14), centro + Vector2(14, 14), COLOR_EJECUTAR, 4.0)
				lienzo.draw_line(centro + Vector2(14, -14), centro + Vector2(-14, 14), COLOR_EJECUTAR, 4.0)
			Reyes.DISPARO:
				lienzo.draw_arc(centro, 20.0, 0.0, TAU, 32, COLOR_DISPARO, 3.0)
				for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					lienzo.draw_line(centro + d * 12.0, centro + d * 28.0, COLOR_DISPARO, 3.0)


# Los 4 zarpazos de la manada en la esquina de abajo a la izquierda de un
# lobo: tantos encendidos como lobos tiene su bando.
func _zarpazos(lienzo: Node2D, base: Vector2, lobos: int) -> void:
	var nivel: int = clampi(lobos, 0, 4)
	lienzo.draw_rect(Rect2(base + Vector2(-3, -13), Vector2(23, 16)), Color(0.08, 0.04, 0.05, 0.8))
	for i: int in 4:
		var a: Vector2 = base + Vector2(i * 5.0, 0)
		var b: Vector2 = a + Vector2(3.0, -10.0)
		lienzo.draw_line(a, b, ZARPAZO_BORDE, 4.0)
		lienzo.draw_line(a, b, COLOR_ZARPAZO[nivel] if i < nivel else ZARPAZO_APAGADO, 2.2)


func _al_proteger(bando: String, casilla: Vector2i) -> void:
	if combate.tablero.pasiva(bando) != "proteger_aleatoria" or oculta(casilla):
		return
	var sello := Fortaleza.new()
	capa_fx.add_child(sello)
	sello.formar(_centro_de(casilla))


# El Alquimista ha evolucionado una pieza: el resplandor verde del alambique.
func _al_evolucionar(bando: String, casilla: Vector2i) -> void:
	if combate.tablero.pasiva(bando) != "evolucion_gratis" or casilla == SIN_CASILLA or oculta(casilla):
		return
	Fx.destello(capa_fx, Rect2(origen(casilla) + Vector2(LADO * 0.2, -LADO * 0.6), Vector2(LADO * 0.6, LADO * 1.6)), Color(COLOR_ALQUIMIA, 0.6), 0.7)
	Fx.anillo(capa_fx, _centro_de(casilla), COLOR_ALQUIMIA, 46.0, 5.0, 0.7)
	Fx.estallido(capa_fx, _centro_de(casilla), COLOR_ALQUIMIA, 22, 130.0)


func _centro_de(c: Vector2i) -> Vector2:
	return origen(c) + Vector2(LADO / 2.0, LADO / 2.0)


func _texto(lienzo: Node2D, texto: String, centro: Vector2, color: Color) -> void:
	var tam: int = 14
	var ancho: float = FUENTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	lienzo.draw_string_outline(FUENTE, centro + Vector2(-ancho / 2.0, tam * 0.35), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0.08, 0.04, 0.05))
	lienzo.draw_string(FUENTE, centro + Vector2(-ancho / 2.0, tam * 0.35), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


# ------------------------------------------------------------ piezas

# 'rey' = id de la clase de rey (datos/reyes) cuando la pieza es un rey.
static func textura_de(p: Pieza, rey: String = "") -> Texture2D:
	var ruta: String = "res://assets/arte/piezas/%s_%s.png" % [p.tipo, p.bando]
	if p.es_rey() and rey != "" and rey != "estandar":
		ruta = "res://assets/arte/piezas/reyes/%s_%s.png" % [rey, p.bando]
	if not ResourceLoader.exists(ruta):
		push_warning("Sin sprite para %s" % ruta)
		return null
	return load(ruta) as Texture2D


func _rey_de(p: Pieza) -> String:
	if combate == null or not p.es_rey():
		return ""
	return String(combate.reyes.get(p.bando, ""))


# Hypnosis (gambit): las piezas de un rival que lo lleva se te ven como otra
# cosa (siempre la misma para cada pieza). Al que lo lleva no le engana.
const DISFRACES: Array[String] = ["peon", "caballo", "alfil", "torre", "reina", "lobo", "asesino", "baby_alfil"]


func _textura_vista(p: Pieza) -> Texture2D:
	if combate != null and not p.es_rey() and not p.es_objeto() and not p.bando in bandos_humanos \
			and combate.tablero.tiene_gambit(p.bando, "hypnosis"):
		var falsa := Pieza.new(DISFRACES[absi(hash(p.get_instance_id())) % DISFRACES.size()], p.bando)
		return textura_de(falsa)
	return textura_de(p, _rey_de(p))


# Donde apoya la pieza de 'c': en el centro, cerca del borde de abajo.
func pos_pieza(c: Vector2i) -> Vector2:
	return origen(c) + Vector2(LADO / 2.0, LADO - SUELO)


func _crear_sprite(c: Vector2i, p: Pieza) -> void:
	var s := Sprite2D.new()
	s.texture = _textura_vista(p)
	_encajar(s)
	s.position = pos_pieza(c)
	_capa_piezas.add_child(s)
	_sprites[c] = s


# Lo que se ve de cada dibujo (sin el aire transparente de alrededor), por
# textura. Se mira una vez.
static var _partes_visibles: Dictionary = {}   # ruta -> Rect2


static func parte_visible(tex: Texture2D) -> Rect2:
	var clave: String = tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if _partes_visibles.has(clave):
		return _partes_visibles[clave]
	var parte := Rect2(Vector2.ZERO, tex.get_size())
	var img: Image = tex.get_image()
	if img != null and not img.is_empty():
		var usada: Rect2i = img.get_used_rect()
		if usada.has_area():
			parte = Rect2(usada)
	_partes_visibles[clave] = parte
	return parte


# La escala de una pieza de ese tamano visible: la de siempre si cabe en la
# casilla; si no, la justa para que quepa.
static func escala_para(tamano_visible: Vector2) -> float:
	var alto: float = LADO - SUELO - TECHO
	var ancho: float = LADO - 2.0 * TECHO
	return minf(ESCALA_PIEZA, minf(alto / tamano_visible.y, ancho / tamano_visible.x))


# Escala el sprite para que quepa y lo apoya: su origen queda en la base de
# lo que se ve, en el centro de su caja (asi la y_sort ordena por la base).
func _encajar(s: Sprite2D) -> void:
	_parar_elevacion(s)
	Fx.parar_rebote(s)
	if s.texture == null:
		s.offset = Vector2.ZERO
		return
	var parte: Rect2 = parte_visible(s.texture)
	var e: float = escala_para(parte.size)
	s.scale = Vector2(e, e)
	s.offset = Vector2(0, s.texture.get_height() / 2.0 - parte.end.y)


# El offset deja libres la posicion de la jugada y la escala de los rebotes.
func _elevar(s: Sprite2D, levantar: bool) -> void:
	if s == null or s.texture == null:
		return
	_parar_elevacion(s)
	var parte: Rect2 = parte_visible(s.texture)
	var escala: float = escala_para(parte.size)
	var altura: float = minf(4.0, LADO - SUELO - parte.size.y * escala)
	var destino: float = s.texture.get_height() / 2.0 - parte.end.y
	if levantar:
		destino -= altura / escala
	var animacion := s.create_tween()
	s.set_meta("elevacion", animacion)
	animacion.tween_property(s, "offset:y", destino, 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _parar_elevacion(s: Sprite2D) -> void:
	if s.has_meta("elevacion"):
		var animacion: Tween = s.get_meta("elevacion")
		animacion.kill()
		s.remove_meta("elevacion")


# La pieza que coman en 'c' no cae hasta dentro de 'segundos' (le llega una
# flecha o un tajo: GolpesVista).
func retrasar_captura(c: Vector2i, segundos: float) -> void:
	_tarde[c] = segundos


# Las explosiones de este fotograma no se ven hasta dentro de 'segundos' (antes
# tiene que caer la moneda que las decide: FxCartas).
func retrasar_explosiones(segundos: float) -> void:
	_mecha = segundos
	set_deferred("_mecha", 0.0)


# Lo que le pase en este fotograma a la pieza de 'c' (helarse, cambiar o
# caer) no se ve hasta dentro de 'segundos'.
func retrasar_cambios(c: Vector2i, segundos: float) -> void:
	hielo.esperar(c, segundos)
	_tarde[c] = segundos
	_cambio_tarde[c] = segundos
	(func() -> void:
		_tarde.erase(c)
		_cambio_tarde.erase(c)).call_deferred()


# Llega antes que _al_mover: el sprite de 'c' aun es el de la victima.
func _al_capturar(c: Vector2i, p: Pieza, causa: TableroEstado.CausaBaja, direccion: Vector2i) -> void:
	var comida: Sprite2D = _sprites.get(c, null) as Sprite2D
	var espera: float = float(_tarde.get(c, 0.0))
	_tarde.erase(c)
	if comida == null:
		return
	_sprites.erase(c)
	if p.bando == Bando.NEGRAS and oculta(c):
		comida.queue_free()
		return
	if c in _bocas:
		FxBoca.crear(gambits, _centro_de(c), comida)
		return
	if causa != TableroEstado.CausaBaja.CAPTURA:
		if _ultima.size() == 2 and _ultima[1] == c and _fotograma_jugada == Engine.get_process_frames():
			espera = maxf(espera, DURACION_JUGADA)
		if espera > 0.0:
			var llegada := comida.create_tween()
			llegada.tween_interval(espera)
			llegada.tween_callback(_baja_por_efecto.bind(c, comida, causa, direccion))
		else:
			_baja_por_efecto(c, comida, causa, direccion)
		return
	var tw_c := comida.create_tween()
	if espera > 0.0:
		tw_c.tween_interval(espera)
	tw_c.set_parallel()
	tw_c.tween_property(comida, "modulate:a", 0.0, DURACION_JUGADA)
	tw_c.tween_property(comida, "scale", comida.scale * 1.25, DURACION_JUGADA)
	tw_c.chain().tween_callback(comida.queue_free)
	# chispas del color del que cae, cuando llega el que come
	var color: Color = Color(0.95, 0.9, 0.78) if p.bando == Bando.BLANCAS else Color(0.35, 0.2, 0.22)
	var capa: Node2D = capa_fx
	var centro: Vector2 = _centro_de(c)
	var tw := create_tween()
	tw.tween_interval(espera if espera > 0.0 else DURACION_JUGADA * 0.8)
	tw.tween_callback(func() -> void:
		Fx.estallido(capa, centro, color, 18, 240.0)
		Fx.estallido(capa, centro, COLOR_SANGRE, 8, 180.0)
		Fx.temblor(self, 4.0, 0.2))


func _baja_por_efecto(c: Vector2i, pieza: Sprite2D,
		causa: TableroEstado.CausaBaja, direccion: Vector2i) -> void:
	var centro: Vector2 = _centro_de(c)
	var copia := Sprite2D.new()
	copia.texture = pieza.texture
	_encajar(copia)
	copia.position = pos_pieza(c) - centro
	pieza.hide()
	pieza.queue_free()
	match causa:
		TableroEstado.CausaBaja.VENENO:
			Sonido.efecto("susurro", "", 0.65)
		TableroEstado.CausaBaja.SANGRADO:
			Sonido.efecto("latigazo", "", 0.6)
		TableroEstado.CausaBaja.CAIDA, TableroEstado.CausaBaja.CHOQUE:
			Sonido.efecto("capturar", "", 0.65)
	FxBaja.crear(capa_fx, centro, copia, causa, Vector2(direccion).normalized())


# Llega antes que _al_capturar: se lleva el sprite para partirlo.
func _al_explotar(c: Vector2i) -> void:
	var meteor: FxMeteor = _meteoritos_en_vuelo.get(c)
	if meteor != null:
		var victima: Sprite2D = _sprites.get(c)
		if victima != null:
			if not oculta(c):
				# Una copia quieta evita arrastrar la animación de la última jugada.
				var copia := Sprite2D.new()
				copia.texture = victima.texture
				_encajar(copia)
				copia.position = pos_pieza(c) - meteor.position
				copia.show_behind_parent = true
				meteor.add_child(copia)
				meteor.pieza = copia
			_sprites.erase(c)
			victima.hide()
			victima.queue_free()
		return
	if oculta(c):
		return
	var s: Sprite2D = _sprites.get(c, null) as Sprite2D
	_sprites.erase(c)
	if _mecha > 0.0 and s != null:
		var espera := s.create_tween()
		espera.tween_interval(_mecha)
		espera.tween_callback(_estallar.bind(c, s))
		return
	_estallar(c, s)


func _estallar(c: Vector2i, s: Sprite2D) -> void:
	# Exitum ya sonó una vez para toda la explosión.
	if not gambits.sonando_exitum():
		Sonido.efecto("capturar")
	FxExplosion.crear(capa_fx, _centro_de(c), s)
	Fx.temblor(self, 8.0, 0.3)


func _al_mover(desde: Vector2i, hasta: Vector2i) -> void:
	var s: Sprite2D = _sprites.get(desde, null) as Sprite2D
	_sprites.erase(desde)
	if s != null:
		_sprites[hasta] = s
		var t: TableroEstado = combate.tablero
		var seguida: bool = _ultima.size() == 2 and _ultima[1] == desde and _fotograma_jugada == Engine.get_process_frames()
		if seguida and t.terreno.get(desde, "") == "hielo":
			# acaba de llegar al hielo y resbala: derrapa cuando llega
			FxResbalon.crear(hielo, s, pos_pieza(desde), pos_pieza(hasta), DURACION_JUGADA)
			_ultima = [desde, hasta]
			queue_redraw()
			return
		var tw := s.create_tween()
		if t.cruce != SIN_CASILLA:
			# en linea por un portal: entra, sale por el gemelo y sigue
			_hasta(tw, s, t.cruce, DURACION_JUGADA * 0.6)
			_por_portal(tw, s, t.cruce, t.portales[t.cruce])
			_hasta(tw, s, hasta, DURACION_JUGADA * 0.6)
		elif t.portales.get(desde, SIN_CASILLA) == hasta:
			# acaba en un portal: cuando llega, pasa al gemelo
			tw.tween_interval(DURACION_JUGADA)
			_por_portal(tw, s, desde, hasta)
		else:
			_hasta(tw, s, hasta, DURACION_JUGADA)
		Fx.rebote(s, DURACION_JUGADA)
	_ultima = [desde, hasta]
	_fotograma_jugada = Engine.get_process_frames()
	queue_redraw()


func _hasta(tw: Tween, s: Sprite2D, c: Vector2i, segundos: float) -> void:
	tw.tween_property(s, "position", pos_pieza(c), segundos).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# La pieza se hunde en el portal 'entra' y brota del 'sale', cada uno con
# una onda del color de su pareja.
func _por_portal(tw: Tween, s: Sprite2D, entra: Vector2i, sale: Vector2i) -> void:
	var color: Color = ArteCampo.PORTALES[int(_parejas.get(entra, 0)) % ArteCampo.PORTALES.size()]
	tw.tween_callback(func() -> void:
		Fx.anillo(capa_fx, _centro_de(entra), color, 34.0, 4.0, 0.35)
		FxTeletransporte.crear(capa_fx, _centro_de(entra), "salida"))
	tw.tween_property(s, "modulate:a", 0.0, FxTeletransporte.SALIDA)
	tw.tween_callback(func() -> void:
		s.position = pos_pieza(sale)
		Fx.anillo(capa_fx, _centro_de(sale), color, 34.0, 4.0, 0.35)
		FxTeletransporte.crear(capa_fx, _centro_de(sale), "llegada"))
	tw.tween_property(s, "modulate:a", 1.0, FxTeletransporte.LLEGADA)


# Turbatio: las piezas se van y vuelven teletransportadas, no se retiran
# ni se despliegan (lo dicen _al_retirar y _al_poner).
func _al_barajar(casillas: Array[Vector2i]) -> void:
	gambits.activado.emit(combate.turno.bando, "turbatio")
	_barajadas = casillas.duplicate()
	set_deferred("_barajadas", [] as Array[Vector2i])
	if casillas.any(func(c: Vector2i) -> bool: return not oculta(c)):
		Sonido.efecto("gambit_dispersion")
		var actual: Combate = combate
		var sonido := create_tween()
		sonido.tween_interval(FxTeletransporte.SALIDA)
		sonido.tween_callback(func() -> void:
			if combate == actual:
				Sonido.efecto("gambit_reunion"))


# Tabula Possesum va a comerse o a devolver la pieza de 'c' (lo dicen
# _al_capturar y _al_poner).
func abrir_boca(c: Vector2i) -> void:
	_bocas = [c]
	set_deferred("_bocas", [] as Array[Vector2i])


func _al_retirar(c: Vector2i, _p: Pieza) -> void:
	var s: Sprite2D = _sprites.get(c, null) as Sprite2D
	if s == null:
		return
	_sprites.erase(c)
	if c in _barajadas:
		if not oculta(c):
			FxTeletransporte.crear(capa_fx, _centro_de(c), "salida")
		var sale := s.create_tween()
		sale.tween_property(s, "modulate:a", 0.0, FxTeletransporte.SALIDA)
		sale.tween_callback(s.queue_free)
		return
	var tw := s.create_tween()
	tw.tween_property(s, "modulate", Color(COLOR_AVISO, 0.0), 0.4)
	tw.tween_callback(s.queue_free)
	Fx.estallido(capa_fx, _centro_de(c), COLOR_AVISO, 14, 120.0)


func _al_poner(c: Vector2i, p: Pieza) -> void:
	if _sprites.has(c):
		(_sprites[c] as Sprite2D).queue_free()
	_crear_sprite(c, p)
	var s: Sprite2D = _sprites[c]
	s.modulate.a = 0.0
	if c in _barajadas:
		if not oculta(c):
			FxTeletransporte.crear(capa_fx, _centro_de(c), "llegada", FxTeletransporte.SALIDA)
		var llega := s.create_tween()
		llega.tween_interval(FxTeletransporte.SALIDA)
		llega.tween_property(s, "modulate:a", 1.0, FxTeletransporte.LLEGADA)
		return
	gambits.disfrazar(c, p)
	if c in _bocas:
		# brota de la boca: crece y sube hasta su sitio
		if not oculta(c):
			FxBoca.crear(gambits, _centro_de(c))
		var escala: Vector2 = s.scale
		s.scale = escala * 0.25
		s.position.y -= LADO * 0.25
		var brota := s.create_tween()
		brota.tween_interval(FxBoca.DURACION * 0.3)
		brota.tween_property(s, "modulate:a", 1.0, 0.1)
		brota.parallel().tween_property(s, "scale", escala, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		brota.parallel().tween_property(s, "position", pos_pieza(c), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		return
	if cae_desde == SIN_CAIDA:
		s.position.y -= 12
	else:
		s.position = cae_desde
		s.modulate.a = 1.0
		cae_desde = SIN_CAIDA
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "modulate:a", 1.0, DURACION_JUGADA)
	tw.tween_property(s, "position", pos_pieza(c), DURACION_JUGADA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Fx.rebote(s, DURACION_JUGADA)
	# aparece con una onda del color de su rareza; las buenas, con chispas
	var def: PiezaDef = Catalogo.pieza(p.tipo)
	var rareza: String = def.rareza if def != null else Rareza.COMUN
	var color: Color = Rareza.COLOR.get(rareza, Color.WHITE)
	Fx.anillo(capa_fx, _centro_de(c), color, 38.0)
	if Rareza.indice(rareza) >= Rareza.indice(Rareza.EPICA):
		Fx.estallido(capa_fx, _centro_de(c), color, 20, 150.0)
	queue_redraw()


func _al_coronar(c: Vector2i, p: Pieza, coronacion: bool = true) -> void:
	var s: Sprite2D = sprite_en(c)
	if _cambio_tarde.has(c) and s != null:
		var espera := s.create_tween()
		espera.tween_interval(_cambio_tarde[c])
		espera.tween_callback(func() -> void:
			if sprite_en(combate.tablero.casilla_de(p)) == s:
				_vestir_cambio(combate.tablero.casilla_de(p), p, coronacion))
		return
	_vestir_cambio(c, p, coronacion)


func _vestir_cambio(c: Vector2i, p: Pieza, coronacion: bool) -> void:
	# Las cartas ya presentan sus cambios con su propio color y tiempo.
	if coronacion and not oculta(c):
		Fx.anillo(capa_fx, _centro_de(c), COLOR_ORO, 48.0, 5.0, 0.6)
		Fx.estallido(capa_fx, _centro_de(c), COLOR_ORO, 22, 170.0)
		Fx.destello(capa_fx, Rect2(origen(c), Vector2(LADO, LADO)), Color(COLOR_ORO, 0.55))
	elif not oculta(c):
		Fx.estallido(capa_fx, _centro_de(c), COLOR_ORO, 6, 65.0)
	var s: Sprite2D = sprite_en(c)
	if s != null:
		s.texture = _textura_vista(p)
		_encajar(s)   # la nueva puede ser mas alta (el arconte)
		Fx.rebote(s, DURACION_JUGADA)


# La tormenta cierra un anillo: las casillas se iluminan de morado y el
# tablero tiembla.
func _al_caer_anillo(_a: int, casillas: Array[Vector2i]) -> void:
	for c: Vector2i in casillas:
		Fx.destello(capa_fx, Rect2(origen(c), Vector2(LADO, LADO)), Color(COLOR_AVISO, 0.7), 0.6)
	Fx.temblor(self, 8.0, 0.4)
	queue_redraw()


func _al_caer_meteorito(c: Vector2i) -> void:
	gambits.activado.emit(combate.turno.bando, "meteor")
	var fx := FxMeteor.new()
	fx.name = "Meteorito"
	fx.position = _centro_de(c)
	fx.impacto.connect(_al_impactar_meteorito.bind(c))
	_meteoritos_en_vuelo[c] = fx
	capa_fx.add_child(fx)


func _al_impactar_meteorito(pieza: Sprite2D, c: Vector2i) -> void:
	_meteoritos_en_vuelo.erase(c)
	queue_redraw()
	Sonido.efecto("meteorito")
	Fx.destello(capa_fx, Rect2(origen(c), Vector2(LADO, LADO)), Color(COLOR_BOMBA, 0.8), 0.5)
	FxExplosion.crear(capa_fx, _centro_de(c), pieza, FxExplosion.GRANDE)
	Fx.anillo(capa_fx, _centro_de(c), COLOR_BOMBA, 70.0, 6.0, 0.5)
	Fx.temblor(self, 10.0, 0.4)


# El volcan: arde cada casilla avisada.
func _al_erupcionar(casillas: Array[Vector2i]) -> void:
	for c: Vector2i in casillas:
		Fx.destello(capa_fx, Rect2(origen(c), Vector2(LADO, LADO)), Color(COLOR_BOMBA, 0.8), 0.5)
		Fx.estallido(capa_fx, _centro_de(c), COLOR_BOMBA, 18, 180.0)
	Fx.temblor(self, 8.0, 0.4)
	queue_redraw()


# Al ganar: chispas doradas por todo el tablero.
func celebrar() -> void:
	var tam: Vector2 = tamano()
	for i: int in 6:
		var pos := Vector2(randf_range(0.15, 0.85) * tam.x, randf_range(0.15, 0.85) * tam.y)
		var tw := create_tween()
		tw.tween_interval(i * 0.15)
		tw.tween_callback(func() -> void: Fx.estallido(capa_fx, pos, COLOR_ORO, 24, 200.0))

