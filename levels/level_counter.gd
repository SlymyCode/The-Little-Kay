class_name LevelCounter
extends Control
## El contador de niveles ("02/50") que aparece en la pantalla negra entre un nivel y otro.
## Los dígitos que cambian giran como rodillos (CounterReel): suenan ticks mientras giran y un click al frenar.
## La fuente, el tamaño y el color se cambian en el label_settings de level_counter.tscn.

const CLICK_VOLUME_DB := -8.0
const CLICK_PITCH := 1.15
const TICK_SOUND := "click_sound"
const TICK_VOLUME_DB := -14.0
const TICK_PITCH_START := 0.9 # cada tick suena un poquito más agudo que el anterior
const TICK_PITCH_STEP := 0.07
const TICK_PITCH_MAX := 1.5
const TICK_MIN_GAP_MS: int = 40 # si giran dos dígitos a la vez, que los ticks no se amontonen

@export var label_settings: LabelSettings
## Con 2, el 1 se muestra como "01".
@export_range(1, 6) var min_digits: int = 2

@export_group("Timing")
@export var appear_time: float = 0.15
@export var pre_roll_delay: float = 0.15
@export var roll_time: float = 0.6
## Cada dígito arranca a girar esto después del de su derecha.
@export var digit_stagger: float = 0.12
@export var hold_time: float = 0.3

var total: int = 50 # el número de la derecha

@onready var row: HBoxContainer = %Row

var _reels: Array[CounterReel] = []
var _tween: Tween
var _ticks: int = 0
var _last_tick_ms: int = 0

func _ready() -> void:
	visible = false

## Pone el número sin animación.
func set_value(value: int) -> void:
	_stop()
	_build(value, value)

## Muestra `from_value` y lo hace girar hasta `to_value`. Devuelve cuánto dura todo.
func play(from_value: int, to_value: int) -> float:
	_stop()
	_build(from_value, maxi(from_value, to_value))
	visible = true
	modulate.a = 0.0
	_ticks = 0

	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, appear_time)

	# los dígitos que cambian giran de derecha a izquierda, cada uno un poquito después del anterior
	var to_digits := _digits(to_value, _reels.size())
	var start := appear_time + pre_roll_delay
	var rolling: int = 0
	for i in range(_reels.size() - 1, -1, -1):
		var reel := _reels[i]
		var steps := to_digits[i] - int(reel.value)
		if steps < 0:
			steps += 10 # siempre gira para adelante: del 9 al 0 es un paso
		if steps == 0:
			continue
		reel.target = reel.value + steps
		_tween.tween_property(reel, "value", reel.target, roll_time) \
				.set_delay(start + rolling * digit_stagger).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		rolling += 1

	var end := start
	if rolling > 0:
		end += (rolling - 1) * digit_stagger + roll_time
		_tween.tween_callback(AudioManager.play_fx.bind("counter_click_sound", CLICK_VOLUME_DB, CLICK_PITCH)).set_delay(end)
	return end + hold_time

func hide_counter() -> void:
	_stop()
	visible = false
	modulate.a = 1.0

func _stop() -> void:
	if _tween:
		_tween.kill()

# arma la fila: un rodillo por dígito, la barra y el total
func _build(value: int, biggest: int) -> void:
	for child in row.get_children():
		child.free()
	_reels.clear()

	var digit_count := maxi(min_digits, maxi(str(biggest).length(), str(total).length()))
	for digit in _digits(value, digit_count):
		_reels.append(_add_reel(digit))

	var slash := Label.new()
	slash.text = "/"
	slash.label_settings = label_settings
	row.add_child(slash)

	for digit in _digits(total, maxi(min_digits, str(total).length())):
		_add_reel(digit)

func _add_reel(digit: int) -> CounterReel:
	var reel := CounterReel.new(label_settings, _cell_size())
	reel.ticked.connect(_on_reel_ticked)
	row.add_child(reel)
	reel.show_digit(digit)
	return reel

# todos los dígitos ocupan lo mismo: el ancho del más ancho y el alto de la fuente
func _cell_size() -> Vector2:
	var font := label_settings.font
	var width: float = 0.0
	for digit in 10:
		width = maxf(width, font.get_string_size(str(digit), HORIZONTAL_ALIGNMENT_LEFT, -1, label_settings.font_size).x)
	return Vector2(ceilf(width), ceilf(font.get_height(label_settings.font_size)))

# 7 con 2 dígitos -> [0, 7]
func _digits(value: int, count: int) -> Array[int]:
	var result: Array[int] = []
	for character in str(value).pad_zeros(count):
		result.append(int(character))
	return result

func _on_reel_ticked() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_tick_ms < TICK_MIN_GAP_MS:
		return
	_last_tick_ms = now
	AudioManager.play_fx(TICK_SOUND, TICK_VOLUME_DB, minf(TICK_PITCH_START + _ticks * TICK_PITCH_STEP, TICK_PITCH_MAX))
	_ticks += 1
