extends Node2D
@onready var animated_sprite = $AnimatedSprite2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	animated_sprite.play("Menu_Balls")
	$Button.button_down.connect(_play_pressed)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _play_pressed():
	MouseCapture.capture()
	find_parent("BallerGame").next_level()
