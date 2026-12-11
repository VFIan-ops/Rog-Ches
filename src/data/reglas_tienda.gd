class_name ReglasTienda
extends Resource

## Numeros de la tienda que no son de ninguna pieza ni sobre. Los pesos van de
## la tabla de INICIO a la FINAL segun se acerca la ronda de la tormenta.

@export var pesos_rareza_inicio: Dictionary = {}
@export var pesos_rareza_final: Dictionary = {}
@export var pesos_sobre_inicio: Dictionary = {}
@export var pesos_sobre_final: Dictionary = {}
@export var precio_reroll: int = 10
