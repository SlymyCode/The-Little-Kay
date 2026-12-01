@tool
class_name RetractableSpikes
extends SpikeHazard

enum Mode { TRIGGERED, TIMED }

const SPIKE_HEIGHT := 8 # px de pincho que salen de la base
const SPRITE_POS := Vector2(-2, -10) # esquina de arriba a la izquierda de los sprites de 5x10 (la columna del medio está en x = 0)
const CENTER_X := 0.5
const HURT_FROM := 0.5 # el pincho recién lastima cuando salió esto

@export_group("Behaviour")
@export var mode := Mode.TRIGGERED
## Lo que tarda en salir.
@export_range(0.0, 2.0, 0.01, "or_greater", "suffix:s") var extend_duration: float = 0.08
## Cuánto se queda afuera.
@export_range(0.0, 10.0, 0.05, "or_greater", "suffix:s") var extended_time: float = 1.0
## Lo que tarda en esconderse.
@export_range(0.0, 2.0, 0.01, "or_greater", "suffix:s") var retract_duration: float = 0.3

@export_group("Triggered")
## Tiempo entre que el player pisa la base y sale el pincho.
@export_range(0.0, 5.0, 0.05, "or_greater", "suffix:s") var trigger_delay: float = 0.5
## Después de esconderse, cuánto tarda en poder activarse de nuevo.
@export_range(0.0, 5.0, 0.05, "or_greater", "suffix:s") var cooldown: float = 0.5
## La base tiembla durante el delay, así el player llega a reaccionar.
@export var warning_shake := true
## Zona arriba de la base que lo activa. Más grande = salta con el player más lejos o saltando por arriba.
@export var trigger_size := Vector2(8, 10):
	set(value):
		trigger_size = value
		_update_trigger_shape()

@export_group("Timed")
## Espera antes de salir la primera vez.
@export_range(0.0, 10.0, 0.05, "or_greater", "suffix:s") var start_delay: float = 0.0
## Cuánto queda escondido entre una salida y otra.
@export_range(0.05, 10.0, 0.05, "or_greater", "suffix:s") var hidden_time: float = 1.5

@export_group("Array")
## Distancia entre pinchos (5 = base con base).
@export_range(1, 64, 1, "or_greater", "suffix:px") var array_spacing: float = 5.0:
	set(value):
		array_spacing = value
		queue_redraw()
## Cada pincho de la fila arranca esto más tarde que el anterior (hace una ola).
@export_range(0.0, 2.0, 0.01, "or_greater", "suffix:s") var array_stagger: float = 0.0
## Solo en TRIGGERED: pisar cualquier base activa toda la fila. Apagado: cada uno por su cuenta.
@export var array_trigger_all := false

@export_group("Sounds")
## Nombres de sonidos de la lista del AudioManager.
@export var extend_sound: String = "spikes_up_sound"
@export var retract_sound: String = "spikes_down_sound"

var extension := 0.0: # 0 = escondido, 1 = todo afuera
	set = _set_extension
var index := 0 # lugar en la fila (0 = el nodo original)
var _units: Array[RetractableSpikes] = [] # toda la fila, compartida por todos sus pinchos
var _busy := false

@onready var _base: Sprite2D = $Base
@onready var _spike: Sprite2D = $Spike
@onready var _trigger_area: Area2D = $TriggerArea
@onready var _trigger_shape: CollisionShape2D = $TriggerArea/TriggerShape

func _ready() -> void:
	_update_trigger_shape()
	if Engine.is_editor_hint():
		return
	if _units.is_empty():
		_units.append(self)
	_set_extension(0.0)
	_trigger_area.monitoring = mode == Mode.TRIGGERED
	if array_count > 1:
		_spawn_array()
	if mode == Mode.TIMED:
		_run_timed()

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if extension >= HURT_FROM:
		hurt_player()
	if mode == Mode.TRIGGERED and not _busy and find_player(_trigger_area):
		_trigger()

# Solo en el editor: fantasmas de los otros pinchos de la fila (los de verdad se crean al correr el juego).
func _draw() -> void:
	if not Engine.is_editor_hint() or not is_node_ready():
		return
	for i in range(1, array_count):
		var pos := SPRITE_POS + Vector2(_side() * array_spacing * i, 0.0)
		draw_texture(_spike.texture, pos, Color(1, 1, 1, 0.6))
		draw_texture(_base.texture, pos, Color(1, 1, 1, 0.6))

func _on_array_changed() -> void:
	queue_redraw()

func _side() -> float:
	return -1.0 if array_direction == ArrayDirection.LEFT else 1.0

func _update_trigger_shape() -> void:
	if not is_node_ready():
		return
	var shape := RectangleShape2D.new()
	shape.size = trigger_size
	_trigger_shape.shape = shape
	_trigger_shape.position = Vector2(CENTER_X, -trigger_size.y / 2.0)

# Muestra solo la parte de arriba del sprite, así parece que sale de la base.
func _set_extension(value: float) -> void:
	extension = clampf(value, 0.0, 1.0)
	if not is_node_ready():
		return
	var shown := roundi(SPIKE_HEIGHT * extension) # pixels enteros, para que el pixel art quede nítido
	_spike.visible = shown > 0
	_spike.region_rect = Rect2(0, 0, 5, shown)
	_spike.position = Vector2(SPRITE_POS.x, SPRITE_POS.y + SPIKE_HEIGHT - shown)

func _spawn_array() -> void:
	var copies: Array[RetractableSpikes] = []
	for i in range(1, array_count):
		var copy: RetractableSpikes = duplicate()
		copy.array_count = 1
		copy.index = i
		copy.transform = Transform2D(0.0, Vector2(_side() * array_spacing * i, 0.0)) # hijo de este nodo: hereda la rotación y la escala
		copy._units = _units
		copies.append(copy)
	for copy in copies: # se agregan después de crearlos todos, así ninguno contiene a los anteriores
		_units.append(copy)
		add_child(copy)

func _run_timed() -> void:
	await get_tree().create_timer(start_delay + index * array_stagger).timeout
	var tween := create_tween().set_loops()
	_add_pop(tween)
	tween.tween_interval(hidden_time)

func _trigger() -> void:
	var units: Array = _units if array_trigger_all else [self]
	var wave := array_stagger if array_trigger_all else 0.0
	for unit in units:
		unit._start_cycle(trigger_delay + unit.index * wave)

func _start_cycle(delay: float) -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween()
	if warning_shake and delay > 0.0:
		tween.tween_method(_shake_base, 0.0, delay, delay)
		tween.tween_callback(_shake_base.bind(0.0))
	else:
		tween.tween_interval(delay)
	_add_pop(tween)
	tween.tween_interval(cooldown)
	tween.finished.connect(func() -> void: _busy = false)

func _add_pop(tween: Tween) -> void:
	tween.tween_callback(AudioManager.play_fx_at.bind(extend_sound, global_position, -8.0, true))
	tween.tween_property(self, "extension", 1.0, extend_duration)
	tween.tween_interval(extended_time)
	tween.tween_callback(AudioManager.play_fx_at.bind(retract_sound, global_position, -10.0, true))
	tween.tween_property(self, "extension", 0.0, retract_duration)

func _shake_base(time: float) -> void:
	_base.position.x = SPRITE_POS.x + roundf(sin(time * 40))
