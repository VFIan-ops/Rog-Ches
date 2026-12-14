class_name PanelOpciones
extends CapaMenu

# =========================================================
#  OPCIONES, y la PAUSA del combate, que es la misma pantalla. Una
#  fila por ajuste: IDIOMA, PANTALLA COMPLETA, TEMBLOR DE PANTALLA (los del
#  tablero), MUSICA y EFECTOS (de 0 a 100), GUIAS (VOLVER A VERLAS hace que
#  salgan otra vez) y CONTROLES (abre PanelControles, las teclas del
#  combate). Abajo, desde el menu, BORRAR PROGRESO, que pide dos
#  pulsaciones, y VOLVER; en la pausa, SALIR AL MENU ('salir') y SEGUIR.
#
#  Los ajustes los guarda el autoload Ajustes (user://ajustes.cfg). Sin el
#  (una escena suelta, sin autoloads) se cambian a mano y no se guardan.
# =========================================================

signal progreso_borrado
signal salir

const IDIOMAS: Dictionary = preload("res://src/autoload/ajustes.gd").IDIOMAS
const Y_FILAS := 128.0
const ENTRE_FILAS := 58.0
const Y_PIE := 548.0

var en_pausa: bool = false
var nota: String = ""          # la linea de debajo del titulo en la pausa
var _confirmando: bool = false


func _init(p_en_pausa: bool = false, p_nota: String = "") -> void:
	super("Opciones")
	en_pausa = p_en_pausa
	nota = p_nota


func _ready() -> void:
	_montar()


func _montar() -> void:
	_vaciar()
	if _confirmando:
		titulo("OPCIONES", "SE PIERDEN LA RUN, LAS MEDALLAS Y TODO LO DESBLOQUEADO", PELIGRO)
	else:
		titulo("PAUSA" if en_pausa else "OPCIONES", nota)
	var aj: Node = _ajustes()
	var y := Y_FILAS
	etiqueta("IDIOMA", y)
	var codigo: String = TranslationServer.get_locale().left(2)
	var idioma := placa(String(IDIOMAS.get(codigo, IDIOMAS["es"])), _siguiente_idioma, "Idioma", hueco_valor(y), Ui.ORO)
	idioma.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # cada idioma en el suyo
	y += ENTRE_FILAS
	var completa: bool = bool(aj.get("pantalla_completa")) if aj != null else true
	_interruptor("PANTALLA COMPLETA", "PantallaCompleta", completa, ["ACTIVADA", "DESACTIVADA"], _pantalla_completa, y)
	y += ENTRE_FILAS
	_interruptor("TEMBLOR DE PANTALLA", "Temblor", Fx.temblores, ["ACTIVADO", "DESACTIVADO"], poner_temblor, y)
	y += ENTRE_FILAS
	etiqueta("MÚSICA", y)
	barra("VolumenMusica", float(aj.get("volumen_musica")) if aj != null else 0.7, y, poner_volumen_musica)
	y += ENTRE_FILAS
	etiqueta("EFECTOS", y)
	barra("VolumenEfectos", float(aj.get("volumen_efectos")) if aj != null else 0.8, y, poner_volumen_efectos)
	y += ENTRE_FILAS
	etiqueta("GUÍAS", y)
	var todas := Progreso.guias_vistas.is_empty()
	var guias := placa("ACTIVADAS" if todas else "VOLVER A VERLAS", volver_a_ver_guias, "Guias", hueco_valor(y), SUAVE if todas else Color.WHITE)
	guias.disabled = todas
	y += ENTRE_FILAS
	etiqueta("CONTROLES", y)
	placa("VER Y CAMBIAR", abrir_controles, "Controles", hueco_valor(y))
	var izquierda := Rect2(CX - 330, Y_PIE, 320, PLACA.y)
	var derecha := Rect2(CX + 10, Y_PIE, 320, PLACA.y)
	if en_pausa:
		placa("SALIR AL MENÚ", salir.emit, "SalirMenu", izquierda, Ui.ORO)
		placa("SEGUIR", cerrar, "Seguir", derecha)
	else:
		placa("¿SEGURO? PULSA OTRA VEZ" if _confirmando else "BORRAR PROGRESO", borrar_progreso, "Borrar", izquierda, PELIGRO)
		placa("VOLVER", cerrar, "Volver", derecha)


# Una fila de si o no: la placa dice como esta y al pulsarla cambia.
func _interruptor(texto: String, nombre: String, encendido: bool, textos: Array, al_cambiar: Callable, y: float) -> void:
	etiqueta(texto, y)
	var b := placa("", func() -> void: pass, nombre, hueco_valor(y))
	b.set_meta("encendido", encendido)
	var pintar := func() -> void:
		var si: bool = b.get_meta("encendido")
		b.text = tr(String(textos[0] if si else textos[1]))
		b.add_theme_color_override("font_color", Color.WHITE if si else SUAVE)
	pintar.call()
	b.pressed.connect(func() -> void:
		b.set_meta("encendido", not b.get_meta("encendido"))
		pintar.call()
		al_cambiar.call(b.get_meta("encendido")))


func _siguiente_idioma() -> void:
	var codigos: Array = IDIOMAS.keys()
	var i: int = codigos.find(TranslationServer.get_locale().left(2))
	poner_idioma(String(codigos[(i + 1) % codigos.size()]))


func poner_idioma(codigo: String) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_idioma", codigo)
	else:
		TranslationServer.set_locale(codigo)
	_montar()


func poner_temblor(si: bool) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_temblor", si)
	else:
		Fx.temblores = si


func _pantalla_completa(si: bool) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_pantalla_completa", si)


func poner_volumen_musica(v: float) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_volumen_musica", v)


# Suena uno de prueba para oir como queda.
func poner_volumen_efectos(v: float) -> void:
	var aj: Node = _ajustes()
	if aj != null:
		aj.call("poner_volumen_efectos", v)
	Sonido.efecto("boton")


# CONTROLES va encima, y mientras esta abierta lo de aqui no se ve.
func abrir_controles() -> PanelControles:
	var p := PanelControles.new()
	_raiz.hide()
	p.cerrado.connect(func() -> void: _raiz.show())
	add_child(p)
	return p


func volver_a_ver_guias() -> void:
	Progreso.guias_vistas.clear()
	Progreso.guardar()
	_montar()


func borrar_progreso() -> void:
	if not _confirmando:
		_confirmando = true
		_montar()
		return
	_confirmando = false
	Progreso.borrar()
	progreso_borrado.emit()
	_montar()


func _ajustes() -> Node:
	return get_node_or_null("/root/Ajustes") if is_inside_tree() else null
