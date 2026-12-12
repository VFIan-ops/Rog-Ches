extends Node2D

# =========================================================
#  La escena de combate: monta un Combate, lo enseña con TableroVista y
#  HudCombate y traduce lo que pasa en mensajes.
#
#  Se empieza con los reyes solos: lo demas se compra en la tienda (derecha)
#  y se despliega desde el inventario (izquierda) junto al rey.
#
#  EL RIVAL: las negras las juega IARival (src/core/ia_rival.gd), con pausas
#  para que se vea lo que hace. Con rival_al_azar = false no juega nadie por
#  ellas: se juega a dos con el raton, util para probar reglas a mano.
# =========================================================

@export var rival_al_azar: bool = true
@export var pausa_rival: float = 0.45
@export var dificultad: IARival.Dificultad = IARival.Dificultad.NORMAL

var combate: Combate
var ia: IARival

@onready var tablero: TableroVista = $Tablero
@onready var hud: HudCombate = $HUD
@onready var tienda: PanelTienda = $HUD/Tienda
@onready var inventario: PanelInventario = $HUD/Panel/Margen/Columna/Inventario


func _ready() -> void:
	hud.fin_turno_pulsado.connect(_fin_turno)
	hud.otra_partida_pulsada.connect(nueva_partida)
	inventario.elegido.connect(_al_elegir_inventario)
	inventario.aviso.connect(func(t: String) -> void: hud.mensaje(t))
	tienda.aviso.connect(func(t: String) -> void: hud.mensaje(t))
	tablero.despliegue_cancelado.connect(func() -> void: inventario.soltar())
	nueva_partida()


func nueva_partida(montaje: TableroEstado = null) -> void:
	var humanos: Array[String] = [Bando.BLANCAS]
	if not rival_al_azar:
		humanos.append(Bando.NEGRAS)
	combate = Combate.new(montaje if montaje != null else Montajes.inicio())
	ia = IARival.new(dificultad)
	ia.preparar(combate)
	tablero.bandos_humanos = humanos
	hud.bandos_humanos = humanos
	tablero.montar(combate)
	hud.montar(combate)
	tienda.montar(combate)
	inventario.montar(combate)
	combate.turno_cambiado.connect(_al_cambiar_turno)
	combate.jugada_hecha.connect(_al_jugar)
	combate.coronada.connect(func(_c: Vector2i, _p: Pieza) -> void: hud.mensaje("PEÓN CORONADO"))
	combate.ahogado.connect(_al_ahogarse)
	combate.terminado.connect(_al_terminar)
	combate.tormenta.aviso.connect(func(_a: int) -> void: hud.mensaje("LA TORMENTA AVANZA"))
	combate.tormenta.anillo_caido.connect(func(_a: int, _cs: Array[Vector2i]) -> void: hud.mensaje("EL TABLERO SE CIERRA"))
	combate.desplegada.connect(func(_c: Vector2i, _p: Pieza) -> void: hud.refrescar())
	combate.aviso.connect(func(texto: String, _b: String) -> void: hud.mensaje(texto))
	combate.accion_hecha.connect(func(_d: Vector2i, _o: Vector2i, _t: String) -> void: hud.refrescar())
	# Centrado entre el panel de la izquierda y la tienda
	var vista: Vector2 = get_viewport_rect().size
	var centro := Vector2(586, vista.y / 2.0)
	tablero.position = (centro - tablero.tamano() / 2.0).round()
	combate.empezar()


func _al_elegir_inventario(indice: int) -> void:
	tablero.preparar_despliegue(indice)
	if indice >= 0 and tablero.casillas_despliegue().is_empty() and combate.economia.puede_desplegar_mas(combate.turno.bando):
		hud.mensaje("NO HAY SITIO PARA DESPLEGAR")
	elif indice >= 0 and not tablero.casillas_despliegue().is_empty():
		hud.mensaje("ELIGE UNA CASILLA JUNTO A TU REY", 0.8)


func _fin_turno() -> void:
	if combate.turno.bando in tablero.bandos_humanos:
		combate.terminar_turno()


func _al_jugar(_desde: Vector2i, hasta: Vector2i, _comida: Pieza) -> void:
	if combate.acabado:
		return
	var p: Pieza = combate.tablero.pieza_en(hasta)
	if p == null or not Movimientos.en_jaque(combate.tablero, Bando.contrario(p.bando)):
		return
	# La senal llega antes de que Combate cierre el turno por el jaque.
	if p.bando in combate.jaque_cierra_turno_de and p.bando in tablero.bandos_humanos:
		hud.mensaje("JAQUE: TERMINA TU TURNO")
	else:
		hud.mensaje("JAQUE")


func _al_cambiar_turno(_n: int, bando: String) -> void:
	if rival_al_azar and not bando in tablero.bandos_humanos and not combate.acabado:
		_mover_rival()


func _al_ahogarse(bando: String) -> void:
	if bando in tablero.bandos_humanos:
		hud.mensaje("AHOGADO\nNO PUEDES MOVER: PASA EL TURNO", 2.0)
	else:
		hud.mensaje("AHOGADO\nEL RIVAL NO PUEDE MOVER", 1.5)


func _mover_rival() -> void:
	var este: Combate = combate
	if not await _esperar(este):
		return
	ia.comprar(este)
	if ia.desplegar(este) > 0 and not await _esperar(este):
		return
	while not este.acabado and not este.turno.bando in tablero.bandos_humanos:
		if not await _esperar(este):
			return
		var j: Array = ia.elegir_jugada(este)
		if j.is_empty() or not IARival.hacer(este, j):
			if este.cadena != Vector2i(-1, -1):
				este.terminar_cadena()
			else:
				este.terminar_turno()


# Pausa para que se vea al rival. false si mientras tanto se acabo la
# partida o se empezo otra.
func _esperar(este: Combate) -> bool:
	await get_tree().create_timer(pausa_rival).timeout
	return este == combate and not este.acabado


func _al_terminar(ganador: String, motivo: String) -> void:
	var titulo: String
	if ganador == "":
		titulo = tr("TABLAS")
	elif rival_al_azar:
		titulo = tr("HAS GANADO") if ganador in tablero.bandos_humanos else tr("HAS PERDIDO")
	else:
		titulo = tr("GANAN LAS BLANCAS") if ganador == Bando.BLANCAS else tr("GANAN LAS NEGRAS")
	var sub: String = ""
	match motivo:
		Combate.MOTIVO_MATE:
			sub = tr("JAQUE MATE")
		Combate.MOTIVO_TORMENTA:
			sub = tr("LA TORMENTA SE LO HA LLEVADO")
	hud.final(titulo + ("\n" + sub if sub != "" else ""))
