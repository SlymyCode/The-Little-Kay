extends Camera2D

## Cuánto baja la cámara al mirar hacia abajo, y a qué velocidad (px por segundo)
@export var look_down_distance: float = 48.0
@export var look_down_speed: float = 120.0

var base_offset: Vector2
var look_down: float = 0.0
var shake_strength: float = 0.0
var shake_duration: float = 0.0
var shake_time: float = 0.0

func _ready() -> void:
	base_offset = offset
	reset_smoothing()
	Events.camera_shake_requested.connect(shake)
	Events.camera_freeze_requested.connect(freeze)
	Events.player_teleported.connect(follow_again)

func _process(delta: float) -> void:
	var target := 0.0
	if _wants_to_look_down():
		target = look_down_distance
	look_down = move_toward(look_down, target, look_down_speed * delta)
	var look_offset := base_offset + Vector2(0, roundf(look_down))

	if shake_time > 0.0:
		shake_time -= delta
		var fade := maxf(shake_time, 0.0) / shake_duration
		offset = look_offset + (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_strength * fade).round()
	else:
		offset = look_offset

# Solo mira abajo si Kay está quieto en el piso
func _wants_to_look_down() -> bool:
	var player := get_parent() as Player
	return Input.is_action_pressed("move_down") and player.can_move and player.is_on_floor() and absf(player.velocity.x) < 1.0

func shake(strength: float, duration: float) -> void:
	shake_strength = strength
	shake_duration = duration
	shake_time = duration

# Deja de seguir al player (al caer al vacío)
func freeze() -> void:
	var frozen_position := global_position
	top_level = true
	global_position = frozen_position

# Después de teletransportar al player: lo vuelve a seguir y salta directo al lugar nuevo
func follow_again() -> void:
	top_level = false
	position = Vector2.ZERO
	await get_tree().physics_frame
	reset_smoothing()
