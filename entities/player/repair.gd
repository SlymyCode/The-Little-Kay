extends State
## Kay se cura un corazón quedándose quieta con la energía llena (manteniendo la tecla de reparar).
## Mientras carga suenan ticks cada vez más agudos y brilla; al terminar suma el corazón y gasta la energía.

const TICKS: int = 7
const FIRST_TICK_PITCH := 0.225
const LAST_TICK_PITCH := 0.725
const TICK_GLOW := Color(13.514, 2.166, 1.661) # el brillito de cada tick
const DONE_GLOW := Color(2.438, 1.085, 1.289) # el brillo al sumar el corazón

var time: float = 0.0
var ticks_played: int = 0

func enter() -> void:
	time = 0.0
	ticks_played = 0
	player.player_animator.play("idle", -1, 0.5)

func physics_update(delta: float) -> void:
	player.move()
	time += delta
	# los ticks se reparten a lo largo de repair_time: uno al empezar y después cada repair_time / TICKS
	if ticks_played < TICKS and time >= ticks_played * player.repair_time / TICKS:
		_play_tick()
	if time >= player.repair_time:
		_finish()

	if not player.is_on_floor():
		transitioned.emit("Fall")
	elif player.try_jump():
		transitioned.emit("Jump")
	elif not player.can_repair():
		transitioned.emit(player.ground_state())

func _play_tick() -> void:
	var pitch := lerpf(FIRST_TICK_PITCH, LAST_TICK_PITCH, float(ticks_played) / (TICKS - 1))
	AudioManager.play_fx("regen_sound", -8, pitch)
	_glow(TICK_GLOW, 0.1)
	ticks_played += 1

func _finish() -> void:
	player.current_hp += 1
	Events.health_updated.emit(player.current_hp)
	player.add_energy(-player.max_energy)
	AudioManager.play_fx("regen_finished_sound", -12, 0.8)
	_glow(DONE_GLOW, 0.2, Tween.TRANS_QUAD)
	time = 0.0
	ticks_played = 0

# se prende del color `glow` y vuelve al normal
func _glow(glow: Color, time_each_way: float, curve := Tween.TRANS_LINEAR) -> void:
	var tween := player.create_tween().set_trans(curve)
	tween.tween_property(player, "modulate", glow, time_each_way)
	tween.tween_property(player, "modulate", Color.WHITE, time_each_way)
