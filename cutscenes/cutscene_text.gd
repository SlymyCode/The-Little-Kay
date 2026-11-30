class_name CutsceneText
extends Resource
## Un texto de una página: espera `delay`, se escribe letra por letra, se queda `duration` y se va.

## Puede tener varias líneas: se escriben una después de la otra.
@export_multiline var text: String = ""
## Cuánto espera antes de empezar a escribirse.
@export var delay: float = 0.5
## Cuánto se queda en pantalla después de terminar de escribirse.
@export var duration: float = 2.0
