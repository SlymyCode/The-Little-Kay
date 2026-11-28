class_name BushProjectile
extends EnemyProjectile
## Semilla del Bush: va derecho para donde la tiró el bush y se rompe contra lo que sea.
## Si se parrea vuelve derecho al bush.

@export var max_speed: float = 150
@export var acceleration: float = 45

var direction: Vector2 # la pone el bush al disparar


func _move(delta: float) -> void:
	velocity = velocity.move_toward(direction * max_speed, acceleration * delta)
	if move_and_collide(velocity * delta):
		kill_projectile()


func _send_back() -> void:
	direction = global_position.direction_to(shooter.hit_center())
	velocity = direction * max_speed
