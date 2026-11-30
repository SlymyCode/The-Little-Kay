class_name CutscenePage
extends Resource
## Una imagen de la cutscene con sus textos.

@export var image: Texture2D
## Cuánto dura la página en segundos, contando su fundido y sus textos.
## (Si los textos tardan más, la página dura lo que tarden ellos.)
@export var duration: float = 4.0
## Entra con fundido: se va a negro, cambia la imagen y vuelve. Apagado: cambia la imagen de una.
@export var fade_in: bool = true
## Se muestran uno después del otro.
@export var texts: Array[CutsceneText] = []
