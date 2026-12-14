extends Node

# =========================================================
#  AJUSTES (autoload): lo que se elige en Opciones y sobrevive entre partidas.
#  Va en su propio fichero (user://ajustes.cfg), no en el guardado de la run:
#  el idioma no se pierde al empezar otra run ni al borrar el progreso.
#
#  El idioma por defecto es el castellano, aunque el sistema este en ingles:
#  si nadie dice nada, Godot coge el idioma del sistema.
# =========================================================

signal idioma_cambiado(codigo: String)

const RUTA := "user://ajustes.cfg"
const IDIOMAS := {"es": "ESPAÑOL", "en": "ENGLISH"}   # cada uno en su idioma
const IDIOMA_DEFECTO := "es"

var idioma: String = IDIOMA_DEFECTO
var pantalla_completa: bool = true


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA) == OK:
		idioma = String(cfg.get_value("general", "idioma", IDIOMA_DEFECTO))
		pantalla_completa = bool(cfg.get_value("general", "pantalla_completa", true))
	if not IDIOMAS.has(idioma):
		idioma = IDIOMA_DEFECTO
	TranslationServer.set_locale(idioma)
	_aplicar_pantalla()


func poner_pantalla_completa(si: bool) -> void:
	pantalla_completa = si
	_aplicar_pantalla()
	guardar()


func _aplicar_pantalla() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if pantalla_completa else DisplayServer.WINDOW_MODE_WINDOWED)


func poner_idioma(codigo: String) -> void:
	if not IDIOMAS.has(codigo) or codigo == idioma:
		return
	idioma = codigo
	TranslationServer.set_locale(codigo)
	guardar()
	idioma_cambiado.emit(codigo)


func guardar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("general", "idioma", idioma)
	cfg.set_value("general", "pantalla_completa", pantalla_completa)
	cfg.save(RUTA)
