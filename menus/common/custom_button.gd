extends TextureButton
class_name CustomButton
## Botón de los menús: hace los sonidos de hover y click y cambia de aspecto con hover / foco / apretado.
## Por defecto se tiñe con los colores de abajo. Si tiene las texturas opcionales usa esas
## (un estado sin textura sigue usando el tinte).

@export var pressed_color: Color = Color(0.839, 0.82, 0.843)
@export var hover_color: Color = Color(2.929, 2.541, 1.842, 1.0)

@export_group("Textures (optional)")
## También se usa con el foco del teclado.
@export var hover_texture: Texture2D
@export var down_texture: Texture2D
## Botones toggle: cómo se ve prendido (texture_normal es el apagado).
@export var on_texture: Texture2D
@export var on_hover_texture: Texture2D

var _normal_color: Color
var _normal_texture: Texture2D
var _hovered := false # mouse encima o con foco
var _held := false


func _ready() -> void:
	_normal_color = self_modulate
	_normal_texture = texture_normal
	if hover_texture or down_texture or on_texture:
		# el aspecto se elige en _update_look(), así que TextureButton no tiene que cambiar las texturas por su cuenta
		texture_pressed = null
		texture_hover = null
		texture_focused = null
		toggled.connect(func(_on): _update_look())
		_update_look()

	MenuUI.setup(self)
	mouse_entered.connect(_on_hover_changed)
	mouse_exited.connect(_on_hover_changed)
	focus_entered.connect(_on_hover_changed)
	focus_exited.connect(_on_hover_changed)
	button_down.connect(_on_held_changed.bind(true))
	button_up.connect(_on_held_changed.bind(false))


func _input(event: InputEvent) -> void:
	MenuUI.handle_focus(self, event)


func _on_hover_changed() -> void:
	_hovered = is_hovered() or has_focus()
	_update_look()


func _on_held_changed(held: bool) -> void:
	_held = held
	_update_look()


func _update_look() -> void:
	var is_on := toggle_mode and button_pressed and on_texture != null
	var normal := on_texture if is_on else _normal_texture
	var hover := on_hover_texture if is_on else hover_texture
	var down: Texture2D = null if toggle_mode else down_texture

	if _held and down:
		texture_normal = down
	elif (_held or _hovered) and hover:
		texture_normal = hover
	else:
		texture_normal = normal

	if _held and not down:
		self_modulate = pressed_color
	elif _hovered and not _held and not hover:
		self_modulate = hover_color
	else:
		self_modulate = _normal_color
