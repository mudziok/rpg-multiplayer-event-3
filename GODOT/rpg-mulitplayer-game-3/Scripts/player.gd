class_name Player
extends CharacterBody3D

const TOKEN_HUD_SCENE: PackedScene = preload("res://UI/token_hud.tscn")
const SNOW_COUNT_SCENE: PackedScene = preload("res://UI/snow_count.tscn")
const SNOWBALL_SCENE: PackedScene = preload("res://Scenes/snowball.tscn")
const SNOWMAN_SCENE: PackedScene = preload("res://Scenes/snowman.tscn")

const SNOWBALL_SPEED = 10.0
const MAX_SNOWBALL_SPEED = 35.0
const CHARGE_TIME = 2.0
const SPEED = 5.0
const JUMP_VELOCITY = 4.5
var gravity:Vector3 = Vector3(0,-12,0)

@export var head: Node3D
@export var cameraHolder: Node3D
@export var camera: Camera3D

@export_group("Interact")
@export var interactRaycast: RayCast3D
@export var interactLabel: Label

@export var start_point:Node3D

@onready var snowballCrosshair: CanvasLayer = $SnowballCrosshair

@onready var snowOverlay: ColorRect = $SnowedEffect/Overlay

var snowOverlayStr: float:
	set = setSnowOverlayStrength,
	get = getSnowOverlayStrength

var snowClickRequested: bool = false
var charging := false
var snowballCharge := 0.0
var heldSnowballMaterial: StandardMaterial3D

var police_timer: int = 0
var police_timer_threshold: int = 5 * 60


func _ready() -> void:
	add_child(TOKEN_HUD_SCENE.instantiate())
	add_child(SNOW_COUNT_SCENE.instantiate())
	SnowballManager.snowball_held_state.connect(updateSnowballCrosshair)
	updateSnowballCrosshair(SnowballManager.can_shoot_snowball())
	interactRaycast.collide_with_areas = true
	interactRaycast.add_exception(self)
	interactLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interactLabel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	MouseCapture.tryCapture()

func _unhandled_input(event):
	if event.is_action_pressed("clip"):
		MouseCapture.toggle()
		get_viewport().set_input_as_handled()
		return
	if MouseCapture.captureOnInput(event, true):
		get_viewport().set_input_as_handled()
		return
	if MouseCapture.ignoreInput(event):
		return
	if event.is_action_pressed("make_snowball"):
		makeSnowball()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("shoot") and MouseCapture.isCaptured():
		if SnowballManager.can_shoot_snowball():
			charging = true
		else:
			snowClickRequested = true

	# obracanie kamery
	if event is InputEventMouseMotion:
		var sensitivity := Settings.mouseSensitivity * 0.01
		head.rotate_y(-event.relative.x * sensitivity)
		cameraHolder.rotate_x(-event.relative.y * sensitivity)
		cameraHolder.rotation.x = clamp(cameraHolder.rotation.x, deg_to_rad(-60), deg_to_rad(75))

func makeSnowball() -> void:
	if not SnowballManager.try_make_snowball():
		return
	var snowball := SNOWBALL_SCENE.instantiate()
	var mesh: MeshInstance3D = snowball.get_node("MeshInstance3D")
	heldSnowballMaterial = mesh.get_surface_override_material(0).duplicate()
	mesh.set_surface_override_material(0, heldSnowballMaterial)
	snowball.process_mode = Node.PROCESS_MODE_DISABLED
	%SnowballContainer.add_child(snowball)


func shootSnowball() -> void:
	if %SnowballContainer.get_child_count() == 0 or not SnowballManager.try_throw_snowball():
		cancelSnowballCharge()
		return
	var snowball: Snowball = %SnowballContainer.get_child(0)
	snowball.reparent(get_parent())
	snowball.setup(self)
	snowball.process_mode = Node.PROCESS_MODE_INHERIT
	snowball.freeze = false
	snowball.linear_velocity = -camera.global_basis.z * lerpf(SNOWBALL_SPEED, MAX_SNOWBALL_SPEED, snowballCharge)
	if snowballCharge >= 1.0:
		snowball.makeBouncy()
	$SnowballThrowSound.play()
	get_tree().create_timer(15.0, false).timeout.connect(snowball.queue_free)
	heldSnowballMaterial = null
	cancelSnowballCharge()


func updateSnowballCharge(delta: float) -> void:
	if not charging:
		return
	if not MouseCapture.isCaptured():
		cancelSnowballCharge()
	elif Input.is_action_pressed("shoot"):
		snowballCharge = minf(snowballCharge + delta / CHARGE_TIME, 1.0)
		updateSnowballColor()
	else:
		shootSnowball()


func cancelSnowballCharge() -> void:
	charging = false
	snowballCharge = 0.0
	updateSnowballColor()


