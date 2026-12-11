extends SubViewport

@export var level_scene: PackedScene
var currentScene: Node

func _ready() -> void:
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	if get_child_count() > 0:
		currentScene = get_child(0)
	else:
		reload_level()

func reload_level() -> void:
	if is_instance_valid(currentScene):
		remove_child(currentScene)
		currentScene.queue_free()
	currentScene = level_scene.instantiate()
	add_child(currentScene)
