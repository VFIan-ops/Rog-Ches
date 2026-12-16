class_name PanelCreditos
extends CapaMenu

# =========================================================
#  CREDITOS: quien ha hecho el juego y las aportaciones de terceros. Capa
#  encima del menu, como Opciones; VOLVER o Esc la cierran. El detalle
#  fichero a fichero esta en assets/audio/CREDITOS.md y
#  assets/fuentes/LEEME.md: si entra un sonido o una pista de otro autor, se
#  anade aqui tambien.
# =========================================================

# [titulo, lineas...]; los nombres propios no se traducen.
const DESARROLLO := [
	["DIRECCIÓN CREATIVA Y PRODUCCIÓN", "VFIan"],
	["DISEÑO DE JUEGO Y EQUILIBRADO", "VFIan"],
	["PROGRAMACIÓN E INTELIGENCIA ARTIFICIAL", "VFIan"],
	["DIRECCIÓN DE ARTE E INTERFAZ", "VFIan"],
	["ANIMACIÓN Y EFECTOS VISUALES", "VFIan"],
	["DIRECCIÓN DE AUDIO", "VFIan"],
	["LOCALIZACIÓN Y PRUEBAS", "VFIan"],
]
const RECURSOS := [
	["FUENTE", "RogChess Jersey, basada en Jersey 10", "The Soft Type Project Authors - SIL Open Font License 1.1"],
	["MÚSICA", "DeusLower (Pixabay)", "rubyzephyr (Pixabay)"],
	["EFECTOS DE SONIDO Y MEZCLAS DE GAMBITS", "VFIAN"],
	["SONIDOS", "el_boss, NearTheAtmoshphere, afleetingspeck, falcospizaetus,",
		"Leszek_Szary, steaq, StavSounds, Splashdust (freesound.org, CC0)",
		"DRAGON-STUDIO, Soumages, GregorQuendel (Pixabay)"],
	["MOTOR", "Godot Engine - godotengine.org/license"],
]


func _init() -> void:
	super("Creditos")


func _ready() -> void:
	_vaciar()
	titulo("CRÉDITOS")
	_columna("Desarrollo", DESARROLLO, Rect2(24, 95, 490, 444))
	_columna("Secciones", RECURSOS, Rect2(524, 95, 610, 444))
	placa("VOLVER", cerrar, "Volver", Rect2(Vector2(CX - PLACA.x / 2.0, 556), PLACA))


func _columna(nombre: String, secciones: Array, zona: Rect2) -> void:
	var caja := VBoxContainer.new()
	caja.name = nombre
	caja.position = zona.position
	caja.size = zona.size
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 0)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(caja)
	for i: int in secciones.size():
		var sec: Array = secciones[i]
		if i > 0:
			var hueco := Control.new()
			hueco.custom_minimum_size = Vector2(0, 8)
			caja.add_child(hueco)
		caja.add_child(_linea(String(sec[0]), 18, Ui.ORO, true))
		for j: int in range(1, sec.size()):
			caja.add_child(_linea(String(sec[j]), 15, Color.WHITE, false))


func _linea(texto: String, tam: int, color_texto: Color, traducir: bool) -> Label:
	var l := Ui.texto(texto, tam, color_texto, true)
	if not traducir:
		l.text = texto
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return contorno(l)
