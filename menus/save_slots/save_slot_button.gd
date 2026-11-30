class_name SaveSlotButton
extends Button
## Un slot del menú SaveSlots: el nombre arriba y el nivel abajo.

const TEXT_COLOR := Color(0.2784314, 0.19215687, 0.16862746) # el de los labels del pergamino
const HIGHLIGHT_TEXT_COLOR := Color.WHITE
const DISABLED_TEXT_COLOR := Color(0.57254905, 0.5882353, 0.6)
const WARNING_TEXT_COLOR := Color(0.5019608, 0.11764706, 0.11764706) # el aviso de apretar de nuevo para borrar

@export var slot_name_label: Label
@export var info_label: Label

var _warning := false


func _ready() -> void:
	MenuUI.setup(self)
	mouse_entered.connect(_update_text_color)
	mouse_exited.connect(_update_text_color)
	focus_entered.connect(_update_text_color)
	focus_exited.connect(_update_text_color)
	_update_text_color()


func _input(event: InputEvent) -> void:
	MenuUI.handle_focus(self, event)


func show_save(number: int, save: Dictionary) -> void:
	slot_name_label.text = "Partida %d" % number
	if save.has("game") and save["game"].get("completed", false):
		info_label.text = "Completada"
	elif save.has("game"):
		info_label.text = "Nivel %d" % (int(save["game"].get("level_index", 0)) + 1)
	else:
		info_label.text = "Vacía"
	_warning = false
	_update_text_color()


func show_message(text: String, warning := false) -> void:
	info_label.text = text
	_warning = warning
	_update_text_color()


func set_available(available: bool) -> void:
	disabled = not available
	focus_mode = Control.FOCUS_ALL if available else Control.FOCUS_NONE
	_update_text_color()


func _update_text_color() -> void:
	var color := TEXT_COLOR
	if disabled:
		color = DISABLED_TEXT_COLOR
	elif is_hovered() or has_focus():
		color = HIGHLIGHT_TEXT_COLOR
	slot_name_label.add_theme_color_override("font_color", color)
	info_label.add_theme_color_override("font_color", WARNING_TEXT_COLOR if _warning and color == TEXT_COLOR else color)
