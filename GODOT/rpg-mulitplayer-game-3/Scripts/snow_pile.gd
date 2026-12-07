class_name SnowPile
extends Area3D

signal cleared(tokens_awarded: int)

@export_group("Snow")
@export_range(0.1, 600.0, 0.1, "or_greater") var growth_seconds: float = 20.0
@export_range(0.0, 600.0, 0.1, "or_greater") var regrow_delay: float = 30.0
@export_range(1, 20, 1, "or_greater") var clicks_to_clear: int = 3
@export_range(1, 100, 1, "or_greater") var tokens_per_clear: int = 1
@export_range(1, 100, 1, "or_greater") var snow_per_clear: int = 1

@export var start_ready: bool = false

@onready var snow_visual: Node3D = $SnowVisual
@onready var click_shape: CollisionShape3D = $ClickShape

var _growth: float = 0.0
var _regrow_remaining: float = 0.0
var _clicks_remaining: int = 0

func _ready() -> void:
	_growth = 1.0 if start_ready else 0.0
	_clicks_remaining = maxi(1, clicks_to_clear)
	_update_visual()

func _process(delta: float) -> void:
	if _regrow_remaining > 0.0:
		var waiting_time := minf(delta, _regrow_remaining)
		_regrow_remaining -= waiting_time
		delta -= waiting_time
	if delta > 0.0 and _growth < 1.0:
		_growth = minf(1.0, _growth + delta / maxf(0.1, growth_seconds))
		_update_visual()

func is_ready_to_clear() -> bool:
	return _growth >= 1.0 and _regrow_remaining <= 0.0

func clear_snow() -> bool:
	if not is_ready_to_clear():
		return false
	_clicks_remaining -= 1
	var snow_reward = maxi(1,snow_per_clear)
	SnowballManager.add_snow(snow_reward)
	if _clicks_remaining > 0:
		_update_visual()
		return true
	_growth = 0.0
	_regrow_remaining = maxf(0.0, regrow_delay)
	_clicks_remaining = maxi(1, clicks_to_clear)
	_update_visual()
	var reward := maxi(1, tokens_per_clear)
	TokenManager.add_tokens(reward)
	
	cleared.emit(reward)
	return true

func getInteractionText() -> String:
	if _regrow_remaining > 0.0 or _growth <= 0.0:
		return ""
	if not is_ready_to_clear():
		return "Gathering snow: %d%%" % mini(99, int(_growth * 100.0))
	return "[LMB] Clear snow (%d left)" % _clicks_remaining

func _update_visual() -> void:
	var amount := _growth * float(_clicks_remaining) / float(maxi(1, clicks_to_clear))
	snow_visual.visible = amount > 0.001
	snow_visual.scale = Vector3(lerpf(0.5, 1.0, amount), maxf(0.001, amount), lerpf(0.5, 1.0, amount))
	click_shape.set_deferred("disabled", not snow_visual.visible)
