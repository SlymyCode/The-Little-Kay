extends State

# Cayó en una zona void: la cámara se queda donde estaba, la pantalla se pone negra
# y vuelve al último checkpoint, igual que al morir.

func enter() -> void:
	player.start_dying()
	player.player_animator.play("fall", -1, 1.5)
	Events.camera_freeze_requested.emit()
	await get_tree().create_timer(0.6).timeout
	if player.state_machine.current_state == self:
		Events.player_fell.emit()

func exit() -> void:
	player.revive()

func physics_update(delta: float) -> void:
	player.velocity.x = move_toward(player.velocity.x, 0.0, 400.0 * delta)
