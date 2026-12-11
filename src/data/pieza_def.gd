class_name PiezaDef
extends Resource

## Una pieza del juego. El id es el tipo que usa el core (Movimientos).

@export var id: String = ""
@export var nombre: String = ""
@export_multiline var descripcion: String = ""
@export_enum("comun", "rara", "epica", "legendaria") var rareza: String = "comun"
@export var precio: int = 0
## Lo que vale para la IA, en escala x2 (peon 2, caballo 6, torre 10, reina 18).
@export var valor: int = 2
## false: no sale en la tienda (evoluciones), pero tiene precio para venderse.
@export var en_tienda: bool = true


func es_comun() -> bool:
	return rareza == Rareza.COMUN
