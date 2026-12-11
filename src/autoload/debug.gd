extends Node

# =========================================================
#  DEBUG (autoload)
#  Todos los interruptores de prueba viven aqui y NO como @export en las
#  escenas: un @export no se ve jugando y es facil que se cuele activado
#  en una build. Aqui, en una build exportada (OS.is_debug_build() == false)
#  se apagan todos solos.
# =========================================================

var activo: bool = OS.is_debug_build()

# Interruptores (anadir aqui, nunca en una escena)
var rey_jugador: String = ""
var rey_rival: String = ""
var ganar_al_instante: bool = false


func _ready() -> void:
	if not activo:
		_apagar_todo()


func _apagar_todo() -> void:
	rey_jugador = ""
	rey_rival = ""
	ganar_al_instante = false
