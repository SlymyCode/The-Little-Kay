class_name PotionFx
extends Node
## Efectos de las pociones sobre el player: las estelas de las de velocidad y salto, y el brillo al curarse.

const HEAL_HEARTS := preload("res://entities/player/heal_hearts.tscn")
const HEAL_SPARKS := preload("res://entities/player/heal_sparks.tscn")
const TRAIL_INTERVAL: float = 0.05 # cada cuánto deja una copia en la estela
const MOVING_SPEED: float = 20.0 # más lento que esto cuenta como quieto (sin estela)
const JUMP_TRAIL_COLOR := Color("6b8e3e") # más claro que Palette.GREEN: con la transparencia de la estela, ese se ve gris

var player: Player
var _trail_timer: float = 0.0
var _flash_id: int = 0

func _ready() -> void:
	player = get_parent()

# Va dejando copias de Kay atrás: verdes en el aire con la poción de salto, azules corriendo con la de velocidad
func _physics_process(delta: float) -> void:
	var jumping := player.effects.jump.is_active() and not player.is_on_floor()
	var running := player.effects.speed.is_active() and absf(player.velocity.x) > MOVING_SPEED
	if not (jumping or running):
		_trail_timer = 0.0
		return
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = TRAIL_INTERVAL
		AfterImage.spawn(player.player_sprites, player.get_parent(), JUMP_TRAIL_COLOR if jumping else Palette.BLUE)

## Corazoncitos y chispas que salen de Kay, y dos parpadeos en blanco.
func heal_burst() -> void:
	for scene in [HEAL_HEARTS, HEAL_SPARKS]:
		var particles: PixelBurst = scene.instantiate()
		player.get_parent().add_child(particles)
		particles.global_position = player.global_position + Vector2(0, -2)
		particles.burst()
	_flash_white()

func _flash_white() -> void:
	_flash_id += 1
	var id: int = _flash_id # si se cura otra vez mientras parpadea, el parpadeo viejo se corta
	var sprite: Sprite2D = player.player_sprites
	for i in 2:
		sprite.self_modulate = Color(3, 3, 3)
		await get_tree().create_timer(0.06).timeout
		sprite.self_modulate = Color.WHITE
		await get_tree().create_timer(0.06).timeout
		if id != _flash_id:
			return
