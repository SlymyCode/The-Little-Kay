@tool
class_name FrostPlant
extends MortarPlant
## Tira dos semillas para arriba a la vez: una cae a la izquierda y la otra a la derecha.
## Si una le pega al player lo ralentiza y lo pone azul un rato.
## Si cae al piso se queda ahí un momento soltando escarcha.
## En el editor las líneas punteadas muestran los dos tiros, y en el piso la zona donde pueden caer.

const PREVIEW_COLOR := Color(0.4, 0.7, 1.0, 0.9)
const PREVIEW_TIME := 3.0

## A qué distancia de la planta cae cada semilla (en piso plano).
@export_range(8, 400, 1, "or_greater", "suffix:px") var landing_distance: float = 64.0
## Cada semilla cae hasta esto más cerca o más lejos de landing_distance, al azar.
@export_range(0, 200, 1, "or_greater", "suffix:px") var landing_spread: float = 0.0

@export_group("Slow")
## Velocidad que le queda al player ralentizado: 0.5 = la mitad.
@export_range(0.1, 1.0, 0.05) var slow_multiplier: float = 0.5
@export_range(0.1, 10, 0.1, "or_greater", "suffix:s") var slow_time: float = 2.5
## Cuánto se queda la semilla en el piso soltando escarcha (pisarla lastima y ralentiza).
@export_range(0, 10, 0.1, "or_greater", "suffix:s") var puddle_time: float = 2.5

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	set_process(false) # solo redibuja la preview en el editor
	super()

func _process(_delta: float) -> void:
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not Engine.is_editor_hint():
		super(delta)

func shoot() -> void: # la llama la animación de ataque
	_spawn_seed(-1.0)
	_spawn_seed(1.0)

func _spawn_seed(side: float) -> FrostProjectile:
	var shell: FrostProjectile = projectile.instantiate()
	shell.shooter = self
	shell.gravity = shot_gravity
	shell.slow_multiplier = slow_multiplier
	shell.slow_time = slow_time
	shell.puddle_time = puddle_time
	var distance := maxf(landing_distance + randf_range(-landing_spread, landing_spread), 0.0)
	shell.velocity = launch_velocity(spawn_point.global_position, _landing_point(side, distance))
	get_parent().add_child(shell)
	shell.global_position = spawn_point.global_position
	return shell

func _landing_point(side: float, distance: float) -> Vector2:
	return global_position + Vector2(side * distance, 0.0) # el origen está en el piso

func _face_target() -> void:
	pass # mira para arriba, no importa de qué lado esté el player

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	# los mismos pasos que las semillas en juego, así las líneas coinciden con los tiros de verdad
	var step := 1.0 / Engine.physics_ticks_per_second
	for side in [-1.0, 1.0]:
		var point := spawn_point.global_position
		var shot_velocity := launch_velocity(point, _landing_point(side, landing_distance))
		for i in int(PREVIEW_TIME / step):
			shot_velocity.y += shot_gravity * step
			point += shot_velocity * step
			if point.y > global_position.y + 8.0:
				break
			if i % 3 == 0:
				draw_circle(to_local(point), 1.0, PREVIEW_COLOR)
		if landing_spread > 0.0:
			var closest := maxf(landing_distance - landing_spread, 0.0)
			draw_line(Vector2(side * closest, 0.0), Vector2(side * (landing_distance + landing_spread), 0.0), PREVIEW_COLOR, 1.0)
