extends CustomButton
## Cierra `menu` al apretarlo, o con ui_cancel (Esc).

@export var menu: Node


func _ready() -> void:
	super()
	pressed.connect(close_menu)


func _process(_delta: float) -> void:
	if menu.is_visible_in_tree() and Input.is_action_just_pressed("ui_cancel"):
		MenuUI.play_click_sound()
		close_menu()


func close_menu() -> void:
	menu.hide()
