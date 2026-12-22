extends CharacterBody3D
class_name Policeman

@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D

func _physics_process(_delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player):
		velocity = (player.global_position - global_position).normalized() * 3
	move_and_slide()



func _ready() -> void:
	var random_position: float = randf_range(0.0, audio_player.stream.get_length())
	audio_player.play(random_position)
	$Timer.start()

	var player: Player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player):
		player.update_stars.call_deferred()

func _exit_tree() -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player):
		player.update_stars.call_deferred()


func _on_timer_timeout() -> void:
	queue_free()
