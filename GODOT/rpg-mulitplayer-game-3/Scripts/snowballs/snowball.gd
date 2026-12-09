extends "res://Scripts/projectile.gd"
class_name Snowball

const BURST_SCENE := preload("res://Scenes/snowball_burst.tscn")

var bouncy := false


func _ready() -> void:
	body_entered.connect(onBodyHit)


func makeBouncy():
	bouncy = true
	physics_material_override = physics_material_override.duplicate()
	physics_material_override.bounce = 1.0
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0


func onBodyHit(body: Node) -> void:
	if not fired or is_queued_for_deletion():
		return
	if body is Lamp:
		body.switchOff()
		spawnBurst.call_deferred(global_position)
		queue_free()
	elif body is Snowman:
		body.on_hit()
	elif bouncy:
		linear_velocity = (linear_velocity * 1.3).limit_length(40.0)


func spawnBurst(impactPosition: Vector3) -> void:
	var burst: CPUParticles3D = BURST_SCENE.instantiate()
	get_parent().add_child(burst)
	burst.global_position = impactPosition
	burst.emitting = true
