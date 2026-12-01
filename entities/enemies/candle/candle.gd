extends Enemy
## Se despierta cuando el player se acerca y, cuando entra en su ActivationArea, se le tira encima.
## Se rompe al tocar al player o el piso.

@export var candle_anim: AnimationPlayer
@export var damage_particles: GPUParticles2D

var player: Player
var attack: bool = false
var awake: bool = false
var transitioning: bool = false

func _physics_process(delta: float) -> void:
	super(delta)
	if not transitioning:
		var should_awake := player != null or attack # una vez que se tira ya no se vuelve a dormir
		if should_awake != awake:
			_transition(should_awake) # si se tira estando dormida, primero se despierta y recién después cae
		else:
			candle_anim.play("awake" if awake else "asleep")
			if attack:
				velocity += get_gravity() * delta / 2

	move_and_slide()

func _transition(to_awake: bool) -> void:
	transitioning = true
	if to_awake:
		candle_anim.play("awaking", -1, 1.725)
	else:
		candle_anim.play("awaking", -1, -1.725, true)
	await candle_anim.animation_finished
	awake = to_awake
	transitioning = false

func die() -> void:
	if dead:
		return
	damage_particles.emitting = true
	Events.pixel_perfect_requested.emit(damage_particles, PixelPerfectLayer.FRONT) # esto la saca de la vela, así no se borra con ella
	damage_particles.finished.connect(damage_particles.queue_free)
	super() # y se desintegra como los demás

func _on_awakening_area_body_entered(body: Node2D) -> void:
	if body is Player:
		player = body as Player

func _on_awakening_area_body_exited(body: Node2D) -> void:
	if body is Player:
		player = null

func _hurt_player(target: Player) -> void:
	super(target)
	die()

func _on_hit_box_body_entered(body: Node2D) -> void:
	if body is TileMapLayer or body is MovingPlatform:
		die()

func _on_activation_area_body_entered(body: Node2D) -> void:
	if body is Player:
		attack = true
