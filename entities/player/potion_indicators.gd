class_name PotionIndicators
extends Node2D
## HUD: un ícono con barra de tiempo por cada poción activa (velocidad, salto, invencibilidad), abajo de la vida.
## El ícono parpadea cuando la poción se está por terminar, como hace Kay con la de invencibilidad.

const ICON_SPACING: float = 24.0
const BAR_SIZE := Vector2(20, 2)
const BAR_BACK := Palette.BLACK
const BLINK_TIME := 0.1 # en los últimos segundos el ícono se apaga y se prende cada esto

# ícono y color de la barra de cada poción (velocidad, salto, invencibilidad)
const SLOTS: Array[Dictionary] = [
	{ "icon": preload("res://entities/interactables/potions/speed_potion/sprites/speedpotion.png"), "color": Palette.BLUE },
	{ "icon": preload("res://entities/interactables/potions/jump_potion/sprites/jumppotion.png"), "color": Palette.GREEN },
	{ "icon": preload("res://entities/interactables/potions/invincibility_potion/sprites/invenpotion.png"), "color": Palette.ORANGE },
]

var player: Player
var _slots: Array[Node2D] = []
var _bars: Array[ColorRect] = []
var _last_time: Array[float] = []
var _blink_timer: float = 0.0
var _blink_dim := false


func _ready() -> void:
	position = Vector2(4, 40)
	for slot in SLOTS:
		var holder := Node2D.new()
		holder.visible = false
		add_child(holder)

		var icon := Sprite2D.new()
		icon.texture = slot["icon"]
		icon.centered = false
		holder.add_child(icon)

		var bar_back := ColorRect.new()
		bar_back.color = BAR_BACK
		bar_back.size = BAR_SIZE + Vector2(2, 2)
		bar_back.position = Vector2(-1, 21)
		holder.add_child(bar_back)

		var bar := ColorRect.new()
		bar.color = slot["color"]
		bar.size = BAR_SIZE
		bar.position = Vector2(0, 22)
		holder.add_child(bar)

		_slots.append(holder)
		_bars.append(bar)
		_last_time.append(0.0)


func _process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
		if player == null:
			return

	_blink_timer += delta
	if _blink_timer >= BLINK_TIME:
		_blink_timer = 0.0
		_blink_dim = not _blink_dim

	# en el mismo orden que SLOTS
	var effects := player.effects
	var times_left := [effects.speed_boost_timer, effects.jump_boost_timer, effects.invincibility_potion_timer]
	var totals := [effects.speed_boost_total, effects.jump_boost_total, effects.invincibility_potion_total]

	var shown: int = 0
	for i in SLOTS.size():
		var time_left: float = times_left[i]
		var total: float = totals[i]
		var holder: Node2D = _slots[i]
		holder.visible = time_left > 0.0 and total > 0.0
		if holder.visible:
			holder.position = Vector2(shown * ICON_SPACING, 0)
			shown += 1
			_bars[i].size.x = roundf(BAR_SIZE.x * clampf(time_left / total, 0.0, 1.0)) # pixels enteros
			var ending := time_left < StatusEffects.POTION_WARNING_TIME
			holder.modulate.a = 0.35 if ending and _blink_dim else 1.0
			# destello cuando se agarra la poción de nuevo (sube el tiempo)
			if time_left > _last_time[i] + 0.05:
				_flash(holder)
		_last_time[i] = time_left


func _flash(holder: Node2D) -> void:
	holder.self_modulate = Color(3, 3, 3)
	await get_tree().create_timer(0.1).timeout
	holder.self_modulate = Color.WHITE
