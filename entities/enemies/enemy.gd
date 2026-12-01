class_name Enemy
extends CharacterBody2D

const HIT_SPARKS := preload("res://effects/hit_sparks.tscn")

@export var max_health: int = 3
## El área con la que lastima al player y recibe los proyectiles devueltos.
@export var hit_box: Area2D
## Lo que tarda en deshacerse cuando muere.
@export_range(0.1, 3.0, 0.05, "suffix:s") var death_time: float = 0.55
## Sonido al morir: el nombre de uno de la lista del AudioManager.
@export var death_sound: String = "enemy_death_sound"

@export_group("Contact")
## Daño y empuje que le hace al player cuando lo toca.
@export var collision_damage: int = 1
@export var knockback_strength: float = 100.0

var health: int
var dead: bool = false
var player_colliding: Player

func _ready() -> void:
	health = max_health
	if hit_box == null:
		push_error("%s no tiene asignado el hit_box" % name)
		return
	hit_box.area_entered.connect(_on_hit_box_area_entered)
	hit_box.area_exited.connect(_on_hit_box_area_exited)

# mientras lo sigue tocando lo vuelve a lastimar cuando se le terminan los i-frames
func _physics_process(_delta: float) -> void:
	if player_colliding:
		_hurt_player(player_colliding)

func _hurt_player(player: Player) -> void:
	player.apply_knockback(global_position.direction_to(player.global_position), knockback_strength, Player.KNOCKBACK_TIME)
	player.receive_damage(collision_damage)

func _on_hit_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_hurtbox"):
		player_colliding = area.get_parent()
		_hurt_player(player_colliding)

func _on_hit_box_area_exited(area: Area2D) -> void:
	if area.is_in_group("player_hurtbox"):
		player_colliding = null

func hit_center() -> Vector2:
	if hit_box:
		for child in hit_box.get_children():
			if child is CollisionShape2D:
				return child.global_position
		return hit_box.global_position
	return global_position

func take_damage(amount: int) -> void:
	if dead:
		return
	AudioManager.play_fx_at("damage_sound", global_position, -8, true)
	PixelBurst.spawn(HIT_SPARKS, self, hit_center())
	health -= amount
	modulate = Color(10, 10, 10)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.12)
	if health <= 0:
		Events.enemy_killed.emit()
		die()

## Se puede llamar más de una vez (por ej. la vela puede chocar y recibir un golpe a la vez): solo muere una.
func die() -> void:
	if dead:
		return
	dead = true
	AudioManager.play_fx_at(death_sound, global_position, -4, true)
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
