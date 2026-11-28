class_name Bush
extends ShooterPlant
## Dispara una semilla derecho para adelante (BushProjectile). El dibujo mira a la izquierda:
## para que dispare a la derecha dalo vuelta en el nivel (scale.x = -1).


func shoot() -> void:
	var shot: BushProjectile = projectile.instantiate()
	shot.direction = Vector2(-scale.x, 0)
	shot.shooter = self
	get_parent().add_child(shot) # hija del nivel, así desaparece cuando el nivel se recarga
	shot.global_position = %SpawnPoint.global_position
