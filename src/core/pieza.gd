class_name Pieza
extends RefCounted

# Una pieza sobre el tablero, sin nodo ni sprite. La vista la dibuja.
# Tipos base: peon, caballo, alfil, torre, reina, rey. Las piezas especiales
# llegan en fases posteriores.

var tipo: String
var bando: String
var se_ha_movido: bool = false
# Desplegada este turno: no se mueve hasta el siguiente.
var recien_desplegada: bool = false


func _init(p_tipo: String, p_bando: String) -> void:
	tipo = p_tipo
	bando = p_bando


func es_rey() -> bool:
	return tipo == "rey"


func copiar() -> Pieza:
	var p := Pieza.new(tipo, bando)
	p.se_ha_movido = se_ha_movido
	return p
