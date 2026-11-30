class_name SaveSlots
extends Control
## Los slots de guardado, sobre el pergamino de settings. Se abre desde el menú principal con open():
## NEW: la partida nueva se crea en el slot elegido (si el slot ya tiene partida pide apretarlo de nuevo).
## LOAD: un slot con partida la arranca.
## En los dos casos, de ahí en más "Guardar partida" en la pausa guarda en ese slot.
## La ✕ al lado de un slot con partida la borra (apretándola dos veces). Supr sobre un slot hace lo mismo.

enum Mode { NEW, LOAD }

@export var mode := Mode.NEW
@export_file("*.tscn") var game_scene_path := "res://main.tscn"
@export var slots: Array[SaveSlotButton]
@export var delete_buttons: Array[DeleteSlotButton]
@export var back_button: CustomButton

var _overwrite_slot := -1 # slot esperando el segundo click
var _delete_slot := -1


func _ready() -> void:
	for i in slots.size():
		slots[i].pressed.connect(_on_slot_pressed.bind(i))
		slots[i].focus_exited.connect(_cancel_second_press.bind(i))
		delete_buttons[i].pressed.connect(_on_delete_pressed.bind(i))
		delete_buttons[i].focus_exited.connect(_cancel_second_press.bind(i))
	visibility_changed.connect(_on_visibility_changed)


func open(new_mode: Mode) -> void:
	mode = new_mode
	show()


func refresh() -> void:
	_overwrite_slot = -1
	_delete_slot = -1
	for i in slots.size():
		var save := SaveManager.read_slot(i)
		slots[i].show_save(i + 1, save)
		slots[i].set_available(mode == Mode.NEW or save.has("game"))
		_show_delete_button(i, save.has("game"))
	_link_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_DELETE):
		return
	for i in slots.size():
		if slots[i].has_focus() and not delete_buttons[i].disabled:
			MenuUI.play_click_sound()
			_on_delete_pressed(i)
			get_viewport().set_input_as_handled()


func _on_visibility_changed() -> void:
	if visible:
		refresh()
		_focus_first_slot()


func _on_slot_pressed(slot: int) -> void:
	if mode == Mode.NEW and SaveManager.read_slot(slot).has("game") and _overwrite_slot != slot:
		_overwrite_slot = slot
		slots[slot].show_message("Otra vez para sobrescribir")
		return

	SaveManager.current_slot = slot
	if mode == Mode.LOAD:
		SaveManager.slot_to_load = slot
	get_tree().change_scene_to_file(game_scene_path)


func _on_delete_pressed(slot: int) -> void:
	if _delete_slot != slot:
		_delete_slot = slot
		slots[slot].show_message("Otra vez para borrar", true)
		return

	SaveManager.delete_slot(slot)
	refresh()
	if slots[slot].disabled: # LOAD: un slot vacío no se puede elegir
		_focus_first_slot()
	else:
		MenuUI.grab_focus_silent(slots[slot])


func _cancel_second_press(slot: int) -> void:
	if _overwrite_slot == slot or _delete_slot == slot:
		refresh()


func _focus_first_slot() -> void:
	for slot in slots:
		if not slot.disabled:
			MenuUI.grab_focus_silent(slot)
			return
	MenuUI.grab_focus_silent(back_button) # no hay nada para cargar


# oculto pero ocupando su lugar, así todos los slots quedan del mismo ancho
func _show_delete_button(slot: int, shown: bool) -> void:
	var button := delete_buttons[slot]
	button.disabled = not shown
	button.focus_mode = Control.FOCUS_ALL if shown else Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP if shown else Control.MOUSE_FILTER_IGNORE
	button.modulate.a = 1.0 if shown else 0.0


# arriba / abajo pasa solo por los slots que se pueden elegir y el botón de volver, y da la vuelta
func _link_focus() -> void:
	var chain: Array[Control] = []
	for slot in slots:
		if not slot.disabled:
			chain.append(slot)
	chain.append(back_button)
	var last := chain.size() - 1
	for i in chain.size():
		var above := chain[i - 1] if i > 0 else chain[last] # desde el primero, arriba va al último
		var below := chain[i + 1] if i < last else chain[0] # y desde el último, abajo va al primero
		var row: Array[Control] = [chain[i]]
		if chain[i] is SaveSlotButton:
			row.append(delete_buttons[slots.find(chain[i])])
		for control in row:
			control.focus_neighbor_top = control.get_path_to(above)
			control.focus_neighbor_bottom = control.get_path_to(below)
