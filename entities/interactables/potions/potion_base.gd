class_name PotionBase
extends Area2D

const PICKUP_HIT_STOP: float = 0.03 # mini freeze al agarrarla

## Segundos hasta que vuelve a aparecer después de agarrarla. En 0 no vuelve.
@export var respawn_time: float = 0.0

@onready var pickup_burst: PixelBurst = $PickupBurst # sus colores se cambian en la escena de cada poción

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		AudioManager.play_fx("potion_sound",-4 ,1.5, false)
		_apply_effect(body)
		_burst()
		body.hit_stop(PICKUP_HIT_STOP)
		if respawn_time <= 0.0:
			queue_free()
			return
		_set_available(false)
		get_tree().create_timer(respawn_time, false).timeout.connect(_respawn)

func _respawn() -> void:
	_set_available(true)
	_burst()

func _set_available(available: bool) -> void:
	visible = available
	set_deferred("monitoring", available)

# Usa una copia de las partículas, porque burst() las borra cuando terminan
func _burst() -> void:
	var burst: PixelBurst = pickup_burst.duplicate()
	add_child(burst)
	burst.burst()

func _apply_effect(_player: Player) -> void:
	pass
