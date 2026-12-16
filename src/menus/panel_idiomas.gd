class_name PanelIdiomas
extends CapaMenu

signal elegido(codigo: String)

const AJUSTES := preload("res://src/autoload/ajustes.gd")
const TITULOS := {
	"es": "ELIGE TU IDIOMA", "en": "CHOOSE YOUR LANGUAGE",
	"fr": "CHOISISSEZ VOTRE LANGUE", "pt": "ESCOLHA SEU IDIOMA",
	"it": "SCEGLI LA LINGUA", "de": "SPRACHE WÄHLEN",
	"nl": "KIES JE TAAL", "sv": "VÄLJ SPRÅK",
}
var obligatorio: bool
var _titulo: Label


func _init(inicial: bool = false) -> void:
	super("Idiomas")
	obligatorio = inicial
	color.a = 0.79 if inicial else 0.96


func _ready() -> void:
	_vaciar()
	var actual := TranslationServer.get_locale().left(2)
	var sugerido := OS.get_locale_language() if obligatorio else actual
	if not TITULOS.has(sugerido):
		sugerido = "en"
	_titulo = rotulo("", Rect2(0, 60, ANCHO, 68), 42, Ui.ORO)
	_titulo.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var i := 0
	for codigo: String in AJUSTES.IDIOMAS:
		var sitio := Rect2(232 + 354 * (i % 2), 164 + 88 * (i >> 1), 334, 72)
		var b := placa("", _elegir.bind(codigo), "Idioma_" + codigo, sitio)
		b.focus_mode = Control.FOCUS_ALL
		b.icon = _bandera(codigo)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation", 20)
		b.add_theme_font_size_override("font_size", 25)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.text = AJUSTES.IDIOMAS[codigo]
		b.add_theme_color_override("font_focus_color", Ui.ORO)
		b.add_theme_color_override("font_hover_color", Ui.ORO)
		b.mouse_entered.connect(b.grab_focus)
		b.focus_entered.connect(_mostrar_titulo.bind(codigo))
		if codigo == sugerido:
			b.grab_focus()
			_mostrar_titulo(codigo)
		i += 1
	if not obligatorio:
		var volver := placa("VOLVER", cerrar, "Volver", Rect2(CX - 140, 540, 280, 46))
		volver.focus_mode = Control.FOCUS_ALL


func _mostrar_titulo(codigo: String) -> void:
	_titulo.text = TITULOS[codigo]


func _elegir(codigo: String) -> void:
	if is_queued_for_deletion():
		return
	elegido.emit(codigo)
	cerrar()


func _unhandled_input(ev: InputEvent) -> void:
	if not obligatorio:
		super(ev)


# Banderas de 24 x 16 ampliadas sin filtrado. No dependen de emojis del sistema.
static func _bandera(codigo: String) -> Texture2D:
	var imagen := Image.create(24, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 24:
			imagen.set_pixel(x, y, _pixel(codigo, x, y))
	imagen.resize(60, 40, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(imagen)


static func _pixel(codigo: String, x: int, y: int) -> Color:
	var rojo := Color("df2337")
	var oro := Color("ffcd24")
	var azul := Color("153b84")
	match codigo:
		"es":
			if y < 4 or y >= 12:
				return rojo
			if x >= 5 and x <= 8 and y >= 6 and y <= 9:
				return rojo if x != 7 else Color.WHITE
			return oro
		"en":
			var dx := absf(x - 11.5)
			var dy := absf(y - 7.5)
			if dx < 2 or dy < 2:
				return rojo
			if dx < 3 or dy < 3:
				return Color.WHITE
			var diagonal := absf(dx * 0.67 - dy)
			if diagonal < 0.6:
				return rojo
			return Color.WHITE if diagonal < 1.7 else azul
		"fr", "it":
			if x < 8:
				return azul if codigo == "fr" else Color("00965b")
			return Color.WHITE if x < 16 else rojo
		"pt":
			var p := Vector2(x - 11.5, y - 7.5)
			if p.length() < 3.7:
				return Color.WHITE if absf(p.y - p.x * 0.4) < 0.5 else azul
			return oro if absf(p.x) + 1.6 * absf(p.y) < 10.5 else Color("009b49")
		"de":
			return Color.BLACK if y < 5 else (rojo if y < 11 else oro)
		"nl":
			return rojo if y < 5 else (Color.WHITE if y < 11 else azul)
		"sv":
			return oro if x in range(6, 9) or y in range(6, 9) else Color("006aa7")
	return Color.WHITE
