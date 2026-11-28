class_name Plant
extends ShooterPlant
## Dispara una semilla que persigue al player (PlantProjectile).


func shoot() -> void:
	var shot: PlantProjectile = projectile.instantiate()
	shot.shooter = self
	get_parent().add_child(shot) # hija del nivel, así desaparece cuando el nivel se recarga
	shot.global_position = %SpawnPoint.global_position
