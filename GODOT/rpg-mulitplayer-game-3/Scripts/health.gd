class_name Health
extends Node

@export var start_health: int

@onready var current_health: int = start_health

signal health_changed(new_amount: int)

func take_damage(damage: int):
	current_health -= damage
	health_changed.emit(current_health)
