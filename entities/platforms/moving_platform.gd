@tool
class_name MovingPlatform
extends AnimatableBody2D
## Base de las plataformas que se mueven: la activación, el delay y llevar al player encima.
## Cada subclase solo dice dónde está la plataforma en cada momento (_offset_at).
## El nodo tiene que estar donde arranca la plataforma.

enum Activation {
	ALWAYS, ## se mueve desde el principio
	ON_TOUCH, ## arranca la primera vez que el player la pisa y ya no para
	WHILE_STANDING, ## solo se mueve mientras el player está arriba
	WHILE_STANDING_RETURN, ## se mueve con el player arriba, y cuando se baja vuelve a donde arrancó
}

const PLATFORM_SIZE := Vector2(48, 16)
const PREVIEW_COLOR := Color(0.3, 0.8, 1.0, 0.8) # preview del recorrido en el editor

@export_group("Movement")
@export_range(1, 400, 1, "or_greater", "suffix:px/s") var speed: float = 40.0
## Espera antes de arrancar (desde que se activa). Sirve para desincronizar plataformas.
@export_range(0, 10, 0.05, "or_greater", "suffix:s") var start_delay: float = 0.0
@export var activation := Activation.ALWAYS

@export_group("Return")
## Solo WHILE_STANDING_RETURN: cuánto espera para volver después de que el player se baja.
## Con un valor chico no se va para atrás un ratito cada vez que el player salta encima.
@export_range(0, 10, 0.05, "or_greater", "suffix:s") var return_delay: float = 0.2
## Solo WHILE_STANDING_RETURN: velocidad de vuelta, multiplicando `speed` (2 = el doble).
@export_range(0.1, 10, 0.1, "or_greater", "suffix:x") var return_speed_scale: float = 1.0

@export_group("Collision")
## El player la atraviesa saltando desde abajo y solo se para arriba.
@export var one_way := false

var _time := 0.0
var _origin := Vector2.ZERO
var _touched := false
var _time_off := 0.0 # tiempo desde que el player se bajó (WHILE_STANDING_RETURN)

@onready var _collision: CollisionShape2D = $Collision
@onready var _detector: Area2D = $PlayerDetector

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	_origin = position
	_collision.one_way_collision = one_way
	_detector.monitoring = activation != Activation.ALWAYS

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if activation == Activation.WHILE_STANDING_RETURN and not _player_on_top():
		_time_off += delta
		if _time_off >= return_delay:
			_go_back(delta * return_speed_scale)
	else:
		_time_off = 0.0
		if _is_active():
			_time += delta
	position = _origin + _offset_at(maxf(_time - start_delay, 0.0))

## Cuánto se movió desde donde arrancó después de `time` segundos de movimiento.
func _offset_at(_time_moving: float) -> Vector2:
	return Vector2.ZERO

## Lo que dura una vuelta, para recorridos que terminan donde empiezan (0 = no da vueltas).
func _loop_time() -> float:
	return 0.0

## Después de este tiempo deja de moverse por el recorrido (INF = nunca para).
func _end_time() -> float:
	return INF

## Para que un recorrido se saltee las pausas al volver (no tiene que esperar en la punta antes de volver).
func _skip_pauses(time_moving: float) -> float:
	return time_moving

# Lleva `_time` de vuelta al principio del recorrido. Deshace como mucho una vuelta, y si ya hizo
# más de media vuelta sigue para adelante hasta terminarla, porque por ahí es más corto.
func _go_back(step: float) -> void:
	var moving := minf(_time - start_delay, _end_time())
	if moving <= 0.0:
		_time = 0.0 # de vuelta en casa: la próxima vez el start_delay cuenta de nuevo
		return
	var target := 0.0
	var loop := _loop_time()
	if loop > 0.0:
		moving = _skip_pauses(fposmod(moving, loop)) # mismo lugar del recorrido
		if moving > loop / 2.0:
			target = loop
	moving = move_toward(moving, target, step)
	_time = 0.0 if is_equal_approx(moving, target) else start_delay + moving

func _is_active() -> bool:
	match activation:
		Activation.ON_TOUCH:
			_touched = _touched or _player_on_top()
			return _touched
		Activation.WHILE_STANDING, Activation.WHILE_STANDING_RETURN:
			return _player_on_top()
	return true

func _player_on_top() -> bool:
	for body in _detector.get_overlapping_bodies():
		if body is Player:
			return true
	return false
