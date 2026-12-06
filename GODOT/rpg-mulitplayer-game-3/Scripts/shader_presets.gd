class_name ShaderPresets
extends RefCounted

const DEFAULT_ID := "off"

const ALL: Array[Dictionary] = [
	{
		"id": "off",
		"label": "Off",
		"description": "No screen effect.",
		"preview": "res://Assets/UI/shader_previews/off.jpg",
		"index": 0,
		"animated": false,
	},
	{
		"id": "psx",
		"label": "PSX",
		"description": "Chunky 90s console pixels with dithered color.",
		"preview": "res://Assets/UI/shader_previews/psx.jpg",
		"index": 1,
		"animated": false,
	},
	{
		"id": "crt",
		"label": "CRT",
		"description": "Curved glass, scanlines and old-TV color fringing.",
		"preview": "res://Assets/UI/shader_previews/crt.jpg",
		"index": 2,
		"animated": false,
	},
	{
		"id": "vhs",
		"label": "VHS",
		"description": "Unstable tape with color bleed, noise and tracking.",
		"preview": "res://Assets/UI/shader_previews/vhs.jpg",
		"index": 3,
		"animated": true,
	},
	{
		"id": "gameboy",
		"label": "Game Boy",
		"description": "Four-shade green handheld look with big pixels.",
		"preview": "res://Assets/UI/shader_previews/gameboy.jpg",
		"index": 4,
		"animated": false,
	},
	{
		"id": "thermal",
		"label": "Thermal",
		"description": "Heat-vision palette based on scene brightness.",
		"preview": "res://Assets/UI/shader_previews/thermal.jpg",
		"index": 5,
		"animated": true,
	},
]


static func get_data(preset_id: String) -> Dictionary:
	for preset in ALL:
		if preset["id"] == preset_id:
			return preset
	return {}


static func has(preset_id: String) -> bool:
	return not get_data(preset_id).is_empty()


static func normalize(preset_id: String) -> String:
	return preset_id if has(preset_id) else DEFAULT_ID
