class_name Cage
extends Exit
## La jaula de la princesa, para el último nivel. Se usa como la puerta: parado en la cerradura
## (el círculo del frente) se aprieta arriba, y en vez de entrar se termina el juego:
## la pantalla se pone negra y sale la cutscene final.

func use(player: Player) -> void:
	player.can_move = false
	Events.princess_rescued.emit()
