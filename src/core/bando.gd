class_name Bando
extends RefCounted

# Los dos bandos. Son constantes para comparar siempre la misma cadena sin
# tener que normalizarla. Las blancas son el jugador y avanzan hacia arriba
# (y menor).

const BLANCAS := "blancas"
const NEGRAS := "negras"


static func contrario(bando: String) -> String:
	return NEGRAS if bando == BLANCAS else BLANCAS


# Hacia donde avanza un peon de ese bando.
static func adelante(bando: String) -> Vector2i:
	return Vector2i(0, -1) if bando == BLANCAS else Vector2i(0, 1)
