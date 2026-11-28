class_name Disintegration
extends Node2D
## Muerte de los enemigos sin animación de muerte: el sprite se deshace pixel por pixel,
## más o menos de arriba para abajo, y cada pixel que se suelta sube y se desvanece.
## disintegrate.gdshader borra los pixels del sprite en el mismo orden en que este script los tira.

signal finished

const SHADER := preload("res://effects/disintegrate.gdshader")
const HEIGHT_BIAS := 0.6 # 0 = salen en cualquier orden, 1 = estrictamente de arriba para abajo
const FLY_TIME := 0.5
const EDGE_COLOR := Color(1.0, 0.93, 0.72)

static var sheet_images := {} # Texture2D -> Image, cada sheet se lee una sola vez

var duration: float
var progress := 0.0
var material_on_sprite: ShaderMaterial
var rect_position: Vector2
var pixels: Array[Dictionary] = [] # los que siguen en el sprite, ordenados por cuándo salen
var next_pixel := 0
var fragments := [] # los que están volando

func start(sprite: Sprite2D, time: float) -> void:
	duration = time
	global_transform = sprite.global_transform # mismo espacio que el sprite, con los flips incluidos
	var rect := sprite.get_rect()
	rect_position = rect.position
	var size := Vector2i(rect.size)

	var order_map := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	_read_pixels(sprite, size)
	for pixel in pixels:
		order_map.set_pixelv(pixel.texel, Color(pixel.order, 0, 0))

	material_on_sprite = ShaderMaterial.new()
	material_on_sprite.shader = SHADER
	material_on_sprite.set_shader_parameter("order_map", ImageTexture.create_from_image(order_map))
	material_on_sprite.set_shader_parameter("rect_position", rect_position)
	material_on_sprite.set_shader_parameter("edge_color", EDGE_COLOR)
	sprite.material = material_on_sprite

func _read_pixels(sprite: Sprite2D, size: Vector2i) -> void:
	var texture := sprite.texture
	if not sheet_images.has(texture):
		sheet_images[texture] = texture.get_image()
	var sheet: Image = sheet_images[texture]
	var frame_corner := sprite.frame_coords * size

	var top := size.y
	var bottom := 0
	for y in size.y:
		for x in size.x:
			var source_x := size.x - 1 - x if sprite.flip_h else x
			var source_y := size.y - 1 - y if sprite.flip_v else y
			var color := sheet.get_pixel(frame_corner.x + source_x, frame_corner.y + source_y)
			if color.a > 0.5:
				pixels.append({ texel = Vector2i(x, y), color = color })
				top = mini(top, y)
				bottom = maxi(bottom, y)

	for pixel in pixels:
		var height := inverse_lerp(top, bottom + 1, pixel.texel.y + 0.5)
		# 8 bits, la misma precisión con la que el shader lee el mapa
		pixel.order = roundf(lerpf(randf(), height, HEIGHT_BIAS) * 255.0) / 255.0
	pixels.sort_custom(func(a, b): return a.order < b.order)

func _process(delta: float) -> void:
	progress = minf(progress + delta / duration, 1.0)
	material_on_sprite.set_shader_parameter("progress", progress)

	while next_pixel < pixels.size() and pixels[next_pixel].order < progress:
		var pixel := pixels[next_pixel]
		next_pixel += 1
		fragments.append({
			position = rect_position + Vector2(pixel.texel),
			velocity = Vector2(randf_range(-14.0, 14.0), randf_range(-26.0, -6.0)),
			color = pixel.color,
			life = FLY_TIME * randf_range(0.5, 1.0),
			age = 0.0,
		})

	for fragment in fragments:
		fragment.age += delta
		fragment.velocity.y -= 30.0 * delta # suben flotando
		fragment.position += fragment.velocity * delta
	fragments = fragments.filter(func(f): return f.age < f.life)
	queue_redraw()

	if progress >= 1.0 and fragments.is_empty():
		set_process(false)
		finished.emit()

func _draw() -> void:
	for fragment in fragments:
		var t: float = fragment.age / fragment.life
		var color: Color = EDGE_COLOR.lerp(fragment.color, minf(t * 4.0, 1.0)) # se suelta brillando
		color.a *= 1.0 - t
		# pegado a los pixels del sprite, así sigue siendo pixel art mientras vuela
		var snapped: Vector2 = (fragment.position - rect_position).floor() + rect_position
		draw_rect(Rect2(snapped, Vector2.ONE), color)
