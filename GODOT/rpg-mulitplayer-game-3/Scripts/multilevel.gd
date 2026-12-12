extends Node3D

var levels = []
var box_starts = {}

func _ready():
	for child in get_children():
		if child.name.begins_with("Level"):
			levels.append(child)

	for i in levels.size():
		var level = levels[i]
		level.get_node("BallerEnd").level_completed.connect(next_level.bind("BallerPlayer", "BallerStart", i))
		level.get_node("BoxerEnd").level_completed.connect(next_level.bind("BoxerPlayer", "BoxerStart", i))
		for box in get_boxes(level):
			box_starts[box] = box.global_transform
	
	# ostatni poziom zamyka minigrę
	levels[-1].get_node("BallerEnd").level_completed.connect(exit_arcade)
	levels[-1].get_node("BoxerEnd").level_completed.connect(exit_arcade)

func next_level(player_name, start_name, i):
	if i + 1 >= levels.size():
		return
	var player = get_node(player_name)
	var start = levels[i + 1].get_node(start_name)
	player.start_point = start
	player.global_transform = start.global_transform
	player.velocity = Vector3.ZERO

func reset_player(player):
	var start = player.start_point
	player.global_transform = start.global_transform
	player.velocity = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.camera.rotation.x = 0

	if player.name == "BoxerPlayer":
		for box in get_boxes(start.get_parent()):
			box.global_transform = box_starts[box]
			box.linear_velocity = Vector3.ZERO
	else:
		remove_balls(player)

func get_boxes(level):
	var boxes = []
	for node in level.get_children():
		if node is RigidBody3D and node.collision_layer == 8:
			boxes.append(node)
	return boxes

func remove_balls(player):
	for ball in get_children():
		if ball is RigidBody3D and ball.player == player:
			for joint in get_tree().current_scene.get_children():
				if joint is Generic6DOFJoint3D and (joint.get_node_or_null(joint.node_a) == ball or joint.get_node_or_null(joint.node_b) == ball):
					joint.queue_free()
			ball.queue_free()

func exit_arcade() -> void:
	for arcade in get_tree().get_nodes_in_group("arcades"):
		if arcade != null and arcade.player != null:
			print("stopping arcade: ", arcade.name)
			arcade.stopArcade()
			break
