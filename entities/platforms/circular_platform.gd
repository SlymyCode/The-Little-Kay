@tool
class_name CircularPlatform
extends MovingPlatform
## Da vueltas en un círculo. El nodo se pone donde arranca la plataforma;
## el centro del círculo sale de `start_angle`.

@export_group("Path")
@export_range(1, 500, 1, "or_greater", "suffix:px") var radius: float = 48.0:
	set(value):
		radius = value
		queue_redraw()
## Dónde arranca, visto desde el centro: 0 derecha, 90 abajo, 180 izquierda, -90 arriba.
@export_range(-180, 180, 1, "suffix:°") var start_angle: float = 180.0:
	set(value):
		start_angle = value
		queue_redraw()
@export var clockwise := true


func _offset_at(time_moving: float) -> Vector2:
	if radius <= 0.0:
		return Vector2.ZERO
	var start := deg_to_rad(start_angle)
	var angle := start + (1.0 if clockwise else -1.0) * time_moving * speed / radius # speed es a lo largo del arco
	return (Vector2.from_angle(angle) - Vector2.from_angle(start)) * radius


func _lap_time() -> float:
	if speed <= 0.0:
		return 0.0
	return TAU * radius / speed

# vuelve a casa por el lado más corto del círculo
func _time_toward_home(t: float, step: float) -> float:
	var lap := _lap_time()
	if t > lap / 2.0: # le falta menos de media vuelta: la termina
		return t + step if t + step < lap else 0.0
	return t - step # si no, retrocede


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var center := -Vector2.from_angle(deg_to_rad(start_angle)) * radius
	draw_arc(center, radius, 0.0, TAU, 64, PREVIEW_COLOR)
	draw_circle(center, 2.0, PREVIEW_COLOR)
