extends Node

signal tokens_changed(new_amount: int)
signal lampTokenAwarded

@export_range(0, 1000000, 1) var starting_tokens: int = 5

var _tokens: int = 0

func _ready() -> void:
	_tokens = maxi(0, starting_tokens)

func get_tokens() -> int:
	return _tokens

func can_afford(amount: int) -> bool:
	return amount >= 0 and _tokens >= amount

func add_tokens(amount: int) -> bool:
	if amount <= 0:
		return false
	_tokens += amount
	tokens_changed.emit(_tokens)
	return true


func awardLampToken() -> void:
	add_tokens(1)
	lampTokenAwarded.emit()

func try_spend_tokens(amount: int) -> bool:
	if not can_afford(amount):
		return false
	if amount == 0:
		return true
	_tokens -= amount
	tokens_changed.emit(_tokens)
	return true
