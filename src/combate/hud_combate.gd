class_name HudCombate
extends CanvasLayer

# El panel de la izquierda (ronda, de quien es el turno, que movimientos
# quedan y el boton de fin de turno), los mensajes que cruzan el tablero y el
# cartel del final. Los nodos estan puestos en combate.tscn: aqui solo se
# rellenan.

signal fin_turno_pulsado
signal otra_partida_pulsada

@onready var _ronda: Label = %Ronda
@onready var _quien: Label = %Quien
@onready var _movs: Label = %Movimientos
@onready var _fin_turno: Button = %FinTurno
@onready var _mensaje: Label = %Mensaje
@onready var _final: Control = %Final
@onready var _final_txt: Label = %FinalTexto
@onready var _otra: Button = %OtraPartida

var combate: Combate
var bandos_humanos: Array[String] = [Bando.BLANCAS]
var _tw_msg: Tween


func _ready() -> void:
	_fin_turno.pressed.connect(func() -> void: fin_turno_pulsado.emit())
	_otra.pressed.connect(func() -> void: otra_partida_pulsada.emit())
	_mensaje.modulate.a = 0.0
	_final.hide()


func montar(c: Combate) -> void:
	combate = c
	_final.hide()
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: refrescar())
	c.jugada_hecha.connect(func(_d: Vector2i, _h: Vector2i, _p: Pieza) -> void: refrescar())
	refrescar()


func refrescar() -> void:
	if combate == null:
		return
	var t: Turno = combate.turno
	_ronda.text = tr("RONDA %d") % t.numero
	var humano: bool = t.bando in bandos_humanos
	if bandos_humanos.size() > 1:
		_quien.text = tr("TURNO DE LAS BLANCAS") if t.bando == Bando.BLANCAS else tr("TURNO DE LAS NEGRAS")
	else:
		_quien.text = tr("TU TURNO") if humano else tr("TURNO DEL RIVAL")
	_movs.text = "%s: %d\n%s: %s\n%s: %d" % [
		tr("NORMAL"), t.normales,
		tr("INFANTERÍA"), "1" if t.infanteria_libre else "0",
		tr("EXTRA"), t.extras,
	]
	if t.extras_caballo > 0:
		_movs.text += "\n%s: %d" % [tr("EXTRA DE CABALLO"), t.extras_caballo]
	# la cuenta de la pasiva de tu rey (carga 1/3, sed de sangre 2/3...)
	var mio: String = bandos_humanos[0]
	var cuenta: Array = Reyes.medidor(combate, mio)
	if not cuenta.is_empty():
		var def: ReyDef = Catalogo.rey(String(combate.reyes[mio]))
		_movs.text += "\n%s: %d/%d" % [tr(def.nombre).to_upper(), cuenta[0], cuenta[1]]
	_fin_turno.disabled = not humano or combate.acabado


func mensaje(texto: String, segundos: float = 1.2) -> void:
	_mensaje.text = tr(texto)
	if _tw_msg != null and _tw_msg.is_valid():
		_tw_msg.kill()
	_mensaje.modulate.a = 1.0
	_tw_msg = create_tween()
	_tw_msg.tween_interval(segundos)
	_tw_msg.tween_property(_mensaje, "modulate:a", 0.0, 0.35)


func final(texto: String, boton: String = "OTRA PARTIDA") -> void:
	_final_txt.text = texto
	_otra.text = tr(boton)
	_final.show()
	_fin_turno.disabled = true
