class_name StatusEffects
extends Node
## Los efectos temporales del player: las pociones de velocidad, salto e invencibilidad y la ralentización (FrostPlant).
## También decide el color del sprite, así el parpadeo de la poción y lo azul pueden estar a la vez.
## Lo crea el player en _ready y se usa como player.effects.

const POTION_TINT := Color(4.0, 2.0, 0.8) # color del sprite con la poción de invencibilidad
const POTION_WARNING_TIME := 1.5 # cuando queda este tiempo el parpadeo se acelera
const SLOW_TINT := Color(0.55, 0.8, 1.7) # color del sprite ralentizado
const SLOW_FADE_TIME := 0.3 # lo azul se va apagando al final de la ralentización

var speed_multiplier: float = 1.0
var speed_boost_timer: float = 0.0
var jump_multiplier: float = 1.0
var jump_boost_timer: float = 0.0
var invincibility_potion_timer: float = 0.0 # timer propio: los estados del player pisan player.invincibility_timer
var slow_multiplier: float = 1.0
var slow_timer: float = 0.0
# tiempo total de la última poción de cada tipo, el HUD lo precisa para la barra
var speed_boost_total: float = 0.0
var jump_boost_total: float = 0.0
var invincibility_potion_total: float = 0.0

var sprite: Sprite2D # el del player, para el tinte
var _potion_blink: float = 0.0


func apply_speed_boost(multiplier: float, duration: float) -> void:
	speed_multiplier = multiplier
	speed_boost_timer = duration
	speed_boost_total = duration


func apply_jump_boost(multiplier: float, duration: float) -> void:
	jump_multiplier = multiplier
	jump_boost_timer = duration
	jump_boost_total = duration


# Otra poción renueva el tiempo, no se acumula.
func apply_invincibility(duration: float) -> void:
	invincibility_potion_timer = maxf(invincibility_potion_timer, duration)
	invincibility_potion_total = invincibility_potion_timer


# Otro golpe renueva el tiempo, no se acumula.
func apply_slow(multiplier: float, duration: float) -> void:
	slow_multiplier = multiplier
	slow_timer = maxf(slow_timer, duration)


## Cada frame, aunque el player no se pueda mover: la poción de invencibilidad sigue corriendo y parpadeando.
func update_always(delta: float) -> void:
	if invincibility_potion_timer > 0.0:
		invincibility_potion_timer = maxf(invincibility_potion_timer - delta, 0.0)
		_potion_blink += delta * (25.0 if invincibility_potion_timer < POTION_WARNING_TIME else 9.0)
	_update_tint()


## Solo cuando el player se puede mover: velocidad, salto y ralentización esperan durante las transiciones.
func update_while_moving(delta: float) -> void:
	if speed_boost_timer > 0.0:
		speed_boost_timer -= delta
		if speed_boost_timer <= 0.0:
			speed_multiplier = 1.0
	if jump_boost_timer > 0.0:
		jump_boost_timer -= delta
		if jump_boost_timer <= 0.0:
			jump_multiplier = 1.0
	if slow_timer > 0.0:
		slow_timer -= delta
		if slow_timer <= 0.0:
			slow_multiplier = 1.0


## Termina todos los efectos, se usa cuando el player muere.
func clear() -> void:
	speed_multiplier = 1.0
	speed_boost_timer = 0.0
	jump_multiplier = 1.0
	jump_boost_timer = 0.0
	invincibility_potion_timer = 0.0
	slow_multiplier = 1.0
	slow_timer = 0.0
	speed_boost_total = 0.0
	jump_boost_total = 0.0
	invincibility_potion_total = 0.0
	_potion_blink = 0.0
	sprite.modulate = Color.WHITE
	sprite.self_modulate = Color.WHITE


# En el sprite (no en el player), así no choca con los tweens de curar / golpe que usan player.modulate
func _update_tint() -> void:
	var tint := Color.WHITE
	if invincibility_potion_timer > 0.0:
		tint = tint.lerp(POTION_TINT, 0.5 - 0.5 * cos(_potion_blink))
	if slow_timer > 0.0:
		tint *= Color.WHITE.lerp(SLOW_TINT, minf(slow_timer / SLOW_FADE_TIME, 1.0))
	sprite.modulate = tint
