extends Node3D
class_name PoliceSpawn

var police: PackedScene = preload("uid://d1rsdekj8sc66")

func spawn():
	var p: Policeman = police.instantiate()
	p.global_position = global_position
	get_parent().add_child(p)
