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
#  TECLAS: la de cada atajo del combate (AtajosCombate), cambiables en
#  Opciones > CONTROLES. Cada tecla hace una sola cosa: dar a una accion la
#  tecla de otra las intercambia. Esc no se puede coger (es la pausa).
# =========================================================

signal idioma_cambiado(codigo: String)
signal teclas_cambiadas

const RUTA := "user://ajustes.cfg"
var ruta: String = RUTA   # las pruebas guardan en otro (correr_pruebas.gd)
const IDIOMAS := {
	"es": "Español", "en": "English", "fr": "Français", "pt": "Português",
	"it": "Italiano", "de": "Deutsch", "nl": "Nederlands", "sv": "Svenska",
}
const IDIOMA_DEFECTO := "es"

var idioma: String = IDIOMA_DEFECTO
var idioma_elegido: bool = false
var pantalla_completa: bool = true
var volumen_efectos: float = 0.8
var volumen_musica: float = 0.7
var temblor: bool = true

# Los atajos y su tecla de siempre, en el orden en que salen en CONTROLES.
const ATAJOS := {
	"pasar_turno": KEY_SPACE, "cambiar_tienda": KEY_R, "inventario": KEY_TAB,
	"usar": KEY_A, "vender": KEY_S, "cerrar": KEY_D, "misiones": KEY_M,
	"bandeja": KEY_B, "registro": KEY_L,
	"hueco_1": KEY_1, "hueco_2": KEY_2, "hueco_3": KEY_3,
	"hueco_4": KEY_4, "hueco_5": KEY_5, "hueco_6": KEY_6,
}
const TECLAS_PROHIBIDAS: Array[Key] = [KEY_NONE, KEY_ESCAPE, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]
var teclas: Dictionary = ATAJOS.duplicate()   # atajo -> Key


func _ready() -> void:
	cargar(RUTA)
	if not IDIOMAS.has(idioma):
		idioma = IDIOMA_DEFECTO
	TranslationServer.set_locale(idioma)
	_aplicar_pantalla()


func cargar(desde: String) -> void:
	var cfg := ConfigFile.new()
	idioma_elegido = false
	idioma = IDIOMA_DEFECTO
	if cfg.load(desde) == OK:
		var guardado := String(cfg.get_value("general", "idioma", ""))
		if IDIOMAS.has(guardado):
			idioma = guardado
			idioma_elegido = true
		pantalla_completa = bool(cfg.get_value("general", "pantalla_completa", true))
		volumen_efectos = clampf(float(cfg.get_value("audio", "efectos", 0.8)), 0.0, 1.0)
		volumen_musica = clampf(float(cfg.get_value("audio", "musica", 0.7)), 0.0, 1.0)
		temblor = bool(cfg.get_value("general", "temblor", true))
		_cargar_teclas(cfg)
	Fx.temblores = temblor


# Si lo guardado no vale (dos atajos en una tecla, una prohibida), las de
# siempre.
func _cargar_teclas(cfg: ConfigFile) -> void:
	teclas = ATAJOS.duplicate()
	var usadas: Array[Key] = []
	for atajo: String in ATAJOS:
		var codigo: Key = int(cfg.get_value("teclas", atajo, ATAJOS[atajo])) as Key
		if codigo in usadas or codigo in TECLAS_PROHIBIDAS:
			teclas = ATAJOS.duplicate()
			return
		usadas.append(codigo)
		teclas[atajo] = codigo


func tecla(atajo: String) -> Key:
	return teclas.get(atajo, KEY_NONE) as Key


# El atajo de esa tecla ("" = ninguno).
func atajo_de(codigo: Key) -> String:
	for atajo: String in teclas:
		if teclas[atajo] == codigo:
			return atajo
	return ""


# Como se llama la tecla de un atajo, para dibujarla y en CONTROLES.
func nombre_tecla(atajo: String) -> String:
	var codigo: Key = tecla(atajo)
	if codigo == KEY_SPACE:
		return tr("ESPACIO")
	return OS.get_keycode_string(codigo).to_upper()


# Da la tecla al atajo; si la tenia otro, ese se queda con la de este.
func asignar_tecla(atajo: String, codigo: Key) -> bool:
	if not ATAJOS.has(atajo) or codigo in TECLAS_PROHIBIDAS:
		return false
	var otro: String = atajo_de(codigo)
	if otro != "" and otro != atajo:
		teclas[otro] = tecla(atajo)
	teclas[atajo] = codigo
	guardar()
	teclas_cambiadas.emit()
	return true


func restablecer_teclas() -> void:
	teclas = ATAJOS.duplicate()
	guardar()
	teclas_cambiadas.emit()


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
	if not IDIOMAS.has(codigo) or (codigo == idioma and idioma_elegido and TranslationServer.get_locale() == codigo):
		return
	idioma = codigo
	idioma_elegido = true
	TranslationServer.set_locale(codigo)
	guardar()
	idioma_cambiado.emit(codigo)


func guardar() -> void:
	var cfg := ConfigFile.new()
	if idioma_elegido:
		cfg.set_value("general", "idioma", idioma)
	cfg.set_value("general", "pantalla_completa", pantalla_completa)
	cfg.set_value("general", "temblor", temblor)
	cfg.set_value("audio", "efectos", volumen_efectos)
	cfg.set_value("audio", "musica", volumen_musica)
	for atajo: String in teclas:
		cfg.set_value("teclas", atajo, int(teclas[atajo]))
	cfg.save(ruta)
