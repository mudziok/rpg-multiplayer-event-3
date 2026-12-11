extends Node3D

signal level_completed

var finished:bool = false

func _ready() -> void:
	$Area3D.body_entered.connect(_entered)
	await get_tree().process_frame

func _process(delta: float) -> void:
	pass

func _entered(body:Node3D):
	if body is RigidBody3D and not finished:
		finished = true
		await get_tree().create_timer(2.5).timeout
		level_completed.emit()
