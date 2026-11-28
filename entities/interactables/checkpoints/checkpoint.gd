class_name Checkpoint
extends Node2D

enum Phase { INACTIVE, ACTIVATING, ACTIVE, DEACTIVATING }

@export var respawn_location: Marker2D
@export var checkpoint_anim: AnimationPlayer

var phase := Phase.INACTIVE
var respawn_position: Vector2
var player: Player

func _ready() -> void:
	respawn_position = respawn_location.global_position
	checkpoint_anim.animation_finished.connect(_on_animation_finished)
	_set_phase(Phase.INACTIVE)

func _process(_delta: float) -> void:
	# el player activó otro checkpoint: este se apaga
	if phase == Phase.ACTIVE and player.last_respawn_pos != respawn_position:
		_set_phase(Phase.DEACTIVATING)

func _on_area_2d_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	player = body as Player
	if phase == Phase.ACTIVE or phase == Phase.ACTIVATING:
		return # ya está prendido: entrar y salir de nuevo no tiene que cortar la animación
	if player.last_respawn_pos == respawn_position: # el nivel se recargó y el player apareció acá
		_set_phase(Phase.ACTIVE)
		return
	player.last_respawn_pos = respawn_position
	AudioManager.play_fx("checkpoint_sound", -20, 0.875, false)
	_set_phase(Phase.ACTIVATING)

func _set_phase(new_phase: Phase) -> void:
	phase = new_phase
	match phase:
		Phase.INACTIVE:
			checkpoint_anim.play("inactive", -1, 1.125)
		Phase.ACTIVATING:
			# si se estaba apagando, se vuelve a prender desde donde estaba
			checkpoint_anim.play("activation", -1, 1.15)
		Phase.ACTIVE:
			checkpoint_anim.play("active", -1, 1.125)
		Phase.DEACTIVATING:
			checkpoint_anim.play("activation", -1, -1.15, true) # la activación al revés

func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name != &"activation":
		return
	if phase == Phase.ACTIVATING:
		_set_phase(Phase.ACTIVE)
	elif phase == Phase.DEACTIVATING:
		_set_phase(Phase.INACTIVE)
