class_name MenuUI
## Lo que comparten todos los controles de los menús: los sonidos y el foco.
## Cada control llama a setup() en su _ready() y a handle_focus() en su _input().

## El último botón o slider que tuvo el foco. Si el player clickea en la nada y después
## aprieta una flecha, el foco vuelve ahí.
static var last_focused: Control
static var _silent := false


static func play_hover_sound() -> void:
	AudioManager.play_fx("hover_sound", -6, 1, true)


static func play_click_sound() -> void:
	AudioManager.play_fx("click_sound", -6, 1, true)


## Conecta el sonido de hover y, en los botones, el de click (el slider hace su propio click).
static func setup(control: Control) -> void:
	control.mouse_entered.connect(func():
		if _is_active(control):
			play_hover_sound())
	control.focus_entered.connect(func(): _on_focus_entered(control))
	if control is BaseButton:
		control.pressed.connect(play_click_sound)


## Agarra el foco sin el sonido de hover (para cuando se abre un menú).
static func grab_focus_silent(control: Control) -> void:
	_silent = true
	control.grab_focus()
	_silent = false


static func handle_focus(control: Control, event: InputEvent) -> void:
	# clickear en otro lado saca el foco
	if control.has_focus() and event is InputEventMouseButton and event.pressed:
		if not control.get_global_rect().has_point(event.position):
			control.release_focus()
		return

	# sin nada con foco: las flechas lo devuelven
	var nothing_focused := control.get_viewport().gui_get_focus_owner() == null
	if control == last_focused and control.is_visible_in_tree() and nothing_focused and _is_arrow(event):
		control.grab_focus()
		control.get_viewport().set_input_as_handled()


static func _on_focus_entered(control: Control) -> void:
	last_focused = control
	# si agarró el foco por un click, el sonido del mouse ya sonó
	var mouse_over := control.get_global_rect().has_point(control.get_global_mouse_position())
	if _is_active(control) and not mouse_over and not _silent:
		play_hover_sound()


static func _is_active(control: Control) -> bool:
	if control is BaseButton:
		return not control.disabled
	if control is Slider:
		return control.editable
	return true


static func _is_arrow(event: InputEvent) -> bool:
	for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		if event.is_action_pressed(action):
			return true
	return false
