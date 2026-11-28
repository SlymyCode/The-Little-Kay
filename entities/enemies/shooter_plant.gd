class_name ShooterPlant
extends Enemy
## Base de las plantas que disparan (Plant, Bush, MortarPlant y FrostPlant).
## Mientras el player está en el DetectionArea hace la animación de ataque, que es la que
## llama a shoot(), espera el reload_time y vuelve a atacar. Si el player la toca, lo lastima.
## Cada planta solo pone su shoot() y, si se gira hacia el player, su _face_target().

@export_range(0, 2) var attack_speed: float = 1.0
@export_range(0, 10, 0.05, "or_greater", "suffix:s") var reload_time: float = 1.5

@export_group("Contact")
@export var collision_damage: int = 1
@export var knockback_strength: float = 125.0

@export_group("")
@export var projectile: PackedScene
@export var animator: AnimationPlayer
@export var sprite: Sprite2D

var target: Player
var attacking := false
var reload_left := 0.0
var player_colliding: Player


func _ready() -> void:
	super()
	animator.animation_finished.connect(_on_animation_finished)
	animator.play("idle")


func _physics_process(delta: float) -> void:
	reload_left -= delta
	if target and not attacking:
		_face_target() # solo entre ataques, si se gira mientras se abre parece que se traba
		if reload_left <= 0.0:
			_start_attack()

	if player_colliding:
		var knockback_direction := global_position.direction_to(player_colliding.global_position)
		player_colliding.apply_knockback(knockback_direction, knockback_strength, 0.12)
		player_colliding.receive_damage(collision_damage)


## La llama la animación de ataque.
func shoot() -> void:
	pass


## Para las plantas que se giran hacia el player.
func _face_target() -> void:
	pass


func _start_attack() -> void:
	attacking = true
	var idle_frame := sprite.frame
	animator.play("attack", -1, attack_speed)
	# si ya estaba medio abierta sigue desde ahí, así no se cierra y se vuelve a abrir
	animator.seek(_attack_time_of(idle_frame), true)


# en qué momento del ataque aparece ese frame mientras se abre (0 si no aparece)
func _attack_time_of(frame: int) -> float:
	var attack := animator.get_animation("attack")
	var track := attack.find_track(NodePath(String(get_path_to(sprite)) + ":frame"), Animation.TYPE_VALUE)
	var shot_track := attack.find_track(^".", Animation.TYPE_METHOD)
	var shot_time := attack.track_get_key_time(shot_track, 0) if shot_track != -1 else attack.length
	for key in attack.track_get_key_count(track):
		var time := attack.track_get_key_time(track, key)
		if time >= shot_time: # después del disparo ya se está cerrando, de ahí no sirve arrancar
			break
		if attack.track_get_key_value(track, key) == frame:
			return time
	return 0.0


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"attack":
		attacking = false
		reload_left = reload_time
		animator.play("idle")


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body is Player:
		target = body


func _on_detection_area_body_exited(body: Node2D) -> void:
	if body is Player:
		target = null


func _on_hit_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_hurtbox"):
		player_colliding = area.get_parent()


func _on_hit_box_area_exited(area: Area2D) -> void:
	if area.is_in_group("player_hurtbox"):
		player_colliding = null
