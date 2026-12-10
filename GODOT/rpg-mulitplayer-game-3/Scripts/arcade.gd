class_name Arcade
extends StaticBody3D

@export var arcadeSubviewport: SubViewport
@onready var screenQuad: MeshInstance3D = $Screen
@export var cameraPosition: Node3D
@export var lookAtAnimationDuration: float
@export var gameLink: String
@export var interactionTextOverride: String

@export_group("Tokens")
@export_range(0, 1000000, 1) var tokenCost: int = 1

var player: Player = null
var lastMousePos := Vector2.ZERO

var cameraTween: Tween = null

func _ready():
	if arcadeSubviewport == null or screenQuad == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = arcadeSubviewport.get_texture()
	mat.emission_enabled = true
	mat.emission_texture = arcadeSubviewport.get_texture()
	mat.emission_energy_multiplier = 1.2
	screenQuad.material_override = mat
	pass

func startArcade(new_player: Player) -> bool:
	if player != null or new_player == null:
		return false
	if arcadeSubviewport == null:
		if gameLink.is_empty() or not TokenManager.try_spend_tokens(tokenCost):
			return false
		if OS.shell_open(gameLink) != OK:
			TokenManager.add_tokens(tokenCost)
			return false
		return true
	if cameraPosition == null or screenQuad == null or new_player.camera == null:
		return false
	if not TokenManager.try_spend_tokens(tokenCost):
		return false
	player = new_player
	MouseCapture.showCursor()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	tweenCamera(player.camera, true)
	arcadeSubviewport.propagate_call("on_arcade_interact", [true]) 
	return true

func getInteractionText() -> String:
	if arcadeSubviewport == null and gameLink.is_empty():
		return interactionTextOverride
	if tokenCost == 0:
		return "[E] Play (free)"
	if not TokenManager.can_afford(tokenCost):
		return "Not enough tokens (%d required)" % tokenCost
	var token_word := "token" if tokenCost == 1 else "tokens"
	return "[E] Play (%d %s)" % [tokenCost, token_word]

func stopArcade():
	if player == null:
		return
	MouseCapture.tryCapture()
	player.process_mode = Node.PROCESS_MODE_INHERIT
	tweenCamera(player.camera, false)
	player = null
	arcadeSubviewport.propagate_call("on_arcade_interact", [false])

func tweenCamera(camera: Camera3D, toArcade: bool):
	if cameraTween:
		cameraTween.kill()
	cameraTween = create_tween()
	cameraTween.set_trans(Tween.TRANS_CUBIC)
	cameraTween.set_ease(Tween.EASE_OUT)
	cameraTween.set_parallel(true)
	if (toArcade):
		cameraTween.tween_property(camera, "global_position", cameraPosition.global_position, lookAtAnimationDuration)
		cameraTween.tween_property(camera, "global_rotation", cameraPosition.global_rotation, lookAtAnimationDuration)
	else:
		cameraTween.tween_property(camera, "position", Vector3.ZERO, lookAtAnimationDuration)
		cameraTween.tween_property(camera, "rotation", Vector3.ZERO, lookAtAnimationDuration)

func _input(event: InputEvent) -> void:
	if not player:
		return
	
	if event.is_action_pressed("exit_arcade"):
		stopArcade()
		get_viewport().set_input_as_handled()
		return
	
	if event is InputEventMouse:
		var e := event.duplicate() as InputEventMouse
		
		if MouseCapture.isCaptured():
			var center := Vector2(arcadeSubviewport.size) / 2.0
			e.position = center
			e.global_position = center
		else:
			var pos = screenToViewport(event.position)
			if pos == null:
				get_viewport().set_input_as_handled()
				return
			e.position = pos
			e.global_position = pos
			if e is InputEventMouseMotion:
				e.relative = pos - lastMousePos
			lastMousePos = pos
		arcadeSubviewport.push_input(e, true)
	else:
		arcadeSubviewport.push_input(event)

func screenToViewport(screenPos: Vector2):
	var from := player.camera.project_ray_origin(screenPos)
	var dir := player.camera.project_ray_normal(screenPos)
	
	var inv := screenQuad.global_transform.affine_inverse()
	var o := inv * from
	var d := inv.basis * dir
	if is_zero_approx(d.z):
		return null
	var t := -o.z / d.z
	if t < 0.0:
		return null
	var hit := o + d * t

	var size := (screenQuad.mesh as QuadMesh).size
	var uv := Vector2(hit.x / size.x + 0.5, 0.5 - hit.y / size.y)
	return uv * Vector2(arcadeSubviewport.size)
