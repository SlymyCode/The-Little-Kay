class_name LevelController
extends Node

const MAIN_MENU_SCENE := "res://menus/main_menu/main_menu.tscn"
const CUTSCENE_PLAYER := preload("res://cutscenes/cutscene_player.tscn")

signal level_loaded(index: int)

@export var levels: Array[PackedScene]
@export var start_level: int = 0
@export var player: Player
@export var fade_duration: float = 1
@export var hazard_fade_duration: float = 0.2
@export var fading_rect: ColorRect

@export_group("Cutscenes")
## Sale al empezar una partida nueva desde el menú (no al cargar, ni corriendo main.tscn desde el editor).
@export var intro_cutscene: Cutscene
## Sale cuando se termina el último nivel (al rescatar a la princesa). Después vuelve al menú principal.
@export var ending_cutscene: Cutscene

@export_group("Level counter")
@export var counter_enabled: bool = true
@export var counter_first_number: int = 1
@export var counter_on_restart: bool = false
@export var level_counter: LevelCounter

var current_index: int
var current_level: Node
var game_completed := false # ya se rescató a la princesa en esta partida
var _default_limits: Rect2i

func _ready() -> void:
	var camera := _camera()
	_default_limits = Rect2i(camera.limit_left, camera.limit_top,
		camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
	_setup_counter()
	Events.level_completed.connect(next_level)
	Events.princess_rescued.connect(_finish_game)
	Events.player_died.connect(restart_level.bind(true))
	Events.player_fell.connect(restart_level.bind(true))
	Events.hazard_respawn.connect(teleport_to_checkpoint)
	SaveManager.save_game_notification.connect(save_game_data)

	if SaveManager.slot_to_load >= 0:
		load_game_data.call_deferred(SaveManager.read_slot(SaveManager.slot_to_load))
		SaveManager.slot_to_load = -1
	else:
		HeartPotion.reset_collected()
		level_loaded.connect(func(_index): SaveManager.save_game(), CONNECT_ONE_SHOT) # así la partida nueva aparece en su slot
		_start_new_game.call_deferred()

func _start_new_game() -> void:
	var with_intro := intro_cutscene != null and SaveManager.current_slot >= 0
	if with_intro:
		player.can_move = false
		player.set_physics_process(false) # todavía no hay nivel: que no se caiga mientras pasa la intro
		await _play_cutscene(intro_cutscene)
		player.set_physics_process(true)
	change_level(start_level, false, with_intro)

func next_level() -> void:
	if current_index + 1 < levels.size():
		change_level.call_deferred(current_index + 1)
	else:
		_finish_game()

# se rescató a la princesa (o se salió por la puerta del último nivel): la partida queda completada,
# sale la cutscene final y vuelve al menú principal
func _finish_game() -> void:
	player.can_move = false
	AudioManager.stop_music(fade_duration)
	await _fade_to_black(fade_duration).finished
	game_completed = true
	SaveManager.save_game()
	if ending_cutscene:
		await _play_cutscene(ending_cutscene)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

# la cutscene tapa todo; cuando termina, la pantalla queda negra
func _play_cutscene(cutscene: Cutscene) -> void:
	var cutscene_player: CutscenePlayer = CUTSCENE_PLAYER.instantiate()
	add_child(cutscene_player)
	await cutscene_player.play(cutscene)
	fading_rect.modulate = Color.WHITE
	cutscene_player.queue_free()

func restart_level(from_checkpoint: bool) -> void:
	change_level.call_deferred(current_index, from_checkpoint)

func teleport_to_checkpoint() -> void:
	player.can_move = false
	await _fade_to_black(hazard_fade_duration).finished
	player.global_position = player.last_respawn_pos
	player.velocity = Vector2.ZERO
	Events.player_teleported.emit()
	await get_tree().create_timer(0.25).timeout
	player.state_machine.change_state("Idle")
	_fade_from_black(hazard_fade_duration)
	player.can_move = true

## `after_intro`: el contador gira del 00 al primer nivel.
func change_level(index: int, from_checkpoint: bool = false, after_intro: bool = false) -> void:
	var first_level = current_level == null
	var previous_index: int = current_index

	player.can_move = false

	if not first_level:
		fading_rect.modulate = Color.TRANSPARENT
		await _fade_to_black(fade_duration).finished
		current_level.queue_free()
	
	current_index = index
	current_level = levels[index].instantiate()
	add_child(current_level)
	_apply_camera_limits()

	if from_checkpoint:
		player.global_position = player.last_respawn_pos
	else:
		player.global_position = current_level.get_node("PlayerSpawn").global_position
		player.last_respawn_pos = player.position
	player.velocity = Vector2.ZERO
	Events.player_teleported.emit()
	player.is_first_frame = true
	player.state_machine.change_state("Idle")
	
	level_loaded.emit(index)

	var this_level: Node = current_level
	var counter_time: float = _show_level_counter(first_level, previous_index, index, after_intro)

	if first_level and not after_intro:
		await get_tree().process_frame
	else:
		await get_tree().create_timer(maxf(1.2, counter_time)).timeout

	# la música de los niveles arranca cuando aparece el nivel (si el player murió, vuelve a su velocidad)
	AudioManager.speed_up_music()
	AudioManager.play_level_music()
	await _fade_from_black(fade_duration).finished
	if level_counter != null and this_level == current_level:
		level_counter.hide_counter()
	player.can_move = true

# la pantalla negra (fading_rect) tapa el nivel...
func _fade_to_black(time: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(fading_rect, "modulate", Color.WHITE, time)
	return tween

# ...y lo destapa
func _fade_from_black(time: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(fading_rect, "modulate", Color.TRANSPARENT, time)
	return tween

func _camera() -> Camera2D:
	return player.get_node("PlayerCamera")

func _apply_camera_limits() -> void:
	var camera := _camera()
	for child in current_level.get_children():
		if child is CameraLimits:
			child.apply_to(camera)
			return
	camera.limit_left = _default_limits.position.x
	camera.limit_top = _default_limits.position.y
	camera.limit_right = _default_limits.end.x
	camera.limit_bottom = _default_limits.end.y

func _setup_counter() -> void:
	if not counter_enabled or fading_rect == null:
		return
	if level_counter == null:
		level_counter = preload("res://levels/level_counter.tscn").instantiate()
		fading_rect.add_child(level_counter)

func _show_level_counter(first_level: bool, previous_index: int, index: int, after_intro: bool) -> float:
	if not counter_enabled or level_counter == null:
		return 0.0
	level_counter.total = levels.size()
	var number: int = index + counter_first_number
	if after_intro:
		return level_counter.play(number - 1, number) # 00 -> 01
	if first_level or (index == previous_index and not counter_on_restart):
		level_counter.set_value(number)
		return 0.0
	return level_counter.play(previous_index + counter_first_number, number)

func save_game_data(save_dict: Dictionary) -> void:
	save_dict["game"] = {
		"level_index": current_index,
		"collected_hearts": HeartPotion.collected.keys(),
		"completed": game_completed,
	}
	save_dict["player"] = {
		"max_hp": player.max_hp,
		"hp": maxi(player.current_hp, 1),
		"energy": player.energy,
	}
	# una partida completada se carga en el último nivel desde el principio, así que no guarda el checkpoint
	if game_completed:
		save_dict["game"]["level_index"] = levels.size() - 1
	else:
		save_dict["player"]["respawn_x"] = player.last_respawn_pos.x
		save_dict["player"]["respawn_y"] = player.last_respawn_pos.y

func load_game_data(save_dict: Dictionary) -> void:
	var index: int = int(save_dict.get("game", {}).get("level_index", start_level))
	if index < 0 or index >= levels.size():
		index = start_level
	game_completed = bool(save_dict.get("game", {}).get("completed", false))
	if game_completed:
		index = levels.size() - 1

	var data: Dictionary = save_dict.get("player", {})

	var saved_max_hp: int = clampi(int(data.get("max_hp", player.max_hp)), player.max_hp, player.max_hp_limit)
	if saved_max_hp != player.max_hp:
		player.max_hp = saved_max_hp
		Events.max_health_updated.emit(player.max_hp)

	HeartPotion.collected.clear()
	for id in save_dict.get("game", {}).get("collected_hearts", []):
		HeartPotion.collected[str(id)] = true

	player.current_hp = clampi(int(data.get("hp", player.max_hp)), 1, player.max_hp)
	player.energy = clampi(int(data.get("energy", 0)), 0, player.max_energy)
	Events.health_updated.emit(player.current_hp)
	Events.energy_updated.emit(player.energy)

	var has_checkpoint: bool = data.has("respawn_x") and data.has("respawn_y")
	if has_checkpoint:
		player.last_respawn_pos = Vector2(data["respawn_x"], data["respawn_y"])
	change_level(index, has_checkpoint)
