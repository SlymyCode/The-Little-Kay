class_name Bush
extends ShooterPlant
## Dispara una semilla derecho para adelante (BushProjectile). El dibujo mira a la izquierda:
## para que dispare a la derecha dalo vuelta en el nivel (scale.x = -1).


func shoot() -> void:
	_play_shoot_sound()
	var shot: BushProjectile = _spawn_projectile(%SpawnPoint.global_position)
	shot.direction = Vector2(-scale.x, 0)
