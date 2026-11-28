extends Node

signal save_game_notification(save_dict: Dictionary)

const SAVE_CONFIG_PATH := "user://save_config_file.tlk"
const OLD_SAVE_PATH := "user://save_game_file.tlk" # el guardado único de antes de los slots

var current_slot := -1 # slot de la partida que se está jugando, ahí escribe "Guardar partida"
var slot_to_load := -1 # lo elige el menú principal y el LevelController lo carga al arrancar

func _ready() -> void:
	# el guardado viejo pasa a ser el primer slot, así nadie pierde su partida
	if FileAccess.file_exists(OLD_SAVE_PATH) and not FileAccess.file_exists(_slot_path(0)):
		DirAccess.rename_absolute(OLD_SAVE_PATH, _slot_path(0))

func save_config(settings: Dictionary) -> void:
	_write(SAVE_CONFIG_PATH, settings)

func load_config() -> Dictionary:
	return _read(SAVE_CONFIG_PATH)

func save_game() -> void:
	if current_slot < 0: # la partida no arrancó desde el menú (por ej. main.tscn corrido desde el editor)
		return
	var save_dict := {}
	save_game_notification.emit(save_dict)
	if save_dict.is_empty():
		return
	_write(_slot_path(current_slot), save_dict)

# vacío si el slot no tiene partida
func read_slot(slot: int) -> Dictionary:
	if not FileAccess.file_exists(_slot_path(slot)):
		return {}
	return _read(_slot_path(slot))

func delete_slot(slot: int) -> void:
	DirAccess.remove_absolute(_slot_path(slot))
	if current_slot == slot:
		current_slot = -1

func _slot_path(slot: int) -> String:
	return "user://save_slot_%d.tlk" % (slot + 1)

func _write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_line(JSON.stringify(data))
	file.close()

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var data = JSON.parse_string(file.get_line())
	file.close()
	return data if data is Dictionary else {}
