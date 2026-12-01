class_name StatusEffects
extends Node
## Los efectos temporales del player: las pociones de velocidad, salto e invencibilidad y la ralentización (FrostPlant).
## También decide el color del sprite, así el parpadeo de la poción y lo azul pueden estar a la vez.
## Lo crea el player en _ready y se usa como player.effects (por ejemplo player.effects.speed.multiplier).

const POTION_TINT := Color(4.0, 2.0, 0.8) # color del sprite con la poción de invencibilidad
const POTION_WARNING_TIME := 1.5 # cuando queda este tiempo el parpadeo se acelera
const SLOW_TINT := Color(0.55, 0.8, 1.7) # color del sprite ralentizado
const SLOW_FADE_TIME := 0.3 # lo azul se va apagando al final de la ralentización

## Un efecto que dura un rato: cuánto multiplica, cuánto le queda y cuánto duraba al empezar (para la barra del HUD).
class Effect:
	var multiplier: float = 1.0
	var time_left: float = 0.0
	var duration: float = 0.0

	func is_active() -> bool:
		return time_left > 0.0

	# otra poción (u otro golpe) renueva el tiempo, no se acumula
	func start(new_duration: float, new_multiplier: float = 1.0) -> void:
		multiplier = new_multiplier
		time_left = maxf(time_left, new_duration)
		duration = time_left

	func tick(delta: float) -> void:
		if time_left > 0.0:
			time_left = maxf(time_left - delta, 0.0)
			if time_left == 0.0:
				multiplier = 1.0

	func clear() -> void:
		multiplier = 1.0
		time_left = 0.0
		duration = 0.0

var speed := Effect.new()
var jump := Effect.new()
var invincibility := Effect.new()
var slow := Effect.new()

var sprite: Sprite2D # el del player, para el tinte
var _potion_blink: float = 0.0


## Cada frame, aunque el player no se pueda mover: la poción de invencibilidad sigue corriendo y parpadeando.
func update_always(delta: float) -> void:
	invincibility.tick(delta)
	if invincibility.is_active():
		_potion_blink += delta * (25.0 if invincibility.time_left < POTION_WARNING_TIME else 9.0)
	_update_tint()


## Solo cuando el player se puede mover: velocidad, salto y ralentización esperan durante las transiciones.
func update_while_moving(delta: float) -> void:
	speed.tick(delta)
	jump.tick(delta)
	slow.tick(delta)


## Termina todos los efectos, se usa cuando el player muere.
func clear() -> void:
	for effect in [speed, jump, invincibility, slow]:
		effect.clear()
	_potion_blink = 0.0
	sprite.modulate = Color.WHITE
	sprite.self_modulate = Color.WHITE


# En el sprite (no en el player), así no choca con los tweens de curar / golpe que usan player.modulate
func _update_tint() -> void:
	var tint := Color.WHITE
	if invincibility.is_active():
		tint = tint.lerp(POTION_TINT, 0.5 - 0.5 * cos(_potion_blink))
	if slow.is_active():
		tint *= Color.WHITE.lerp(SLOW_TINT, minf(slow.time_left / SLOW_FADE_TIME, 1.0))
	sprite.modulate = tint
