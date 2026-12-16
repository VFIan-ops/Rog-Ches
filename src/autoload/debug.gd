extends Node

# =========================================================
#  DEBUG (autoload)
#  El Inspector de MenuPrincipal configura estas opciones en una sesión
#  iniciada desde el editor. Todas usan un perfil de progreso de pruebas.
# =========================================================

var activo: bool = OS.has_feature("editor") and OS.is_debug_build()

var rey_jugador: String = ""
var rey_rival: String = ""
var ganar_al_instante: bool = false
var oro_extra: int = 0


func configurar(ganar: bool, desbloquear: bool, oro: int) -> void:
	if not activo:
		return
	ganar_al_instante = ganar
	oro_extra = maxi(0, oro)
	if (ganar or desbloquear or oro_extra > 0) and Progreso.ruta == Progreso.RUTA_NORMAL:
		Progreso.ruta = "user://progreso_desarrollo.save"
		Progreso.reiniciar()
		Progreso.cargado = false
	if not Progreso.cargado:
		Progreso.cargar()
	if desbloquear:
		Progreso.desbloquear_para_pruebas()
		Progreso.guardar()


func _ready() -> void:
	if not activo:
		_apagar_todo()


func _apagar_todo() -> void:
	rey_jugador = ""
	rey_rival = ""
	ganar_al_instante = false
	oro_extra = 0
