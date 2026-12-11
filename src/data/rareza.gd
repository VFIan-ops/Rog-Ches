class_name Rareza
extends RefCounted

# Las cuatro rarezas, con UN solo nombre cada una en todo el juego (tienda,
# coleccion y sobres). Usa siempre estas constantes, nunca el texto a mano.

const COMUN := "comun"
const RARA := "rara"
const EPICA := "epica"
const LEGENDARIA := "legendaria"

const ORDEN: Array[String] = [COMUN, RARA, EPICA, LEGENDARIA]

const NOMBRE := {COMUN: "Común", RARA: "Rara", EPICA: "Épica", LEGENDARIA: "Legendaria"}
const COLOR := {
	COMUN: Color("cfc3a6"), RARA: Color("5aa9ff"),
	EPICA: Color("b56bff"), LEGENDARIA: Color("ffbb33"),
}


static func indice(r: String) -> int:
	return ORDEN.find(r)
