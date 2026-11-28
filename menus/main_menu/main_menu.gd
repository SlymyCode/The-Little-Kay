extends Control

@export var new_game_button: CustomButton
@export var load_game_button: CustomButton
@export var settings_button: CustomButton
@export var credits_button: CustomButton
@export var quit_button: CustomButton

@export var initial_menu: Control
@export var settings_menu: Control
@export var credits_menu: Control
@export var save_slots_menu: SaveSlots


func _ready() -> void:
	AudioManager.play_music("title", 6.4)
	MenuUI.grab_focus_silent(new_game_button)

	quit_button.pressed.connect(get_tree().quit)

	_connect_submenu(settings_button, settings_menu)
	_connect_submenu(credits_button, credits_menu)
	# los dos abren los slots: uno para elegir dónde va la partida nueva y el otro para elegir cuál cargar
	_connect_submenu(new_game_button, save_slots_menu, save_slots_menu.open.bind(SaveSlots.Mode.NEW))
	_connect_submenu(load_game_button, save_slots_menu, save_slots_menu.open.bind(SaveSlots.Mode.LOAD))


# El botón abre el submenú, y cuando el submenú se cierra vuelve el menú inicial.
func _connect_submenu(button: BaseButton, submenu: Control, open := Callable()) -> void:
	if open.is_null():
		open = submenu.show
	submenu.hide()
	button.pressed.connect(func():
		initial_menu.hide()
		open.call())
	if not submenu.hidden.is_connected(_back_to_initial_menu):
		submenu.hidden.connect(_back_to_initial_menu)


func _back_to_initial_menu() -> void:
	initial_menu.show()
	MenuUI.grab_focus_silent(new_game_button)
