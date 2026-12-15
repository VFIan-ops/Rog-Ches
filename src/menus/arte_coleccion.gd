class_name ArteColeccion
extends RefCounted

# =========================================================
#  EL ARTE DE LA COLECCION (assets/arte/coleccion): el fondo, que ya trae
#  el tapete, la ficha y el hueco de tu configuracion, y lo que se monta
#  encima. Los dibujos van a 3x y se ensenan a un tercio.
# =========================================================

const FONDO := preload("res://assets/arte/coleccion/fondo.webp")
const TITULO := preload("res://assets/arte/coleccion/titulo.png")
const CINTA := preload("res://assets/arte/coleccion/cinta.png")
const PERGAMINO := preload("res://assets/arte/coleccion/pergamino.png")
const PLACA := preload("res://assets/arte/coleccion/placa.png")
const MARCO_GAMBIT := preload("res://assets/arte/coleccion/marco_gambit.png")
const CANDADO := preload("res://assets/arte/coleccion/candado.png")
const CORONA := preload("res://assets/arte/coleccion/corona.png")
const MARCADO := preload("res://assets/arte/coleccion/marcado.png")
const ATRAS := preload("res://assets/arte/coleccion/atras.png")
const LIBRO := preload("res://assets/arte/coleccion/icono_coleccion.png")
const ICONO := {
	"rey": preload("res://assets/arte/coleccion/icono_rey.png"),
	"pieza": preload("res://assets/arte/coleccion/icono_pieza.png"),
	"carta": preload("res://assets/arte/coleccion/icono_carta.png"),
	"gambit": preload("res://assets/arte/coleccion/icono_gambit.png"),
}

const CREMA := Color("f7e7bb")
const ORO := Color("ffd77a")
const TINTA := Color("261b10")        # la letra del pergamino
const TINTA_ORO := Color("7a3d0c")
const AVISO := Color("ff8a5c")
const TENUE := Color("c9b78f")
const APAGADO := Color(0.35, 0.35, 0.40)
const FONDO_RAREZA := {
	Rareza.COMUN: Color("302b28"), Rareza.RARA: Color("102d57"),
	Rareza.EPICA: Color("431360"), Rareza.LEGENDARIA: Color("661c20"),
}

# La cinta de lo que es tuyo para siempre: una banda en la esquina.
const CINTA_DENTRO := 13
const CINTA_FUERA := 23
static var _banda: ImageTexture


# Un dibujo estirado a 'caja'.
static func dibujo(tex: Texture2D, caja: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = caja.position
	t.size = caja.size
	return t


# Un dibujo entero, sin deformar, centrado en 'caja'.
static func icono(tex: Texture2D, caja: Rect2) -> TextureRect:
	var t := dibujo(tex, caja)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t


# Un dibujo a 3x en nueve trozos: las esquinas no se deforman.
static func trozos(tex: Texture2D, caja: Rect2, esquina: Vector2) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = tex
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.patch_margin_left = int(esquina.x)
	n.patch_margin_right = int(esquina.x)
	n.patch_margin_top = int(esquina.y)
	n.patch_margin_bottom = int(esquina.y)
	n.position = caja.position
	n.size = caja.size * ArteCombate.DETALLE
	n.scale = Vector2.ONE / ArteCombate.DETALLE
	return n


static func placa(caja: Rect2) -> NinePatchRect:
	return trozos(PLACA, caja, Vector2(27, 25))


static func pergamino(caja: Rect2) -> NinePatchRect:
	return trozos(PERGAMINO, caja, Vector2(48, 48))


# Texto en su caja, centrado en vertical.
static func rotulo(t: String, caja: Rect2, tam: int, color: Color = CREMA, centrado: bool = false) -> Label:
	var l := Ui.texto(t, tam, color, centrado)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# el ancho es el de la caja, no el del texto: si no, se descentra
	l.clip_text = true
	l.position = caja.position
	l.custom_minimum_size = caja.size
	l.size = caja.size
	return l


# La cinta estrecha con el nombre y el color de una rareza.
static func cinta_rareza(rareza: String, caja: Rect2, tam: int = 13) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = caja.position
	c.size = caja.size
	var fondo := ColorRect.new()
	fondo.color = FONDO_RAREZA[rareza]
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.position = Vector2(4, 3)
	fondo.size = caja.size - Vector2(8, 6)
	c.add_child(dibujo(CINTA, Rect2(Vector2.ZERO, caja.size)))
	c.add_child(fondo)
	c.add_child(rotulo(TranslationServer.translate(Rareza.NOMBRE[rareza]).to_upper(), Rect2(Vector2.ZERO, caja.size), tam, Rareza.COLOR[rareza], true))
	return c


static func banda() -> Texture2D:
	if _banda == null:
		var n: int = CINTA_FUERA + 1
		var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
		for y: int in n:
			for x: int in n:
				match x + y:
					CINTA_DENTRO, CINTA_FUERA:
						img.set_pixel(x, y, Color("ffbb33"))
					var d when d > CINTA_DENTRO and d < CINTA_FUERA:
						img.set_pixel(x, y, Color("a3263b") if d == CINTA_DENTRO + 1 else (Color("4d0c18") if d == CINTA_FUERA - 1 else Color("801628")))
		_banda = ImageTexture.create_from_image(img)
	return _banda
