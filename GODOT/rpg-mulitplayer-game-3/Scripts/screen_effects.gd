extends CanvasLayer

@onready var _overlay: ColorRect = $Overlay

var _material: ShaderMaterial
var _applied_preset: String = ShaderPresets.DEFAULT_ID
var _effect_time: float = 0.0
var _animated: bool = false


func _ready() -> void:
	_material = _overlay.material as ShaderMaterial
	Settings.shader_preset_changed.connect(_apply_preset)
	_apply_preset(Settings.shader_preset)


func _process(delta: float) -> void:
	if not _animated:
		return

	_effect_time += delta
	if _material != null:
		_material.set_shader_parameter("effect_time", _effect_time)


func _apply_preset(preset_id: String) -> void:
	var preset := ShaderPresets.get_data(preset_id)
	if preset.is_empty():
		preset = ShaderPresets.get_data(ShaderPresets.DEFAULT_ID)

	_applied_preset = preset["id"]
	_animated = bool(preset.get("animated", false))

	if _material != null:
		_material.set_shader_parameter("preset", preset["index"])
		_material.set_shader_parameter("effect_time", _effect_time)

	visible = _applied_preset != ShaderPresets.DEFAULT_ID
