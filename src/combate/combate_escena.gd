extends Node2D

# =========================================================
#  La escena de combate: monta un Combate, lo enseña con TableroVista y
#  HudCombate y traduce lo que pasa en mensajes.
#
#  RIVAL PROVISIONAL: hasta la IA (fase 5) las negras juegan una jugada legal
#  al azar. Con rival_al_azar = false se juega a dos (los dos bandos con el
#  raton), util para probar reglas a mano.
# =========================================================

@export var rival_al_azar: bool = true
@export var pausa_rival: float = 0.45

var combate: Combate

@onready var tablero: TableroVista = $Tablero
@onready var hud: HudCombate = $HUD


func _ready() -> void:
	hud.fin_turno_pulsado.connect(_fin_turno)
	hud.otra_partida_pulsada.connect(nueva_partida)
	nueva_partida()


func nueva_partida(montaje: TableroEstado = null) -> void:
	var humanos: Array[String] = [Bando.BLANCAS]
	if not rival_al_azar:
		humanos.append(Bando.NEGRAS)
	combate = Combate.new(montaje if montaje != null else Montajes.clasico())
	tablero.bandos_humanos = humanos
	hud.bandos_humanos = humanos
	tablero.montar(combate)
	hud.montar(combate)
	combate.turno_cambiado.connect(_al_cambiar_turno)
	combate.jugada_hecha.connect(_al_jugar)
	combate.coronada.connect(func(_c: Vector2i, _p: Pieza) -> void: hud.mensaje("PEÓN CORONADO"))
	combate.ahogado.connect(_al_ahogarse)
	combate.terminado.connect(_al_terminar)
	combate.tormenta.aviso.connect(func(_a: int) -> void: hud.mensaje("LA TORMENTA AVANZA"))
	combate.tormenta.anillo_caido.connect(func(_a: int, _cs: Array[Vector2i]) -> void: hud.mensaje("EL TABLERO SE CIERRA"))
	# Centrado en la pantalla, a la derecha del panel
	var vista: Vector2 = get_viewport_rect().size
	tablero.position = ((vista - tablero.tamano()) / 2.0).round() + Vector2(80, 0)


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
	while not este.acabado and not este.turno.bando in tablero.bandos_humanos:
		await get_tree().create_timer(pausa_rival).timeout
		if este != combate or este.acabado:
			return   # se empezo otra partida mientras esperaba
		var opciones: Array = []
		for desde: Vector2i in este.tablero.casillas_de(este.turno.bando):
			for hasta: Vector2i in este.jugadas(desde):
				opciones.append([desde, hasta])
		if opciones.is_empty():
			este.terminar_turno()
		else:
			var j: Array = opciones.pick_random()
			este.jugar(j[0], j[1])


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
