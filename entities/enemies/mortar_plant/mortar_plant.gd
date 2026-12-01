class_name MortarPlant
extends ShooterPlant
## Cuando el player está en rango se gira hacia él y le tira una semilla en arco que le cae encima,
## como un mortero.

const AIM_OFFSET := Vector2(0, 7) # el medio del hurtbox del player

## Cuánto sube el arco por encima del más alto de los dos (la planta o el player).
@export_range(8, 300, 1, "or_greater", "suffix:px") var arc_height: float = 50.0
## Qué tan rápido cae la semilla. Más gravedad = tiro más rápido.
@export_range(50, 2000, 10, "or_greater", "suffix:px/s²") var shot_gravity: float = 420.0

@onready var pivot: Node2D = $Pivot
@onready var spawn_point: Marker2D = $Pivot/SpawnPoint


func shoot() -> void:
	if not target: # el player se fue mientras la planta se abría
		return
	var aim := target.global_position + AIM_OFFSET
	if signf(aim.x - global_position.x) != pivot.scale.x: # el player se pasó al otro lado mientras se abría
		aim.x = 2.0 * global_position.x - aim.x # tira para donde mira, a la misma distancia pero espejado
	_play_shoot_sound()
	_spawn_shell(aim)


## Tira una semilla en arco que cae en `to`.
func _spawn_shell(to: Vector2) -> MortarProjectile:
	var shell: MortarProjectile = _spawn_projectile(spawn_point.global_position)
	shell.gravity = shot_gravity
	shell.velocity = launch_velocity(spawn_point.global_position, to)
	return shell


# velocidad para subir arc_height px sobre el punto más alto y caer en `to`
func launch_velocity(from: Vector2, to: Vector2) -> Vector2:
	var apex_y := minf(from.y, to.y) - arc_height
	var time_up := sqrt(2.0 * (from.y - apex_y) / shot_gravity)
	var time_down := sqrt(2.0 * (to.y - apex_y) / shot_gravity)
	var velocity_at_start := Vector2((to.x - from.x) / (time_up + time_down), -shot_gravity * time_up)
	# la semilla suma la gravedad antes de moverse cada frame: medio paso menos la deja justo en la curva
	velocity_at_start.y -= shot_gravity * 0.5 / Engine.physics_ticks_per_second
	return velocity_at_start


func _face_target() -> void:
	var offset := target.global_position.x - global_position.x
	if absf(offset) > 4.0: # justo encima: sigue mirando para donde estaba
		pivot.scale.x = signf(offset) # el dibujo mira a la derecha
