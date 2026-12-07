extends CharacterBody3D

@export_category("Variables")
@export var shoot_speed:float = 10.0
@export var Y_value_teleport:float = -30.0

@export_group("Other")
@export var shoot_timer:Timer
@export var shoot_point:Node3D
@export var projectile:PackedScene
@onready var sfx_ball_throw: AudioStreamPlayer = $SFX_BallThrow

const SPEED = 5.0
const JUMP_VELOCITY = 4.5

var gravity:Vector3 = Vector3(0,-12,0)

var can_shoot:bool = true

@export var head:Node3D
@export var camera:Camera3D

@export var level_ui:Label

var movementInput := {"left": false, "right": false, "up": false, "down": false}

func on_arcade_interact(isPlaying: bool):
	if isPlaying:
		MouseCapture.tryCapture()
	else:
		for action in movementInput:
			movementInput[action] = false

func _ready() -> void:
	MouseCapture.tryCapture()

func _input(event: InputEvent) -> void:
	if MouseCapture.captureOnInput(event):
		return
	# obracanie kamery
	if event is InputEventMouseMotion and MouseCapture.canLook():
		var sensitivity := Settings.mouseSensitivity * 0.01
		head.rotate_y(-event.relative.x * sensitivity)
		camera.rotate_x(-event.relative.y * sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-60), deg_to_rad(75))
	
	for action in movementInput:
		if event.is_action_pressed(action):
			movementInput[action] = true
		elif event.is_action_released(action):
			movementInput[action] = false
	
	if event.is_action_pressed("space") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	
	if event.is_action_pressed("shoot") and shoot_timer.time_left == 0:
		shoot_timer.start()
		_shoot()
	
	if event.is_action_pressed("reset"):
		find_parent("BallerGame").reload_level()
	
	if event.is_action_pressed("clip"):
		MouseCapture.toggle()

func _physics_process(delta: float) -> void:
	level_ui.text = "Level: " +str(find_parent("BallerGame").get_level())
	
	# Add the gravity.
	if not is_on_floor():
		velocity += gravity * delta
	
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Vector2(
		int(movementInput["right"]) - int(movementInput["left"]),
		int(movementInput["down"]) - int(int(movementInput["up"]))
	).limit_length(1)
	
	var direction = (head.transform.basis * transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	
	# odbijanie się od powietrza
	if global_position.y < -10.0:
		velocity = Vector3.ZERO
		global_position = $"../StartPoint".global_position
	
	move_and_slide()

func _shoot():
	sfx_ball_throw.play()
	print("shoot")
	if projectile!=null:
		var projectile_new = projectile.instantiate()
		
		projectile_new.global_transform = shoot_point.global_transform
		projectile_new.linear_velocity = shoot_speed * ( -shoot_point.global_transform.basis.z )
		find_parent("BallerGame").get_child(0).add_child(projectile_new)
		projectile_new.setup(self)
