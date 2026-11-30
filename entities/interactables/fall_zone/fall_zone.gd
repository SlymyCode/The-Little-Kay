class_name FallZone
extends Area2D

# VOID:   el player se cae de la pantalla (la cámara deja de seguirlo), se pone negro y vuelve
#         al último checkpoint, igual que al morir.
# HAZARD: para pozos con pinchos y eso. El player pierde vida, la pantalla parpadea en negro
#         y vuelve al último checkpoint. El nivel no se recarga.
enum Mode { VOID, HAZARD }

@export var mode: Mode = Mode.VOID
@export var damage: int = 1 # solo HAZARD

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		if mode == Mode.VOID:
			body.fall_into_void()
		else:
			body.hazard_hit(damage)
