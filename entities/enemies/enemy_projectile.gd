class_name EnemyProjectile
extends CharacterBody2D
## Base de los proyectiles enemigos: duración, daño al player, la zona invulnerable de la cabeza,
## el parry (uno perfecto lo devuelve al que lo tiró) y las partículas al morir.
## Cada proyectil solo pone cómo se mueve (_move) y cómo vuelve con un parry perfecto (_send_back).

@export var lifespan: float = 6.0
@export var damage: int = 1
@export var knockback_strength: float = 85.0

@export var trail_particles: GPUParticles2D
@export var death_particles: GPUParticles2D

var shooter: Enemy
var time_elapsed := 0.0
var dead := false
var reflected := false

@onready var damage_area: Area2D = $DamageArea


func _ready() -> void:
	if trail_particles:
		tree_exited.connect(trail_particles.queue_free)
		Events.pixel_perfect_requested.emit(trail_particles, PixelPerfectLayer.FRONT)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if reflected:
		if not is_instance_valid(shooter) or shooter.dead: # el enemigo al que se lo devolvieron ya no está
			kill_projectile()
			return
		hit_enemies()

	_move(delta)

	time_elapsed += delta
	if time_elapsed >= lifespan:
		kill_projectile()


## Cómo se mueve cada frame (y qué pasa si choca con algo sólido).
func _move(_delta: float) -> void:
	pass


func on_parried(_player: Player, perfect: bool) -> void:
	if not perfect or not is_instance_valid(shooter) or shooter.dead:
		kill_projectile()
		return
	reflected = true
	time_elapsed = 0.0
	_send_back()


## Parry perfecto: cómo vuelve hacia el que lo tiró.
func _send_back() -> void:
	velocity = -velocity


func kill_projectile() -> void:
	if dead:
		return
	dead = true

	Events.pixel_perfect_requested.emit(death_particles, PixelPerfectLayer.FRONT) # esto las saca del proyectil, así no se borran con él
	death_particles.emitting = true
	death_particles.finished.connect(death_particles.queue_free)

	trail_particles.emitting = false
	trail_particles.lifetime = 0.12

	damage_area.set_deferred("monitoring", false)
	%Collision.set_deferred("disabled", true)
	hide()
	get_tree().create_timer(trail_particles.lifetime).timeout.connect(queue_free)


# devuelto con un parry: lastima a los enemigos que toca
func hit_enemies() -> void:
	for area in damage_area.get_overlapping_areas():
		var enemy := area.get_parent() as Enemy
		if enemy and area == enemy.hit_box and not enemy.dead:
			enemy.take_damage(damage)
			kill_projectile()
			return


func hit_player(player: Player) -> void:
	var hurts := not player.is_invulnerable()
	player.apply_knockback(global_position.direction_to(player.global_position), knockback_strength, Player.KNOCKBACK_TIME)
	player.receive_damage(damage)
	if hurts:
		_on_player_hurt(player)
	kill_projectile()


## Para los proyectiles con un efecto extra en el player (FrostProjectile lo ralentiza).
func _on_player_hurt(_player: Player) -> void:
	pass


func _on_damage_area_area_entered(area: Area2D) -> void:
	if dead or reflected:
		return
	if area.is_in_group("player_hurtbox"):
		hit_player(area.get_parent())
	elif area.is_in_group("player_invulnerable_zone"): # la parte de arriba de la cabeza lo frena
		var player: Player = area.get_parent()
		player.apply_flash_fx("top")
		kill_projectile()
