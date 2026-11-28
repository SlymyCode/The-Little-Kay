class_name HeartPotion
extends PotionBase

# Pociones de corazón agarradas en esta partida. El player se queda con su vida máxima cuando el nivel
# se recarga (al morir), así que sin esto la poción volvería y se podría agarrar una y otra vez.
static var collected: Dictionary = {}

# Hay que llamarla cuando arranca una partida NUEVA (el player vuelve a la vida máxima inicial).
static func reset_collected() -> void:
	collected.clear()

func _ready() -> void:
	super()
	if collected.has(_pickup_id()):
		queue_free()

func _apply_effect(player: Player) -> void:
	player.apply_heart()
	if _pickup_id() != "":
		collected[_pickup_id()] = true

func _pickup_id() -> String:
	if owner == null:
		return ""
	return "%s:%s" % [owner.scene_file_path, owner.get_path_to(self)]

func _pickup_colors() -> Array[Color]:
	return [PotionFx.WHITE, PotionFx.RED, PotionFx.RED]
