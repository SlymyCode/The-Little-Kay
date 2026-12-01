class_name Plant
extends ShooterPlant
## Dispara una semilla que persigue al player (PlantProjectile).


func shoot() -> void:
	_play_shoot_sound()
	_spawn_projectile(%SpawnPoint.global_position)
