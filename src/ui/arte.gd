class_name Arte
extends RefCounted

# Donde esta el dibujo de cada cosa del juego (ver assets/arte/LEEME.md):
# la ilustracion de cada carta, la moneda de cada gambit (y su emblema a la
# medida del hueco de su ranura en la mesa) y el fondo y el marco de cada
# rareza. Las piezas, en TableroVista.textura_de().

const CARPETA := "res://assets/arte/"


static func carta(id: String) -> Texture2D:
	return _cargar(CARPETA + "cartas/%s.webp" % id)


static func gambit(id: String) -> Texture2D:
	return _cargar(CARPETA + "gambits/%s.png" % id)


static func gambit_hueco(id: String) -> Texture2D:
	return _cargar(CARPETA + "gambits/hueco/%s.png" % id)


# El simbolo de la sinergia de un rey (32x32).
static func sinergia(rey: String) -> Texture2D:
	return _cargar(CARPETA + "sinergias/%s.png" % rey)


static func fondo_rareza(r: String) -> Texture2D:
	return _cargar(CARPETA + "rareza/fondo_%s.png" % r)


static func marco_rareza(r: String) -> Texture2D:
	return _cargar(CARPETA + "rareza/marco_%s.png" % r)


static func _cargar(ruta: String) -> Texture2D:
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta) else null
