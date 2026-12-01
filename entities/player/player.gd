extends CharacterBody2D
class_name Player

@export_group("Parameters")
@export var max_speed: float = 150
@export var jump_velocity: float = -250
@export var acceleration: float = 25
@export var friction: float = 15
@export var max_jumps: int = 2
@export var max_hp: int = 3
@export var repair_time: float = 1.2
@export var invincibility_duration: float = 1.4
@export var pause_duration: float = 0.04
@export var coyote_time: float = 0.12
@export var attack_damage: int = 1
@export var max_energy: int = 4
@export var kill_energy: int = 2
@export var parry_energy: int = 1
@export var hit_shake_strength: float = 3.0
@export var hit_shake_duration: float = 0.25

@export_group("Potions")
@export var max_hp_limit: int = 8 # la poción de corazón deja de sumar corazones acá (solo cura)

@export_group("Components")
@export var state_machine: StateMachine
@export var jump_buffer: Timer
@export var player_sprites: Sprite2D
@export var player_animator: AnimationPlayer
@export var flash_animator: AnimationPlayer
@export var player_smoke_particles: GPUParticles2D
@export var player_jump_particles: GPUParticles2D
@export var damage_particles_left: GPUParticles2D
@export var damage_particles_right: GPUParticles2D
@export var attack_area: Area2D
@export var parry_area: Area2D

var lerp_weight: float
var direction: float
var jumps_performed: int = 0
var current_hp: int
var last_respawn_pos: Vector2
var knockback: Vector2 = Vector2.ZERO
var knockback_timer: float = 0
var invincibility_timer: float = 0 # i-frames después de un golpe

var effects: StatusEffects # pociones y ralentización
var potion_fx: PotionFx
var colliding_with_ceiling: bool = false
var flash_id: int = 0
var time_on_ground: float = 0
var is_first_frame: bool = true
var can_move = true
var coyote_timer: float = 0.0
var can_turn: bool = true
var energy: int = 0
var current_exit: Exit
var _hit_stops: int = 0

const KNOCKBACK_TIME := 0.12 # lo que dura el empuje de un golpe

const ACTION_STATES: Array[String] = ["Attack", "Parry", "Knockback"]
const DYING_STATES: Array[String] = ["Dead", "VoidFall", "Hazard", "EnterDoor"] # incluye entrar a la puerta

func _ready() -> void:
	add_to_group("player") # el HUD encuentra al player con este grupo
	effects = StatusEffects.new()
	effects.sprite = player_sprites
	add_child(effects)
	potion_fx = PotionFx.new()
	add_child(potion_fx)
	current_hp = max_hp
	Events.max_health_updated.emit(max_hp)
	Events.energy_updated.emit(energy)
	Events.enemy_killed.connect(_on_enemy_killed)
	last_respawn_pos = position

func _physics_process(delta: float) -> void:
	if is_first_frame:
		is_first_frame = false
		move_and_slide()
		return
	effects.update_always(delta)
	if not can_move:
		# los estados de muerte y la puerta terminan solos; si estaba en otro, queda quieto en Idle
		if not is_dying():
			state_machine.change_state("Idle")
		velocity = get_gravity() * delta * 10
		move_and_slide()
		return
	direction = roundf(Input.get_axis("move_left", "move_right"))
	lerp_weight = delta * (acceleration if direction else friction)
	invincibility_timer = maxf(invincibility_timer - delta, 0.0)
	effects.update_while_moving(delta)
	
	if direction and can_turn:
		player_sprites.flip_h = direction < 0

	_update_ground(delta)
	_check_actions()
	state_machine.physics_update(delta)

	move_and_slide()
	reset_scale(delta)

# en el piso recupera los saltos; en el aire cae y se va gastando el coyote time
func _update_ground(delta: float) -> void:
	if is_on_floor():
		time_on_ground += delta
		jumps_performed = 0
		coyote_timer = coyote_time
	else:
		time_on_ground = 0
		coyote_timer = maxf(coyote_timer - delta, 0.0)
		if coyote_timer == 0.0 and jumps_performed == 0:
			jumps_performed = 1 # se cayó de un borde: cuando se termina el coyote time pierde el salto del piso
		velocity += get_gravity() * delta

# muerte, puerta, ataque y parry (el salto lo maneja cada estado)
func _check_actions() -> void:
	if current_hp <= 0:
		state_machine.change_state("Dead")
	elif not is_busy():
		if is_on_floor() and can_use_exit() and Input.is_action_just_pressed("move_up"):
			current_exit.use(self)
		elif Input.is_action_just_pressed("attack"):
			state_machine.change_state("Attack")
		elif Input.is_action_just_pressed("parryaction"):
			state_machine.change_state("Parry")

# Movimiento

func move() -> void:
	velocity.x = lerp(velocity.x, direction * max_speed * effects.speed.multiplier * effects.slow.multiplier, lerp_weight)

func jump() -> void:
	velocity.y = jump_velocity * effects.jump.multiplier
	player_sprites.scale = Vector2(0.6, 1.4) if effects.jump.multiplier > 1.0 else Vector2(0.7, 1.3) # más estirado con la poción
	jumps_performed += 1
	AudioManager.play_fx("jump_sound", -12, 1, true)
	player_jump_particles.restart()

func try_jump() -> bool:
	if Input.is_action_just_pressed("jump") and not colliding_with_ceiling:
		if jumps_performed < max_jumps:
			jump()
			return true
		jump_buffer.start()
	elif not jump_buffer.is_stopped() and is_on_floor():
		jump_buffer.stop()
		jump()
		return true
	return false

