extends Node
class_name  snowball_manager
@export var start_snow = 10
@export var snowball_cost = 2
signal snow_changed(new_amount: int)
signal snowball_held_state(current_state: bool)

var snowball_held := false:
	set(new_state):
		if snowball_held != new_state:
			snowball_held = new_state
			snowball_held_state.emit(snowball_held)
	get:
		return snowball_held
var _snow = start_snow:
	set(new_val):
		_snow = new_val
		snow_changed.emit(new_val)
	get:
		return _snow

func _ready() -> void:
	_snow = start_snow
	snowball_held = false

func add_snow(quantity: int) -> void:
	_snow += quantity
	
func get_snow() -> int:
	return _snow

func can_make_snowball() -> bool:
	return (_snow >= snowball_cost)
	
func try_make_snowball() -> bool:
	if can_make_snowball() and !snowball_held:
		snowball_held = true
		add_snow(-snowball_cost)
		return true
	else:
		return false

func can_shoot_snowball() -> bool:
	return snowball_held
	
func try_throw_snowball() -> bool:
	if not can_shoot_snowball():
		return false
	snowball_held = false
	return true
