class_name CuentasCombate
extends RefCounted

# =========================================================
#  LO QUE HACES EN UN COMBATE, contado para el resumen de la run: turnos,
#  piezas capturadas y perdidas, oro ganado y cartas jugadas. Se suma a la
#  run cuando acaba el combate (EstadoRun.sumar_cuentas).
# =========================================================

var datos := {"turnos": 0, "capturas": 0, "bajas": 0, "oro": 0, "cartas": 0}
var _oro: int = 0


# Desde el oro que tiene al llamarlo: el inicial no cuenta como ganado.
func escuchar(c: Combate) -> void:
	_oro = int(c.economia.oro[Bando.BLANCAS])
	c.turno_cambiado.connect(_al_cambiar_turno)
	c.tablero.pieza_capturada.connect(_al_caer.unbind(2))
	c.economia.oro_cambiado.connect(_al_cambiar_oro)
	c.carta_usada.connect(_al_usar_carta)


func _al_cambiar_turno(_n: int, bando: String) -> void:
	if bando == Bando.BLANCAS:
		datos["turnos"] += 1


func _al_caer(_c: Vector2i, p: Pieza) -> void:
	if not p.es_objeto():
		datos["capturas" if p.bando == Bando.NEGRAS else "bajas"] += 1


func _al_cambiar_oro(bando: String, oro: int) -> void:
	if bando == Bando.BLANCAS:
		datos["oro"] += maxi(0, oro - _oro)
		_oro = oro


func _al_usar_carta(bando: String, _id: String) -> void:
	if bando == Bando.BLANCAS:
		datos["cartas"] += 1
