extends Node3D

signal level_completed

var finished:bool = false
@onready var sfx_box_finish: AudioStreamPlayer = $SFX_Box_Finish

func _ready() -> void:
	$Area3D.body_entered.connect(_entered)
	await get_tree().process_frame

func _process(delta: float) -> void:
	pass

func _entered(body:Node3D):
	if body is RigidBody3D and not finished:
		finished = true
		sfx_box_finish.play()
		await get_tree().create_timer(2.5).timeout
		level_completed.emit()
