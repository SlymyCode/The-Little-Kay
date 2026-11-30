class_name CutscenePlayer
extends CanvasLayer
## Muestra una Cutscene a pantalla completa: va cambiando la imagen (con fundido a negro o de una)
## y escribe los textos abajo, letra por letra. Las páginas pasan solas.
## Manteniendo espacio (o A en el mando) se llena la barrita de "Saltando" y, si se llena, se saltea.
## Cuando termina, la pantalla queda en negro.

const TYPING_VOLUME_DB := -17.0

@export var fade_time: float = 0.6
@export var letters_per_second: float = 25.0
## Cuánto hay que mantener apretado para saltear.
@export var skip_hold_time: float = 1.0

@onready var image: TextureRect = $Image
@onready var text: Label = $Text
@onready var black: ColorRect = $Black
@onready var skip_box: Control = $Skip
@onready var skip_bar: ProgressBar = %SkipBar

var skipped := false

# mientras se mantiene apretado se llena la barra; al soltar vuelve a cero
func _process(delta: float) -> void:
	if Input.is_action_pressed("skip_cutscene"):
		skip_bar.value += delta / skip_hold_time
	else:
		skip_bar.value = 0.0
	skip_box.visible = skip_bar.value > 0.0
	if skip_bar.value >= 1.0:
		skipped = true

## Muestra la cutscene entera (o hasta que la salteen). Se espera con await.
func play(cutscene: Cutscene) -> void:
	if cutscene.music:
		AudioManager.play_once(cutscene.music, cutscene.music_volume_db)
	else:
		AudioManager.stop_music(0.3) # sin música propia, que no siga sonando la del menú

	# cada página termina en su segundo exacto desde que arrancó la cutscene, así no se desfasa de la música
	# (si una se atrasa un poquito, la siguiente dura un poquito menos)
	var page_end := _now()
	for page in cutscene.pages:
		page_end += page.duration
		await _show_page(page, page_end)
		if skipped:
			AudioManager.stop_music(0.3)
			break

	text.text = ""
	await _fade(1.0) # termina en negro

func _show_page(page: CutscenePage, end: float) -> void:
	if page.fade_in:
		await _fade(1.0) # se va a negro...
		image.texture = page.image
		await _fade(0.0) # ...y vuelve con la imagen nueva
	else:
		image.texture = page.image
		black.modulate.a = 0.0

	for line in page.texts:
		await _wait(line.delay)
		await _write(line.text)
		await _wait(line.duration)
		text.text = ""

	await _wait(end - _now()) # lo que le quede a la página

# escribe `line` letra por letra, con un sonido por letra
func _write(line: String) -> void:
	text.text = line
	text.visible_characters = 0
	var started := _now()
	while text.visible_characters < line.length() and not skipped:
		await get_tree().process_frame
		# cuántas letras ya tendrían que verse según el tiempo que pasó (así no depende de los fps)
		var letters := mini(int((_now() - started) * letters_per_second), line.length())
		if letters > text.visible_characters:
			text.visible_characters = letters
			if line[letters - 1] != " ":
				AudioManager.play_fx("typing_sound", TYPING_VOLUME_DB, randf_range(0.9, 1.15))

# 1 = negro, 0 = se ve la imagen
func _fade(alpha: float) -> void:
	if black.modulate.a == alpha:
		return
	var tween := create_tween()
	tween.tween_property(black, "modulate:a", alpha, fade_time)
	await tween.finished

# espera `seconds` (o menos, si se salteó)
func _wait(seconds: float) -> void:
	var end := _now() + seconds
	while _now() < end and not skipped:
		await get_tree().process_frame

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
