class_name PlantProjectile
extends EnemyProjectile
## Semilla de la Plant: persigue al player mientras está en su FollowArea y frena cuando sale.
## Rebota en las paredes. Si se parrea persigue a su planta.

@export var max_speed: float = 150
@export var acceleration: float = 45
@export var friction: float = 20
@export var bounciness: float = 1

var target: Node2D


func _move(delta: float) -> void:
	if target:
		var chase := shooter.hit_center() if reflected else target.global_position
		velocity = velocity.move_toward(global_position.direction_to(chase) * max_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	var collision := move_and_collide(velocity * delta)
	if collision:
		var collider := collision.get_collider()
		if collider is TileMapLayer or collider is MovingPlatform:
			velocity = velocity.bounce(collision.get_normal()) * bounciness
		else:
			kill_projectile()


func _send_back() -> void:
	target = shooter
	velocity = -velocity


func _on_follow_area_body_entered(body: Node2D) -> void:
	if body is Player and not reflected:
		target = body


func _on_follow_area_body_exited(body: Node2D) -> void:
	if body is Player and not reflected:
		target = null
