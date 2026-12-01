class_name PotionIndicators
extends Node2D
## HUD: un ícono con barra de tiempo por cada poción activa (velocidad, salto, invencibilidad), abajo de la vida.
## Los íconos y los colores de las barras se cambian en potion_indicators.tscn.
## El ícono parpadea cuando la poción se está por terminar, como hace Kay con la de invencibilidad.

const ICON_SPACING: float = 24.0
const BAR_WIDTH: float = 20.0
const BLINK_TIME := 0.1 # en los últimos segundos el ícono se apaga y se prende cada esto

@onready var _slots: Array[Node2D] = [$Speed, $Jump, $Invincibility]

var player: Player
var _last_time: Array[float] = [0.0, 0.0, 0.0]
var _blink_timer: float = 0.0
var _blink_dim := false


func _process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
		if player == null:
			return

	_blink_timer += delta
	if _blink_timer >= BLINK_TIME:
		_blink_timer = 0.0
		_blink_dim = not _blink_dim

	var potions := [player.effects.speed, player.effects.jump, player.effects.invincibility] # en el mismo orden que _slots
	var shown: int = 0
	for i in _slots.size():
		var slot := _slots[i]
		var potion: StatusEffects.Effect = potions[i]
		slot.visible = potion.is_active() and potion.duration > 0.0
		if slot.visible:
			slot.position.x = shown * ICON_SPACING
			shown += 1
			slot.get_node("Bar").size.x = roundf(BAR_WIDTH * potion.time_left / potion.duration) # pixels enteros
			var ending := potion.time_left < StatusEffects.POTION_WARNING_TIME
			slot.modulate.a = 0.35 if ending and _blink_dim else 1.0
			# destello cuando se agarra la poción de nuevo (sube el tiempo)
			if potion.time_left > _last_time[i] + 0.05:
				_flash(slot)
		_last_time[i] = potion.time_left


func _flash(slot: Node2D) -> void:
	slot.self_modulate = Color(3, 3, 3)
	await get_tree().create_timer(0.1).timeout
	slot.self_modulate = Color.WHITE
