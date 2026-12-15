class_name EscenariosJefes
extends RefCounted

# =========================================================
#  EL ESCENARIO DE CADA JEFE: su sala, sus colores y lo que tiene en la
#  mesa. Con los colores se tine toda la pantalla de combate (AmbienteJefe)
#  y la sala es el fondo de su presentacion (VistaJefe).
#
#  El arte va en assets/arte/jefes/, con el id del rey de nombre:
#  escenarios/ (la sala), objetos/ (lo de la mesa) y cantoneras/ (la
#  esquina del marco del tablero).
# =========================================================

const CARPETA := "res://assets/arte/jefes/"

# id -> [nombre, luz, madera, metal, casilla clara, casilla oscura, tela]
const TEMAS := {
	"nigromante": ["Cripta de los Caídos", "54d9c4", "142c2b", "83a99b", "adcbc1", "3e6864", "193a3e"],
	"avaro": ["Cámara del Tesoro", "ffd16e", "452619", "f4bf57", "eac280", "8b5332", "481b27"],
	"alquimista": ["Laboratorio del Alquimista", "aff15e", "2c311d", "d29358", "d4cfa0", "6a6844", "253831"],
	"horda": ["Campamento de la Horda", "f89751", "46251d", "c47453", "dfb397", "895849", "471c20"],
	"fortaleza": ["Puerta de la Fortaleza", "e6ad75", "2f2927", "aa9884", "d4ccc1", "626362", "352923"],
	"verdugo": ["Sala del Patíbulo", "ef685e", "341821", "c08e98", "e3bdb7", "775051", "441724"],
	"vidente": ["Observatorio del Vidente", "ac9bfa", "23213d", "ac9bcf", "cfcae2", "5e517b", "282248"],
	"enjambre": ["Nido del Enjambre", "c2d783", "272c1a", "b0ad73", "cbd2ab", "60704d", "263b24"],
	"monarca": ["Salón del Trono", "86acff", "1d253b", "efc46e", "c6d2e7", "4a638a", "1c3364"],
	"caballeria": ["Patio de la Caballería", "f1c581", "45301d", "c8a378", "e6cdab", "896141", "4c2b24"],
	"baluarte": ["Ciudadela del Baluarte", "a6c2d4", "242c35", "9eb0c4", "c2cedb", "4e6172", "2a3445"],
	"heresiarca": ["Capilla del Heresiarca", "d889e9", "341c37", "bd8db4", "d9bfda", "714c78", "462348"],
	"jinete": ["Paso del Jinete", "7ed8e0", "1b3236", "81b5b4", "b5d7d3", "477071", "1b424c"],
	"emperador": ["Palacio de la Escarcha", "b4edff", "1f2c42", "b6d7ef", "d9e8ef", "4f6b8a", "233e62"],
}
const COLORES: Array[String] = ["luz", "madera", "metal", "clara", "oscura", "tela"]
# El color de la amenaza sube con el nivel del rey.
const COLOR_NIVEL: Array[Color] = [Color("cfc3a6"), Color("5aa9ff"), Color("b56bff"), Color("ffbb33"), Color("ff5a4a")]
const PESO_LUZ := Vector3(0.30, 0.56, 0.14)
const TINTE_CASILLA := 0.88


static func tiene(id: String) -> bool:
	return TEMAS.has(id)


static func nombre(id: String) -> String:
	return String(TEMAS[id][0]) if tiene(id) else ""


# Uno de COLORES del escenario de ese rey.
static func color(id: String, que: String) -> Color:
	return Color(String(TEMAS[id][1 + COLORES.find(que)]))


static func color_nivel(nivel: int) -> Color:
	return COLOR_NIVEL[clampi(nivel, 0, COLOR_NIVEL.size() - 1)]


static func sala(id: String) -> Texture2D:
	return _cargar("escenarios/%s.webp" % id)


static func objeto(id: String) -> Texture2D:
	return _cargar("objetos/%s.png" % id)


static func cantonera(id: String) -> Texture2D:
	return _cargar("cantoneras/%s.png" % id)


# Una casilla del tablero con el color de la sala: el dibujo pone el relieve
# (cuanto se aparta cada pixel de la luz media) y el tema, el color.
static func casilla(original: Texture2D, tinte: Color) -> Texture2D:
	var img: Image = original.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var media: float = 0.0
	for y: int in img.get_height():
		for x: int in img.get_width():
			media += _luz(img.get_pixel(x, y))
	media /= float(img.get_width() * img.get_height())
	for y: int in img.get_height():
		for x: int in img.get_width():
			var base: Color = img.get_pixel(x, y)
			var relieve: float = clampf(_luz(base) / maxf(media, 0.01), 0.1, 1.12)
			var c: Color = base.lerp(Color(tinte.r * relieve, tinte.g * relieve, tinte.b * relieve), TINTE_CASILLA)
			img.set_pixel(x, y, Color(c, base.a))
	return ImageTexture.create_from_image(img)


static func _luz(c: Color) -> float:
	return c.r * PESO_LUZ.x + c.g * PESO_LUZ.y + c.b * PESO_LUZ.z


static func _cargar(fichero: String) -> Texture2D:
	var ruta: String = CARPETA + fichero
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta) else null
