extends Area3D


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		var police_spawns: Array[PoliceSpawn] = []
		police_spawns.assign(get_tree().get_nodes_in_group("police_spawn"))
		if police_spawns.size() > 0:
			var sp: PoliceSpawn = police_spawns.pick_random()
			sp.spawn()
		TokenManager.add_tokens(5)
		queue_free()
