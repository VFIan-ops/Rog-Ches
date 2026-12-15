class_name ReyDef
extends Resource

## Una clase de rey. Cada rey combina movimiento, pasiva y economia; el nivel
## sirve como dificultad cuando es jefe y como ventaja cuando es tu clase.

@export var id: String = ""
@export var nombre: String = ""
@export_range(0, 4) var nivel: int = 0
@export var coleccion: String = ""
## Clave de movimiento (normal, arana, rosa, caballo, torre3...)
@export var movimiento: String = "normal"
@export_multiline var movimiento_txt: String = ""
@export var pasiva: String = ""
@export_multiline var pasiva_txt: String = ""
@export var oro_inicial: int = 15
@export var oro_turno: int = 15
@export var sinergia_nombre: String = ""
## Si es false, este rey no mejora cartas.
@export var sinergia_activa: bool = false
## id de carta -> texto de la mejora con este rey
@export var sinergia_cartas: Dictionary = {}
## id de carta -> [duracion, turnos, texto] de la carta ya mejorada
@export var sinergia_textos: Dictionary = {}
