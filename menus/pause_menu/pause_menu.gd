extends CanvasLayer

@export var pause: Button
@export var pause_bg: ColorRect
@export var menu: ColorRect
@export var settings: Control
@export var continue_button: CustomButton

func _ready() -> void:
	settings.hidden.connect(_on_settings_hidden)

func _process(_delta: float) -> void:
	var paused := get_tree().paused
	if Input.is_action_just_pressed("pause_game") and not settings.visible:
		if paused or _can_pause():
			AudioManager.play_fx("menu_sound", -8, 1, true)
			_set_paused(not paused)
	elif paused and menu.visible and (Input.is_action_just_pressed("pause_game") or Input.is_action_just_pressed("ui_cancel")):
		AudioManager.play_fx("menu_sound", -8, 1, true)
		_set_paused(false)

# no mientras se muere o la pantalla se pone negra (cambio de nivel, respawn por hazard):
# la pausa congelaría el fade a la mitad
func _can_pause() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Player
	return player == null or (player.can_move and not player.is_dying())

func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	_show_pause_menu(paused)

func _show_pause_menu(shown: bool) -> void:
	pause.visible = shown
	pause_bg.visible = shown
	menu.visible = shown
	if shown:
		MenuUI.grab_focus_silent(continue_button)

func _on_continue_pressed() -> void:
	_set_paused(false)

# al cerrar los settings vuelve el menú de pausa (si se cierran por otra cosa, no)
func _on_settings_hidden() -> void:
	if get_tree().paused:
		_show_pause_menu(true)

func _on_settings_pressed() -> void:
	_show_pause_menu(false)
	settings.show()

func _on_save_game_pressed() -> void:
	SaveManager.save_game() # en el slot donde se creó o desde el que se cargó la partida

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(LevelController.MAIN_MENU_SCENE)
