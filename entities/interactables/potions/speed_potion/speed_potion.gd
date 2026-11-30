extends PotionBase

@export var multiplier: float = 1.5
@export var duration: float = 5.0

func _apply_effect(player: Player) -> void:
	player.effects.apply_speed_boost(multiplier, duration)
