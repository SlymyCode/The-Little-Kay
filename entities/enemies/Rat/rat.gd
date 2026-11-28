@tool
class_name Rat
extends Enemy
## Camina desde donde está puesta (punto A) hasta `patrol_distance` px al costado (punto B),
## espera en idle y vuelve. Así para siempre.

enum Mode { WALKING, WAITING }

const ARRIVE_DISTANCE := 2.0
const WALK_ANIM_SPEED := 40.0 # la animación de caminar está hecha para esta velocidad, si la rata es más rápida se anima más rápido
const PREVIEW_COLOR := Color(1.0, 0.55, 0.3, 0.8)

@export_group("Patrol")
## Distancia del punto A al B. En negativo va para la izquierda.
@export_range(-1000, 1000, 1, "or_greater", "or_less", "suffix:px") var patrol_distance: float = 64.0:
	set(value):
		patrol_distance = value
		queue_redraw()
@export_range(1, 200, 1, "or_greater", "suffix:px/s") var speed: float = 40.0
## Cuánto espera en idle en cada punta.
@export_range(0, 10, 0.05, "or_greater", "suffix:s") var wait_time: float = 1.2

@export_group("Damage")
@export var collision_damage: int = 1
@export var knockback_strength: float = 100.0

@export_group("")
@export var rat_animation: AnimationPlayer

@onready var rat_sprite: Sprite2D = $RatSprite

var mode := Mode.WALKING
var point_a: float
var point_b: float
var target_x: float
var wait_left := 0.0
var player_colliding: Player

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	super()
	point_a = global_position.x
	point_b = point_a + patrol_distance
	target_x = point_b
	var player := get_tree().get_first_node_in_group("player")
	if player:
		add_collision_exception_with(player) # atraviesa al player, solo lo lastima
	_set_mode(Mode.WALKING)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not is_on_floor():
		velocity += get_gravity() * delta

	match mode:
		Mode.WALKING:
			var offset := target_x - global_position.x
			var wall_ahead := is_on_wall() and signf(get_wall_normal().x) == -signf(offset)
			if absf(offset) <= ARRIVE_DISTANCE or wall_ahead:
				_set_mode(Mode.WAITING)
			else:
				velocity.x = signf(offset) * speed
		Mode.WAITING:
			wait_left -= delta
			if wait_left <= 0.0:
				target_x = point_a if target_x == point_b else point_b
				_set_mode(Mode.WALKING)

	if player_colliding:
		var knockback_direction := global_position.direction_to(player_colliding.global_position)
		player_colliding.apply_knockback(knockback_direction, knockback_strength, 0.12)
		player_colliding.receive_damage(collision_damage)

	move_and_slide()

func _set_mode(new_mode: Mode) -> void:
	mode = new_mode
	match mode:
		Mode.WALKING:
			rat_sprite.flip_h = target_x > global_position.x # se gira antes de que se vea el primer frame de caminar
			rat_animation.play("walk", -1, speed / WALK_ANIM_SPEED)
		Mode.WAITING:
			velocity.x = 0.0
			wait_left = wait_time
			rat_animation.play("idle")

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_hurtbox"):
		player_colliding = area.get_parent()

func _on_hitbox_area_exited(area: Area2D) -> void:
	if area.is_in_group("player_hurtbox"):
		player_colliding = null

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var feet := Vector2(0, 8)
	var end := feet + Vector2(patrol_distance, 0)
	draw_line(feet, end, PREVIEW_COLOR)
	draw_rect(Rect2(end - Vector2(12, 12), Vector2(24, 12)), PREVIEW_COLOR, false)
