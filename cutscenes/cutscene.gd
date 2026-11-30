class_name Cutscene
extends Resource
## Una cutscene: imágenes a pantalla completa (320x180) que pasan solas, con textos abajo y su música.
## Dura lo que suman las `duration` de sus páginas, más un fundido a negro al final.

## Suena una sola vez, desde que arranca la cutscene.
@export var music: AudioStream
@export var music_volume_db: float = 0.0
@export var pages: Array[CutscenePage] = []
