class_name PixelBurst
extends CPUParticles2D
## Partículas de una sola vez. Cómo se ven (cantidad, colores, velocidad...) se ajusta en pixel_burst.tscn
## o en la escena que lo use.


## Crea las partículas de `scene` en `at` y las larga. `parent` es cualquier nodo de la escena, solo para agregarlas.
static func spawn(scene: PackedScene, parent: Node, at: Vector2) -> void:
	var particles: PixelBurst = scene.instantiate()
	parent.add_child(particles)
	particles.global_position = at
	particles.burst()


## Las larga desde donde están y se borran solas cuando terminan.
func burst() -> void:
	global_position = global_position.round() # en un pixel entero, para que no se vean borrosas
	Events.pixel_perfect_requested.emit(self, PixelPerfectLayer.FRONT) # esto la saca de su padre, así no se borra con él
	emitting = true
	finished.connect(queue_free)