func ground_state() -> String:
	return "Walk" if direction != 0.0 and not is_on_wall() else "Idle"

# Estado al que vuelve cuando termina una acción
func free_state() -> String:
	if is_on_floor():
		return ground_state()
	return "Jump" if velocity.y < 0.0 else "Fall"

func reset_scale(delta: float) -> void:
	var step = 2 * delta
	player_sprites.scale.x = move_toward(player_sprites.scale.x, 1, step)
	player_sprites.scale.y = move_toward(player_sprites.scale.y, 1, step)

# Reparar

func can_repair() -> bool:
	return (
		current_hp < max_hp
		and energy >= max_energy
		and direction == 0.0
		and invincibility_timer <= 0
		and time_on_ground > 0.2
		and Input.is_action_pressed("repair_action")
	)

# Energía

func add_energy(amount: int) -> void:
	energy = clampi(energy + amount, 0, max_energy)
	Events.energy_updated.emit(energy)

func reset_energy() -> void:
	energy = 0
	Events.energy_updated.emit(energy)

func _on_enemy_killed() -> void:
	add_energy(kill_energy)

func can_use_exit() -> bool:
	return is_instance_valid(current_exit)

# Vida

func is_dying() -> bool:
	return _state() in DYING_STATES

# atacando, haciendo parry, empujado o muriendo: no puede arrancar otra acción
func is_busy() -> bool:
	return is_dying() or _state() in ACTION_STATES

func _state() -> String:
	return state_machine.current_state.name

## Al morir o caer al vacío: se pierden la energía y los efectos, y la música se frena.
func start_dying() -> void:
	AudioManager.slow_down_music()
	reset_energy()
	effects.clear()

func revive() -> void:
	invincibility_timer = 0.0
	current_hp = max_hp
	Events.health_updated.emit(current_hp)

# Zona void: vuelve al último checkpoint
func fall_into_void() -> void:
	if not is_dying():
		state_machine.change_state("VoidFall")

# Zona hazard (pinchos): pierde vida y vuelve al último checkpoint
func hazard_hit(damage: int) -> void:
	if is_dying():
		return
	if not effects.invincibility.is_active(): # con la poción no hay daño, pero igual vuelve al checkpoint
		_lose_hp(damage)
	if current_hp > 0:
		state_machine.change_state("Hazard")

## Congela el juego un instante. Si se juntan varios, el juego vuelve recién cuando termina el último.
func hit_stop(duration: float) -> void:
	_hit_stops += 1
	Engine.time_scale = 0.0001
	await get_tree().create_timer(duration, true, false, true).timeout
	_hit_stops -= 1
	if _hit_stops == 0:
		Engine.time_scale = 1.0

func receive_damage(damage_dealt: int):
	if not is_invulnerable():
		invincibility_timer = invincibility_duration
		await hit_stop(pause_duration)
		_lose_hp(damage_dealt)
		await get_tree().create_timer(0.1).timeout
		damage_particles_left.emitting = true
		damage_particles_right.emitting = true

# lo que pasa con cualquier golpe: pierde vida, tiembla la cámara y Kay parpadea
func _lose_hp(damage: int) -> void:
	current_hp -= damage
	Events.health_updated.emit(current_hp)
	Events.camera_shake_requested.emit(hit_shake_strength, hit_shake_duration)
	flash_hit()

# Invulnerable al daño y al empuje: después de un golpe, con la poción o mientras muere / entra a la puerta.
func is_invulnerable() -> bool:
	return invincibility_timer > 0.0 or effects.invincibility.is_active() or is_dying()

func apply_knockback(knockback_direction: Vector2, force: float, knockback_duration: float):
	if not is_invulnerable():
		knockback = knockback_direction * force
		knockback_timer = knockback_duration
		state_machine.change_state("Knockback")

# Efectos

# Kay parpadea entera al recibir un golpe. Si llega otro golpe, este parpadeo se corta y arranca el nuevo.
func flash_hit() -> void:
	flash_id += 1
	var current_flash = flash_id
	flash_animator.seek(0.5, true)
	AudioManager.play_fx("hit_body_sound", -3, 1, true)
	for i in 7:
		flash_animator.play("hit_flash_full_body", -1, 5)
		await flash_animator.animation_finished
		if current_flash != flash_id:
			return

# Destello en la cabeza: algo chocó contra la parte de arriba (que no recibe daño) o hizo parry.
func flash_top() -> void:
	if flash_animator.is_playing():
		return
	AudioManager.play_fx("hit_top_sound", 0, 1, true)
	flash_animator.play("hit_flash_top", -1, 4)

func play_fx(audio: String, volume: float, pitch: float, random_pitch: bool):
	AudioManager.play_fx(audio, volume, pitch, random_pitch)

# Detectar techo (para no saltar abajo de un tile)

func _on_detect_ceiling_body_entered(body: Node2D) -> void:
	if body is TileMapLayer:
		colliding_with_ceiling = true

func _on_detect_ceiling_body_exited(body: Node2D) -> void:
	if body is TileMapLayer:
		colliding_with_ceiling = false

# Poción de corazón

# Suma un corazón y cura. Si ya está en max_hp_limit solo cura.
func apply_heart() -> void:
	if max_hp < max_hp_limit:
		max_hp += 1
		Events.max_health_updated.emit(max_hp) # primero, así el HUD arma el corazón antes de llenarlo
	current_hp = max_hp
	Events.health_updated.emit(current_hp)
	potion_fx.heal_burst()
