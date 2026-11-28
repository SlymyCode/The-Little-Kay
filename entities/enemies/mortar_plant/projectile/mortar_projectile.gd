class_name MortarProjectile
extends EnemyProjectile
## Semilla de la MortarPlant. Solo recibe la velocidad inicial, de ahí la gravedad hace el resto.
## Explota contra cualquier cosa sólida. Si se parrea cae en arco sobre su planta.

var gravity := 400.0 # la pone la planta al disparar


func _move(delta: float) -> void:
	velocity.y += gravity * delta
	var collision := move_and_collide(velocity * delta)
	if collision:
		_on_hit_solid(collision)


# contra una pared o el piso se rompe (FrostProjectile se queda en el piso)
func _on_hit_solid(_collision: KinematicCollision2D) -> void:
	kill_projectile()


func _send_back() -> void:
	var to_shooter := shooter.hit_center() - global_position
	var flight_time := clampf(absf(to_shooter.x) / 120.0, 0.35, 1.2)
	velocity.x = to_shooter.x / flight_time
	velocity.y = to_shooter.y / flight_time - 0.5 * gravity * flight_time
