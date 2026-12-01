extends PotionBase

@export var duration: float = 5.0

func _apply_effect(player: Player) -> void:
	player.effects.invincibility.start(duration)
