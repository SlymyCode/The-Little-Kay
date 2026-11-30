@tool
class_name LinearPlatform
extends MovingPlatform
## Va desde donde está puesta hasta `distance` px en `direction`, y vuelve.
## La usan la plataforma horizontal y la vertical (mismo script, distinta dirección).

@export_group("Path")
## Para dónde va: (1, 0) derecha, (-1, 0) izquierda, (0, 1) abajo, (0, -1) arriba. Sirve cualquier ángulo.
@export var direction := Vector2.RIGHT:
	set(value):
		direction = value
		queue_redraw()
@export_range(0, 1000, 1, "or_greater", "suffix:px") var distance: float = 96.0:
	set(value):
		distance = value
		queue_redraw()
## Pausa en cada punta del recorrido.
@export_range(0, 10, 0.05, "or_greater", "suffix:s") var wait_time: float = 0.5
## Activado: va y vuelve. Apagado: va hasta el final una vez y se queda ahí.
@export var return_trip := true
## 0 = velocidad constante, 1 = arranca y frena suave en las puntas.
@export_range(0, 1) var smoothing: float = 0.5


func _offset_at(time_moving: float) -> Vector2:
	if distance <= 0.0 or speed <= 0.0:
		return Vector2.ZERO
	var progress := _progress_at(time_moving)
	progress = lerpf(progress, smoothstep(0.0, 1.0, progress), smoothing) # frena suave en las puntas
	return direction.normalized() * distance * progress

# dónde está: 0 = en el punto de partida, 1 = en la otra punta
func _progress_at(t: float) -> float:
	var move_time := distance / speed
	if t < move_time:
		return t / move_time # va
	if not return_trip:
		return 1.0 # llegó y se queda ahí
	if t < move_time + wait_time:
		return 1.0 # espera en la otra punta
	if t < 2.0 * move_time + wait_time:
		return 1.0 - (t - move_time - wait_time) / move_time # vuelve
	return 0.0 # espera en el punto de partida

# ida, pausa, vuelta y pausa
func _lap_time() -> float:
	if not return_trip or speed <= 0.0:
		return 0.0
	return 2.0 * (distance / speed + wait_time)

# vuelve a casa sin hacer las pausas
func _time_toward_home(t: float, step: float) -> float:
	if speed <= 0.0:
		return 0.0
	var move_time := distance / speed
	if t <= move_time:
		return t - step # iba para la otra punta: retrocede
	if not return_trip or t < move_time + wait_time:
		return move_time - step # estaba en la otra punta: arranca a volver ya
	var back_home := 2.0 * move_time + wait_time # cuando termina el viaje de vuelta
	if t < back_home:
		return t + step if t + step < back_home else 0.0 # ya venía volviendo: sigue
	return 0.0 # esperando en el punto de partida: ya está

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var end := direction.normalized() * distance
	draw_line(Vector2.ZERO, end, PREVIEW_COLOR)
	draw_rect(Rect2(end - PLATFORM_SIZE / 2.0, PLATFORM_SIZE), PREVIEW_COLOR, false)
