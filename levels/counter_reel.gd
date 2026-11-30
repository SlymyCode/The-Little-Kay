class_name CounterReel
extends Control
## Un dígito del contador de niveles, como el rodillo de un cuentakilómetros.
## Muestra el número actual y, justo arriba, el siguiente. Cuando `value` sube, los dos bajan
## y el de arriba va entrando. Lo que se sale del cuadradito no se ve (clip_contents).

signal ticked ## cada vez que avanza un quinto de número, para el sonido de los ticks

const TICKS_PER_DIGIT: int = 5

## Hasta dónde va a girar. Al llegar no hace tick: ahí suena el click final.
var target: float = 0.0
## El número que se ve. 2.5 es a mitad de camino entre el 2 y el 3.
var value: float = 0.0:
	set(new_value):
		value = new_value
		_update()

var _current := Label.new()
var _next := Label.new()
var _tick: int = 0

func _init(settings: LabelSettings, cell: Vector2) -> void:
	custom_minimum_size = cell
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	for label in [_current, _next]:
		label.label_settings = settings
		label.size = cell
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)

## Pone el número de una, sin girar.
func show_digit(digit: int) -> void:
	target = digit
	value = digit

func _update() -> void:
	var whole := floori(value)
	_current.text = _digit_text(whole)
	_next.text = _digit_text(whole + 1)
	_current.position.y = roundf((value - whole) * custom_minimum_size.y)
	_next.position.y = _current.position.y - custom_minimum_size.y

	var tick := floori(value * TICKS_PER_DIGIT)
	if tick != _tick:
		_tick = tick
		if value != target:
			ticked.emit()

# girando se pasa del 9 y sigue: el 10 se ve como 0, el 11 como 1...
func _digit_text(number: int) -> String:
	if number >= 10:
		number -= 10
	return str(number)
