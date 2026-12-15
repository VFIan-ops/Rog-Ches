class_name Pieza
extends RefCounted

# Una pieza sobre el tablero, sin nodo ni sprite. La vista la dibuja.
# El tipo es el id de la pieza en datos/piezas.
# Los estados (veneno, hielo, cadena...) van en la pieza: si se mueve, se los
# lleva; si muere, se van con ella. Las reglas que los cambian estan en
# Habilidades.

var tipo: String
var bando: String
var se_ha_movido: bool = false
# Desplegada este turno: no se mueve hasta el siguiente.
var recien_desplegada: bool = false

# Veneno: rondas que le quedan. Al llegar al final de la cuenta, muere.
# 0 = sana. 'sangra' marca que el veneno es sangrado (lobo), para el dibujo.
var veneno: int = 0
var sangra: bool = false
# Congelada: turnos SUYOS que no podra moverse. 0 = libre.
var congelada: int = 0
# Grillete: a quien tiene encadenado. (La presa no guarda a su grillete: dos
# referencias cruzadas entre RefCounted no se liberan nunca. Para saber si
# una pieza esta encadenada: Habilidades.encadenada.)
var presa: Pieza = null
# Aprendiz (baby alfil, torre ornamentada): capturas hechas.
var capturas: int = 0
# Marionetista: carga de los hilos.
var hilos: int = 0
# Protegida (Rey de la Fortaleza, Rey del Baluarte): no se puede capturar
# hasta que a su bando le vuelve el turno.
var protegida: bool = false
var guardia: int = 0   # turnos de mas que aguanta la proteccion
# Cartas: pieza de oro (Pieza Clave), marcada por el
# Cazarrecompensas, inmune a estados (Cura++), lobo alfa.
var de_oro: bool = false
var recompensa: bool = false
var inmune: bool = false
var alfa: bool = false
# Cartas: turnos para que explote la bomba (0 = sin bomba), turnos
# de Mal de Ojo que le quedan, turnos de contrato del mercenario.
var bomba: int = 0
var maldita: int = 0
var mercenario: int = 0

# Objetos de carta que ocupan casilla como una pieza que no se mueve:
# el totem (protege a las suyas de al lado; el rival lo puede romper) y la
# fuente (cura a las suyas de al lado; no se rompe).
const OBJETOS: Array[String] = ["totem", "fuente"]


func _init(p_tipo: String, p_bando: String) -> void:
	tipo = p_tipo
	bando = p_bando
	inmune = tipo in OBJETOS   # a un objeto no le afectan veneno ni hielo


func es_rey() -> bool:
	return tipo == "rey"


func es_objeto() -> bool:
	return tipo in OBJETOS


# Copia para simular. Las cadenas las vuelve a enlazar TableroEstado.copiar.
func copiar() -> Pieza:
	var p := Pieza.new(tipo, bando)
	p.se_ha_movido = se_ha_movido
	p.recien_desplegada = recien_desplegada
	p.veneno = veneno
	p.sangra = sangra
	p.congelada = congelada
	p.capturas = capturas
	p.hilos = hilos
	p.protegida = protegida
	p.guardia = guardia
	p.de_oro = de_oro
	p.recompensa = recompensa
	p.inmune = inmune
	p.alfa = alfa
	p.bomba = bomba
	p.maldita = maldita
	p.mercenario = mercenario
	return p
