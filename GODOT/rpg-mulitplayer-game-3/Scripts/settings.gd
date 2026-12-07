extends Node

## Audio, video and screen-shader settings, autoloaded as "Settings".

signal shader_preset_changed(preset_id: String)

const SETTINGS_PATH := "user://settings.cfg"
const AUDIO_SECTION := "audio"
const CONTROLS_SECTION := "controls"
const VIDEO_SECTION := "video"
const SHADER_SECTION := "shader"
const MIN_VOLUME_DB := -80.0
const SAVE_DELAY := 0.5
const MIN_MOUSE_SENSITIVITY := 0.0
const MAX_MOUSE_SENSITIVITY := 1.0

const DEFAULT_BUS_VOLUMES: Dictionary[String, float] = {
	"Master": 1.0,
	"Music": 1.0,
	"SFX": 1.0,
}

var bus_volumes: Dictionary[String, float] = {}
var mouseSensitivity: float = 1.0
var fullscreen_enabled: bool = false
var vsync_enabled: bool = true

var _shader_preset: String = ShaderPresets.DEFAULT_ID
var _save_timer: Timer

var shader_preset: String:
	get:
		return _shader_preset


func _init() -> void:
	for bus_name: String in DEFAULT_BUS_VOLUMES:
		bus_volumes[bus_name] = DEFAULT_BUS_VOLUMES[bus_name]


func _ready() -> void:
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DELAY
	_save_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_save_timer.timeout.connect(save_settings)
	add_child(_save_timer)

	_load_settings()
	_validate_audio_buses()


func _exit_tree() -> void:
	save_settings()


# Audio API (linear 0.0 - 1.0)

func get_bus_names() -> Array[String]:
	var names: Array[String] = []
	for bus_name: String in bus_volumes:
		names.append(bus_name)
	return names


func set_bus_volume(bus_name: String, linear_volume: float) -> void:
	if AudioServer.get_bus_index(bus_name) < 0:
		push_warning("Settings: audio bus '%s' not found" % bus_name)
		return

	bus_volumes[bus_name] = clampf(linear_volume, 0.0, 1.0)
	_apply_volume(bus_name)
	_queue_save()


func set_bus_volume_percent(bus_name: String, percent: float) -> void:
	set_bus_volume(bus_name, percent / 100.0)


func get_bus_volume(bus_name: String) -> float:
	return bus_volumes.get(bus_name, 0.0)


func setMouseSensitivity(multiplier: float) -> void:
	mouseSensitivity = clampf(multiplier, MIN_MOUSE_SENSITIVITY, MAX_MOUSE_SENSITIVITY)
	_queue_save()


# Video and shader API

func set_fullscreen(enabled: bool) -> void:
	fullscreen_enabled = enabled
	_apply_fullscreen()
	_queue_save()


func set_vsync_enabled(enabled: bool) -> void:
	vsync_enabled = enabled
	_apply_vsync()
	_queue_save()


func set_shader_preset(preset_id: String) -> void:
	var normalized := ShaderPresets.normalize(preset_id)
	if _shader_preset == normalized:
		return

	_shader_preset = normalized
	shader_preset_changed.emit(normalized)
	_queue_save()


# Apply and persistence

func save_settings() -> void:
	var config := ConfigFile.new()

	for bus_name: String in bus_volumes:
		var key := bus_name.to_snake_case() + "_volume"
		config.set_value(AUDIO_SECTION, key, bus_volumes[bus_name])

	config.set_value(CONTROLS_SECTION, "mouse_sensitivity", mouseSensitivity)
	config.set_value(VIDEO_SECTION, "fullscreen", fullscreen_enabled)
	config.set_value(VIDEO_SECTION, "vsync", vsync_enabled)
	config.set_value(SHADER_SECTION, "preset", _shader_preset)

	var err := config.save(SETTINGS_PATH)
	if err != OK:
		push_warning("Settings: could not save %s (%s)" % [SETTINGS_PATH, error_string(err)])


func _load_settings() -> void:
	var config := ConfigFile.new()
	var err := config.load(SETTINGS_PATH)
	if err != OK:
		if err != ERR_FILE_NOT_FOUND:
			push_warning("Settings: could not load %s (%s)" % [SETTINGS_PATH, error_string(err)])
		_apply_audio()
		_apply_video()
		return

	for bus_name: String in bus_volumes:
		var key := bus_name.to_snake_case() + "_volume"
		var saved_volume := float(config.get_value(AUDIO_SECTION, key, bus_volumes[bus_name]))
		bus_volumes[bus_name] = clampf(saved_volume, 0.0, 1.0)

	mouseSensitivity = clampf(
		float(config.get_value(CONTROLS_SECTION, "mouse_sensitivity", mouseSensitivity)),
		MIN_MOUSE_SENSITIVITY,
		MAX_MOUSE_SENSITIVITY
	)
	fullscreen_enabled = bool(config.get_value(VIDEO_SECTION, "fullscreen", fullscreen_enabled))
	vsync_enabled = bool(config.get_value(VIDEO_SECTION, "vsync", vsync_enabled))

	var saved_preset := str(config.get_value(SHADER_SECTION, "preset", ShaderPresets.DEFAULT_ID))
	_shader_preset = ShaderPresets.normalize(saved_preset)
	if _shader_preset != saved_preset:
		_queue_save()

	_apply_audio()
	_apply_video()


func _apply_audio() -> void:
	for bus_name: String in bus_volumes:
		_apply_volume(bus_name)


func _apply_volume(bus_name: String) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return

	var volume := get_bus_volume(bus_name)
	var volume_db := MIN_VOLUME_DB if volume <= 0.0 else linear_to_db(volume)
	AudioServer.set_bus_volume_db(bus_index, volume_db)


func _apply_video() -> void:
	# Fullscreen and VSync cannot be applied before a user gesture on the web.
	if OS.has_feature("web"):
		return

	_apply_fullscreen()
	_apply_vsync()


func _apply_fullscreen() -> void:
	var mode := (
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen_enabled
		else DisplayServer.WINDOW_MODE_WINDOWED
	)
	DisplayServer.window_set_mode(mode)


func _apply_vsync() -> void:
	var mode := (
		DisplayServer.VSYNC_ENABLED
		if vsync_enabled
		else DisplayServer.VSYNC_DISABLED
	)
	DisplayServer.window_set_vsync_mode(mode)


func _validate_audio_buses() -> void:
	for bus_name: String in DEFAULT_BUS_VOLUMES:
		if AudioServer.get_bus_index(bus_name) < 0:
			push_error("Settings: audio bus '%s' is missing" % bus_name)


func _queue_save() -> void:
	if is_instance_valid(_save_timer):
		_save_timer.start()