func updateSnowballColor() -> void:
	if heldSnowballMaterial == null:
		return
	var color: Color
	if snowballCharge < 0.5:
		color = Color.WHITE.lerp(Color.RED, snowballCharge * 2)
	else:
		color = Color.RED.lerp(Color.DODGER_BLUE, snowballCharge * 2 - 1)
	heldSnowballMaterial.albedo_color = color
	heldSnowballMaterial.emission = color


func updateSnowballCrosshair(holdingSnowball: bool) -> void:
	snowballCrosshair.visible = holdingSnowball and can_process()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_DISABLED:
		snowClickRequested = false
		if charging:
			cancelSnowballCharge()
		if snowballCrosshair != null:
			snowballCrosshair.hide()
	elif (what == NOTIFICATION_UNPAUSED or what == NOTIFICATION_ENABLED) and snowballCrosshair != null:
		updateSnowballCrosshair(SnowballManager.can_shoot_snowball())

func _physics_process(delta: float) -> void:
	if MouseCapture.checkWeb(delta):
		SettingsMenu.open_menu(true)
		return

	# odbijanie się od powietrza - teleport z powrotem jak spadniesz pod mapę
	if global_position.y < -2.0:
		velocity = Vector3.ZERO
		if start_point:
			global_position = start_point.global_position

	move(delta)
	updateSnowballCharge(delta)
	checkInteracting(delta)
	#@igorekkedziorek: próbowałem robić śnieżki, nie wyszło :(
	# naprawione :p

	# pasywne "odśnieżanie" ekranu :)
	snowOverlayStr = clampf(snowOverlayStr - delta * 0.05, 0.0, 1.0)


	var areas: Array[Node3D] = %PoliceArea.get_overlapping_bodies()
	if areas.size() > 0:
		police_timer += 1
	else:
		police_timer -= 1
	police_timer = min(max(police_timer, 0), police_timer_threshold)
	%PoliceOverlay.color = Color(Color.RED, float(police_timer) / float(police_timer_threshold))
	if police_timer >= police_timer_threshold:
		var main_scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
		get_tree().change_scene_to_file(main_scene_path)



func move(delta: float):
	# Add the gravity.
	if not is_on_floor():
		velocity += gravity * delta

	# Handle jump.
	if Input.is_action_just_pressed("space") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		$JumpSplat.play()

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("left", "right", "up", "down")
	var direction = (head.transform.basis * transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = move_toward(velocity.x, direction.x * SPEED, SPEED)
		velocity.z = move_toward(velocity.z, direction.z * SPEED, SPEED)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

func checkInteracting(delta: float):
	var alpha: = 0.0
	var requestedClick := snowClickRequested
	snowClickRequested = false
	interactRaycast.force_raycast_update()
	var interactCollider := interactRaycast.get_collider()
	if requestedClick and MouseCapture.isCaptured():
		if interactCollider is SnowPile:
			interactCollider.clear_snow()
	if interactCollider is Arcade:
		interactLabel.text = interactCollider.getInteractionText()
		if not interactLabel.text.is_empty():
			alpha = 1.0
		if Input.is_action_just_pressed("interact") and interactCollider.startArcade(self):
			interactLabel.modulate = Color(1, 1, 1, 0)
			alpha = 0.0
	elif interactCollider is SnowPile:
		interactLabel.text = interactCollider.getInteractionText()
		if not interactLabel.text.is_empty():
			alpha = 1.0
	elif interactCollider is Wheelspin:
		interactLabel.text = interactCollider.getInteractionText()
		if not interactLabel.text.is_empty():
			alpha = 1.0
		if Input.is_action_just_pressed("interact") && not interactCollider.getIsSpinning():
			interactCollider.spin()
	elif interactCollider is BlackjackTable:
		interactLabel.text = interactCollider.getInteractionText()
		if not interactLabel.text.is_empty():
			alpha = 1.0
		interactCollider.handleInteraction()
	elif Input.is_action_just_pressed("interact"):
		var newSnowman = SNOWMAN_SCENE.instantiate()
		get_tree().current_scene.add_child(newSnowman)
		newSnowman.global_position = global_position
		newSnowman.set_player(self)

	interactLabel.modulate = Color(1, 1, 1, move_toward(
		interactLabel.modulate.a,
		alpha,
		delta / 0.2))

func getSnowOverlayStrength() -> float:
	var mat = snowOverlay.material as ShaderMaterial
	return mat.get_shader_parameter("strength")

func setSnowOverlayStrength(val: float):
	var mat = snowOverlay.material as ShaderMaterial
	mat.set_shader_parameter("strength", val)

var star: PackedScene = preload("uid://rgupjwcbhxxi")

func update_stars():
	if not is_inside_tree() or is_queued_for_deletion():
		return

	var policemen: Array[Policeman] = []
	policemen.assign(get_tree().get_nodes_in_group("policeman"))
	for child in %StarContainer.get_children():
		child.queue_free()
	for i in policemen.size():
		var s = star.instantiate()
		%StarContainer.add_child(s)
