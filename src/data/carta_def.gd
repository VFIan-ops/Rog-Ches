class_name CartaDef
extends Resource

## Una carta. El texto va en castellano y es la clave de traduccion: la cara
## de la carta la compone el juego (plantilla), no va dibujada en el PNG.

@export var id: String = ""
@export var nombre: String = ""
@export_enum("comun", "rara", "epica", "legendaria") var rareza: String = "comun"
## "Instantáneo", "Este turno", "%d turnos"... (con %d se rellena con turnos)
@export var duracion: String = ""
@export var turnos: int = 0
@export_multiline var texto: String = ""
## Temas de sobre (los tematicos pesan x3 las de su tema)
@export var etiquetas: PackedStringArray = []

## Es la version mejorada por un rey (de_rey); solo en memoria.
var mejorada: bool = false


## La carta como la juega ese rey: si la mejora, con el texto y los turnos de
## la mejora; si no, ella misma.
func mejora_con(rey: ReyDef) -> bool:
	return rey != null and rey.sinergia_activa and rey.sinergia_cartas.has(id) and rey.sinergia_textos.has(id)


func de_rey(rey: ReyDef) -> CartaDef:
	if not mejora_con(rey):
		return self
	var otra := duplicate() as CartaDef
	var datos: Array = rey.sinergia_textos[id]
	otra.duracion = datos[0]
	otra.turnos = datos[1]
	otra.texto = datos[2]
	otra.mejorada = true
	return otra


func duracion_texto() -> String:
	var d: String = tr(duracion)
	return d % turnos if "%d" in d else d
