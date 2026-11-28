extends Control
## Pantalla de créditos. Para cambiar los nombres editá el label "Names" de cada sección en la escena
## (un nombre por línea).

@export var button_back: CustomButton


func _ready() -> void:
	visibility_changed.connect(func():
		if is_visible_in_tree():
			MenuUI.grab_focus_silent(button_back))
