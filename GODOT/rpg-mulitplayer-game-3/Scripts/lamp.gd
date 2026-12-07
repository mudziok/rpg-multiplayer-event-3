class_name Lamp
extends StaticBody3D

const UNLIT_BULB := preload("res://Assets/BuildingMaterials/lamp_unlit.tres")

@onready var light: Light3D = $Light
@onready var bulb: MeshInstance3D = $Lightbulb


func switchOff() -> void:
	if not light.visible:
		return
	light.hide()
	bulb.material_override = UNLIT_BULB
	TokenManager.awardLampToken()
