class_name FrostProjectile
extends MortarProjectile
## Semilla de la FrostPlant: además del daño ralentiza al player un rato.
## Cuando cae al piso se queda ahí soltando escarcha `puddle_time` segundos:
## pisarla lastima y ralentiza igual que un golpe directo, y la semilla desaparece.
## Si se la devuelve a la planta con un parry solo hace daño.

const SAME_SPOT_DISTANCE := 10.0 # si una semilla cae así de cerca de otra escarcha, la reemplaza

@export var puddle_particles: GPUParticles2D
@export var puddle_area: Area2D

var slow_multiplier := 0.5 # estas tres las pone la planta al disparar
var slow_time := 2.5
var puddle_time := 2.5

var on_floor := false
var puddle_left := 0.0

func _ready() -> void:
	super()
	tree_exited.connect(puddle_particles.queue_free)
	Events.pixel_perfect_requested.emit(puddle_particles, PixelPerfectLayer.FRONT)

func _physics_process(delta: float) -> void:
	if not on_floor:
		super(delta)
		return
	if dead:
		return
	puddle_left -= delta
	if puddle_left <= 0.0:
		_melt()
		return
	# se chequea cada frame: si el player la pisó siendo invulnerable, le pega cuando se le termina
	for area in puddle_area.get_overlapping_areas():
		if area.is_in_group("player_hurtbox") and not area.get_parent().is_invulnerable():
			hit_player(area.get_parent())
			return

func _on_hit_solid(collision: KinematicCollision2D) -> void:
	var level_floor := collision.get_collider() is TileMapLayer and collision.get_normal().dot(Vector2.UP) > 0.7
	if reflected or not level_floor: # paredes, techos, plataformas, otros cuerpos: se rompe
		kill_projectile()
		return
	on_floor = true
	puddle_left = puddle_time
	# una sola escarcha por lugar: si se apilaran, quedarse ahí lastimaría una y otra vez
	for other in get_tree().get_nodes_in_group("frost_puddles"):
		if not other.dead and other.global_position.distance_to(global_position) < SAME_SPOT_DISTANCE:
			other._melt()
	add_to_group("frost_puddles")
	velocity = Vector2.ZERO
	trail_particles.emitting = false
	puddle_particles.global_position = global_position
	puddle_particles.emitting = true
	damage_area.set_deferred("monitoring", false)
	damage_area.set_deferred("monitorable", false) # la escarcha del piso no se puede parrear
	puddle_area.set_deferred("monitoring", true)

func kill_projectile() -> void:
	remove_from_group("frost_puddles")
	puddle_particles.emitting = false
	super()

# se terminó el tiempo (u otra semilla tomó su lugar): la escarcha se apaga, sin explosión
func _melt() -> void:
	dead = true
	remove_from_group("frost_puddles")
	puddle_particles.emitting = false
	puddle_area.set_deferred("monitoring", false)
	get_tree().create_timer(puddle_particles.lifetime).timeout.connect(queue_free)

func _on_damage_area_area_entered(area: Area2D) -> void:
	if not on_floor:
		super(area)

func _on_player_hurt(player: Player) -> void:
	player.effects.slow.start(slow_time, slow_multiplier)
