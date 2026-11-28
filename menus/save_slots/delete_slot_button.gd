class_name DeleteSlotButton
extends Button
## La ✕ al lado de cada slot de SaveSlots.


func _ready() -> void:
	MenuUI.setup(self)


func _input(event: InputEvent) -> void:
	MenuUI.handle_focus(self, event)
