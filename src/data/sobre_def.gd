class_name SobreDef
extends Resource

## Un sobre de cartas de la tienda.

@export var id: String = ""
@export var precio: int = 0
@export var num_cartas: int = 3
## rareza -> peso (no hace falta que sumen 100)
@export var probabilidades: Dictionary = {}
## Rareza minima de la PRIMERA carta ("" si no garantiza nada)
@export var garantia: String = ""
## Tematico: la primera carta es de su tema
@export var tematico: bool = false
## etiqueta -> multiplicador de peso
@export var pesos_etiqueta: Dictionary = {}
