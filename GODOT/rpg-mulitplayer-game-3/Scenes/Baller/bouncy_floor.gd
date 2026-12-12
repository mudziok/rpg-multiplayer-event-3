extends RigidBody3D

@onready var sfx_button_press: AudioStreamPlayer = $SFX_Button_Press

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_body_entered(_body: Node) -> void:
	# coś nie działa?
	sfx_button_press.play()
	$Trampoline/AnimationPlayer.play("CubeAction")
