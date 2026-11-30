class_name Plant
extends ShooterPlant
## Dispara una semilla que persigue al player (PlantProjectile).


func shoot() -> void:
	_spawn_projectile(%SpawnPoint.global_position)
