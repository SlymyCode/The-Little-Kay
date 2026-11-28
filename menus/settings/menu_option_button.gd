extends OptionButton
class_name MenuOptionButton
## Lista desplegable para los menús, con los mismos sonidos que los botones: hover cuando entra el mouse
## o agarra el foco, click al abrirse, y adentro de la lista un hover por cada opción por la que pasan
## el mouse o las flechas, y un click al elegir una.

const LIST_CLOSED := -2

var _highlighted_option := LIST_CLOSED


func _ready() -> void:
	MenuUI.setup(self)

	var list := get_popup()
	list.index_pressed.connect(func(_index): MenuUI.play_click_sound())
	# la opción resaltada solo se sigue con la lista abierta
	list.about_to_popup.connect(set_process.bind(true))
	list.popup_hide.connect(_on_list_closed)
	set_process(false)


func _input(event: InputEvent) -> void:
	MenuUI.handle_focus(self, event)


# PopupMenu solo avisa cuando las flechas cambian la opción, no el mouse, así que se chequea acá.
func _process(_delta: float) -> void:
	var option := get_popup().get_focused_item() # -1 si el mouse está fuera de las opciones
	if option == _highlighted_option:
		return
	# sin sonido para la opción que la lista resalta sola al abrirse
	if _highlighted_option != LIST_CLOSED and option != -1:
		MenuUI.play_hover_sound()
	_highlighted_option = option


func _on_list_closed() -> void:
	set_process(false)
	_highlighted_option = LIST_CLOSED
