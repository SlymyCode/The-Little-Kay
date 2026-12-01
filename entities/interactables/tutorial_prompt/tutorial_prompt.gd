class_name TutorialPrompt
extends Area2D
## Zona del tutorial: mientras Kay está adentro aparecen los íconos de Icons (su AnimationPlayer los anima).
## Muestra solo uno de los grupos Wasd, Arrows o Pad, según lo último que se haya tocado.

static var shown_group := "Wasd" # compartido por todas las zonas

@onready var icons: Node2D = $Icons
var _fade: Tween


func _ready() -> void:
	icons.modulate.a = 0.0
	body_entered.connect(_on_body_changed.bind(1.0))
	body_exited.connect(_on_body_changed.bind(0.0))
	_show_group()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		shown_group = "Pad"
	elif event is InputEventKey and event.pressed:
		if event.physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_Z, KEY_X, KEY_C, KEY_V]:
			shown_group = "Arrows"
		elif event.physical_keycode in [KEY_A, KEY_D, KEY_W, KEY_S, KEY_J, KEY_K, KEY_L] or shown_group == "Pad":
			shown_group = "Wasd" # Espacio y Esc sirven en los dos esquemas: solo sacan del mando
	_show_group()


func _show_group() -> void:
	for group in ["Wasd", "Arrows", "Pad"]:
		icons.get_node(group).visible = group == shown_group


func _on_body_changed(body: Node2D, alpha: float) -> void:
	if body is Player:
		if _fade:
			_fade.kill()
		_fade = create_tween()
		_fade.tween_property(icons, "modulate:a", alpha, 0.2)
