class_name ArrastrePieza
extends Node2D

# =========================================================
#  ARRASTRAR LAS PIEZAS con el raton o el dedo: una del inventario hasta la
#  casilla donde se despliega (o hasta VENDER), y una del tablero hasta su
#  jugada. Es otra forma de hacer lo mismo que tocando y tocando: al empezar
#  la elige y al soltarla pulsa la casilla de debajo, con las mismas guardas.
#
#  Hasta que el raton no se aparta UMBRAL del sitio donde apreto sigue siendo
#  un toque. Soltarla donde no vale la devuelve a su sitio y no gasta nada.
#  Como se ve en la mano, al caer y al volver es cosa de FxArrastre.
# =========================================================

signal cogida

const UMBRAL := 8.0
const NADA := Vector2i(-1, -1)

var tablero: TableroVista
var inventario: PanelInventario
var hueco: int = -1               # de donde viene: un hueco del inventario...
var casilla: Vector2i = NADA      # ...o una casilla del tablero
var arrastrando: bool = false
var _desde := Vector2.ZERO        # donde se apreto
var _pieza: Sprite2D              # la del tablero
var _mano: FxArrastre


func _init(p_tablero: TableroVista, p_inventario: PanelInventario) -> void:
	name = "Arrastre"
	tablero = p_tablero
	inventario = p_inventario
	_mano = FxArrastre.new(p_tablero)
	add_child(_mano)
	tablero.apretada.connect(func(c: Vector2i) -> void: _preparar(-1, c))
	inventario.apretada.connect(func(i: int) -> void: _preparar(i, NADA))


func _preparar(p_hueco: int, p_casilla: Vector2i) -> void:
	cancelar()
	hueco = p_hueco
	casilla = p_casilla


# La suelta donde estaba.
func cancelar() -> void:
	if arrastrando:
		_devolver()
	_olvidar()


func _olvidar() -> void:
	arrastrando = false
	hueco = -1
	casilla = NADA
	_pieza = null
	tablero.con_pieza_en_mano(false)


func _input(ev: InputEvent) -> void:
	var b := ev as InputEventMouseButton
	if b != null and b.button_index == MOUSE_BUTTON_LEFT and b.pressed:
		_desde = b.position   # si es sobre una pieza, ahora llega 'apretada'
	elif hueco < 0 and casilla == NADA:
		return
	elif ev is InputEventMouseMotion:
		mover((ev as InputEventMouseMotion).position)
	elif b != null and b.button_index == MOUSE_BUTTON_LEFT:
		soltar(b.position)


# El raton, a ese punto de la pantalla.
func mover(punto: Vector2) -> void:
	if not arrastrando:
		if punto.distance_to(_desde) < UMBRAL:
			return
		if not _empezar():
			_olvidar()
			return
	if not _sigue_elegida():
		cancelar()
		return
	_mano.llevar(punto)
	var c: Vector2i = tablero.casilla_en(tablero.a_local(punto))
	tablero.mirar(c)
	var color: Color = MarcasCasilla.CIELO if hueco >= 0 else (MarcasCasilla.ROJO if tablero.captura_en(c) else MarcasCasilla.ORO)
	if _mano.suelo.apuntar(c if _vale(c) else NADA, color):
		Sonido.efecto("encima", "", 0.3)


func soltar(punto: Vector2) -> void:
	if not arrastrando or not _sigue_elegida():
		cancelar()
		return
	var c: Vector2i = tablero.casilla_en(tablero.a_local(punto))
	if hueco >= 0:
		# en su propio hueco la suelta el boton, como al volver a pulsarlo
		var vender: Rect2 = inventario.boton_vender().get_global_rect()
		if inventario.boton_vender().is_visible_in_tree() and vender.has_point(punto):
			_mano.vender(vender.get_center())
			inventario.vender(hueco)
			inventario.en_mano(-1)
		elif _vale(c):
			tablero.cae_desde = _mano.desde_donde_cae()
			_mano.caer(c)
			tablero.pulsar(c)
			tablero.cae_desde = TableroVista.SIN_CAIDA
			inventario.en_mano(-1)
		else:
			_devolver()
			if not inventario.huecos_de("piezas")[hueco].get_global_rect().has_point(punto):
				inventario.soltar()
	elif _vale(c):
		_mano.soltar_del_todo()
		tablero.pulsar(c)
		if tablero.sprite_en(casilla) == _pieza:
			_devolver()   # una accion sin moverse, como disparar
		else:
			_mano.caer(c)
	else:
		_devolver()
		if c != casilla:
			tablero.dejar_pieza()
	_olvidar()


func _vale(c: Vector2i) -> bool:
	return c in tablero.casillas_despliegue() if hueco >= 0 else tablero.vale_soltar(c)


# La elige, si no lo estaba ya. false si no se puede mover.
func _empezar() -> bool:
	if hueco >= 0:
		if not inventario.elegir(hueco):
			return false
		_mano.coger_del_inventario(inventario.textura_de(hueco), inventario.rareza_de(hueco), _desde)
		inventario.en_mano(hueco)
	else:
		if tablero.seleccion != casilla:
			tablero.pulsar(casilla)
		_pieza = tablero.sprite_en(casilla)
		if tablero.seleccion != casilla or _pieza == null:
			return false
		_mano.coger_del_tablero(_pieza, casilla, tablero.rareza_en(casilla), _desde)
	arrastrando = true
	tablero.con_pieza_en_mano(true)
	cogida.emit()
	return true


# Un clic derecho, una tecla o el fin del turno la dejan a mitad.
func _sigue_elegida() -> bool:
	if hueco >= 0:
		return inventario.seleccion == hueco
	return is_instance_valid(_pieza) and tablero.seleccion == casilla


# Por el aire a su casilla o a su hueco.
func _devolver() -> void:
	if hueco < 0:
		_mano.volver_a_casilla(casilla)
		return
	var centro: Vector2 = inventario.huecos_de("piezas")[hueco].get_global_rect().get_center()
	_mano.volver_al_hueco(centro, inventario.en_mano.bind(-1))


# Aunque el raton este quieto: se acaba el turno con ella en la mano.
func _process(_delta: float) -> void:
	if arrastrando and not _sigue_elegida():
		cancelar()
