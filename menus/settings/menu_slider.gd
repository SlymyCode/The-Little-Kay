extends HSlider
class_name MenuSlider
## Slider de los menús con los mismos sonidos que los botones, y un "tick" suave mientras se mueve.
## Los ticks van separados y solo suenan cuando lo mueve el player (cargar la config no hace ruido).

## Cuánto lo mueve cada flecha.
@export var arrow_step: float = 5.0
@export_group("Ticks")
## Al arrastrar, un tick cada vez que el valor se mueve esto.
@export var tick_distance: float = 8.0
## Tiempo mínimo entre dos ticks.
@export_range(0.0, 0.5, 0.01, "suffix:s") var tick_cooldown: float = 0.07
@export var tick_volume_db: float = -14.0
## El pitch va del primer número (en 0) al segundo (en 100).
@export var tick_pitch := Vector2(0.8, 1.25)

var _dragging := false
var _using_arrows := false
var _last_tick_value := 0.0
var _last_tick_time := 0.0


func _ready() -> void:
	MenuUI.setup(self)
	gui_input.connect(_on_gui_input)
	value_changed.connect(_on_value_changed)


func _input(event: InputEvent) -> void:
	MenuUI.handle_focus(self, event)


func _on_gui_input(event: InputEvent) -> void:
	if not editable:
		return

	# las flechas se manejan acá para que muevan `arrow_step` y no 1
	var left := event.is_action_pressed("ui_left", true)
	if left or event.is_action_pressed("ui_right", true):
		accept_event()
		_using_arrows = true
		value += -arrow_step if left else arrow_step
		_using_arrows = false

	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			MenuUI.play_click_sound()
			# sin tick justo después del click
			_last_tick_time = _now()
			_last_tick_value = value


func _on_value_changed(new_value: float) -> void:
	if not (_dragging or _using_arrows):
		return
	if _now() - _last_tick_time < tick_cooldown:
		return
	if _dragging and absf(new_value - _last_tick_value) < _distance_needed(new_value):
		return

	_last_tick_value = new_value
	_last_tick_time = _now()
	var pitch := lerpf(tick_pitch.x, tick_pitch.y, inverse_lerp(min_value, max_value, new_value))
	AudioManager.play_fx("click_sound", tick_volume_db, pitch)


# Para llegar a 0 o 100 alcanza con la mitad de la distancia, así las puntas siempre suenan.
func _distance_needed(new_value: float) -> float:
	var at_end := new_value <= min_value or new_value >= max_value
	return tick_distance / 2.0 if at_end else tick_distance


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
