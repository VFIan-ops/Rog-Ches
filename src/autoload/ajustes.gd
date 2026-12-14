extends Node

# =========================================================
#  AJUSTES (autoload): lo que se elige en Opciones y sobrevive entre partidas.
#  Va en su propio fichero (user://ajustes.cfg), no en el guardado de la run:
#  el idioma no se pierde al empezar otra run ni al borrar el progreso.
#
#  El idioma por defecto es el castellano, aunque el sistema este en ingles:
#  si nadie dice nada, Godot coge el idioma del sistema.
#
#  VOLUMEN: volumen_efectos y volumen_musica, de 0 a 1. Los aplica el
#  autoload Audio a sus buses.
#  TEMBLOR: si el tablero tiembla con capturas, jaques y tormenta
#  (Fx.temblores).
# =========================================================

signal idioma_cambiado(codigo: String)

const RUTA := "user://ajustes.cfg"
var ruta: String = RUTA   # las pruebas guardan en otro (correr_pruebas.gd)
const IDIOMAS := {"es": "ESPAÑOL", "en": "ENGLISH"}   # cada uno en su idioma
const IDIOMA_DEFECTO := "es"

var idioma: String = IDIOMA_DEFECTO
var pantalla_completa: bool = true
var volumen_efectos: float = 0.8
var volumen_musica: float = 0.7
var temblor: bool = true


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA) == OK:
		idioma = String(cfg.get_value("general", "idioma", IDIOMA_DEFECTO))
		pantalla_completa = bool(cfg.get_value("general", "pantalla_completa", true))
		volumen_efectos = clampf(float(cfg.get_value("audio", "efectos", 0.8)), 0.0, 1.0)
		volumen_musica = clampf(float(cfg.get_value("audio", "musica", 0.7)), 0.0, 1.0)
		temblor = bool(cfg.get_value("general", "temblor", true))
	Fx.temblores = temblor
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


func poner_temblor(si: bool) -> void:
	temblor = si
	Fx.temblores = si
	guardar()


func poner_volumen_efectos(v: float) -> void:
	volumen_efectos = clampf(v, 0.0, 1.0)
	Sonido.poner_volumen("Efectos", volumen_efectos)
	guardar()


func poner_volumen_musica(v: float) -> void:
	volumen_musica = clampf(v, 0.0, 1.0)
	Sonido.poner_volumen("Musica", volumen_musica)
	guardar()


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
	cfg.set_value("general", "temblor", temblor)
	cfg.set_value("audio", "efectos", volumen_efectos)
	cfg.set_value("audio", "musica", volumen_musica)
	cfg.save(ruta)
