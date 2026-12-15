class_name AnuncioCarta
extends Control

# =========================================================
#  EL RIVAL USA UNA CARTA: su carta, en grande sobre el tablero oscurecido,
#  con el letrero encima. Sale, se queda un momento y se va sola; el rival
#  espera a que se vea (CombateEscena) antes de que haga su efecto. No
#  coge el raton.
# =========================================================

const VELO := Color(0.05, 0.02, 0.01, 0.55)
const ENTRA := 0.2
const DURA := 1.1                 # quieta, antes de que haga su efecto
const SALE := 0.35
const TITULO_COLOR := Color("f4d0b1")


# Pone la carta 'id' de ese rey sobre 'tablero' (en pantalla) y se borra al
# acabar.
func ensenar(id: String, rey: String, tablero: Rect2) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = tablero.position
	size = tablero.size
	var velo := ColorRect.new()
	velo.color = VELO
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.size = tablero.size
	add_child(velo)
	var cara := CaraCarta.new()
	cara.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cara)
	cara.poner(id, rey)
	cara.size = CaraCarta.TAM * CaraCarta.ESCALA_ARTE
	cara.pivot_offset = cara.size / 2.0
	cara.position = ((tablero.size - cara.size) / 2.0 + Vector2(0, 16)).round()
	cara.scale = Vector2.ONE * 0.6
	var titulo: Label = ArteCombate.rotulo("EL RIVAL USA UNA CARTA", 22, TITULO_COLOR, 6, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.size = Vector2(tablero.size.x, 28)
	titulo.position = Vector2(0, cara.position.y - 34)
	add_child(titulo)
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, ENTRA)
	tw.parallel().tween_property(cara, "scale", Vector2.ONE, ENTRA + 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(DURA)
	tw.tween_property(self, "modulate:a", 0.0, SALE)
	tw.tween_callback(queue_free)


# Lo que tarda en dejar ver el tablero (lo que espera el rival).
static func espera() -> float:
	return ENTRA + DURA
