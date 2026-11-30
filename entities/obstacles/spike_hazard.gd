@tool
class_name SpikeHazard
extends Area2D
## Lo que comparten todos los pinchos: daño, empuje y el "array" (una fila de pinchos hacia un costado).
## El origen del nodo está abajo al medio del primer pincho, así se puede poner arriba del piso.
## Para ponerlos en paredes o techos rotá el nodo.

enum ArrayDirection { RIGHT, LEFT }

const MIN_PUSH_SPEED := 10.0 # por debajo de esto el player cuenta como quieto

@export_group("Damage")
@export var damage: int = 1
## Fuerza del empuje. Lo empuja para el lado contrario de donde venía.
@export_range(0, 400, 1, "or_greater") var knockback_strength: float = 120.0
@export_range(0.0, 1.0, 0.01, "or_greater", "suffix:s") var knockback_time: float = Player.KNOCKBACK_TIME
## Activado: en vez de empujar funciona como una fall zone HAZARD: pierde `damage` de vida,
## la pantalla parpadea en negro y vuelve al último checkpoint. El knockback no se usa.
@export var hazard_respawn := false

@export_group("Array")
## Cuántos pinchos en fila, contando este.
@export_range(1, 256) var array_count: int = 1:
	set(value):
		array_count = value
		_on_array_changed()
## Para qué lado de este nodo se agregan los otros pinchos.
@export var array_direction := ArrayDirection.RIGHT:
	set(value):
		array_direction = value
		_on_array_changed()

## Se llama cuando cambian los ajustes del array (también al cargar). Cada subclase actualiza lo visual.
func _on_array_changed() -> void:
	pass

## El player cuyo hurtbox toca `zone`, si hay alguno.
func find_player(zone: Area2D) -> Player:
	for area in zone.get_overlapping_areas():
		if area.is_in_group("player_hurtbox"):
			return area.get_parent() as Player
	return null


## Lastima al player si está tocando los pinchos. Hay que llamarla cada physics frame:
## la invencibilidad del player hace que no le vuelva a pegar enseguida.
func hurt_player() -> void:
	var player := find_player(self)
	if player == null or player.is_dying():
		return
	if hazard_respawn:
		player.hazard_hit(damage)
		return
	player.apply_knockback(_push_direction(player), knockback_strength, knockback_time)
	player.receive_damage(damage)


# Para el lado contrario a donde iba el player. Si estaba quieto o se estaba alejando de los
# pinchos (le salieron abajo), lo empujan para donde apuntan.
func _push_direction(player: Player) -> Vector2:
	var facing := -global_transform.y.normalized()
	var back := -player.velocity.normalized()
	if player.velocity.length() < MIN_PUSH_SPEED or back.dot(facing) < -0.1:
		return facing
	return back
