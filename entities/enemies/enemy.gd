class_name Enemy
extends CharacterBody2D

@export var max_health: int = 3
## Lo que tarda en deshacerse cuando muere.
@export_range(0.1, 3.0, 0.05, "suffix:s") var death_time: float = 0.55

var health: int
var dead: bool = false
var hit_box: Area2D

func _ready() -> void:
	health = max_health
	for child in get_children():
		if child is Area2D and child.name.to_lower() == "hitbox":
			hit_box = child

func hit_center() -> Vector2:
	if hit_box:
		for child in hit_box.get_children():
			if child is CollisionShape2D:
				return child.global_position
		return hit_box.global_position
	return global_position

func take_damage(amount: int) -> void:
	AudioManager.play_fx("damage_sound", -8, 1, true)
	if dead:
		return
	health -= amount
	modulate = Color(10, 10, 10)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.12)
	if health <= 0:
		dead = true
		Events.enemy_killed.emit()
		die()

func die() -> void:
	set_physics_process(false)
	set_deferred("collision_layer", 0) # el player no le puede volver a pegar mientras se deshace
	for child in get_children():
		if child is Area2D: # y ya no lastima
			child.set_deferred("monitoring", false)
			child.set_deferred("monitorable", false)
		elif child is AnimationPlayer:
			child.pause() # se deshace en el frame en que murió

	var sprite := _main_sprite()
	if not sprite:
		queue_free()
		return
	var disintegration := Disintegration.new()
	add_child(disintegration)
	disintegration.finished.connect(queue_free)
	disintegration.start(sprite, death_time)

func _main_sprite() -> Sprite2D:
	for child in get_children():
		if child is Sprite2D:
			return child
	return find_child("*Sprite*", true, false) as Sprite2D # la mortar plant lo tiene adentro de Pivot
