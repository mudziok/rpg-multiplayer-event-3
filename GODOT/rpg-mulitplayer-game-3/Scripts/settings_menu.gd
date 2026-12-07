extends CanvasLayer

enum Page { MAIN, AUDIO, VIDEO, SHADERS }

const AUDIO_TEXT_COLOR := Color(0.9, 0.87, 0.8)
const MENU_WIDTH := 380.0
const SHADERS_MENU_WIDTH := 760.0

@onready var panel: PanelContainer = $Panel
@onready var title: Label = %Title
@onready var hint: Label = %Hint
@onready var main_page: VBoxContainer = %MainPage
@onready var audio_page: VBoxContainer = %AudioPage
@onready var video_page: VBoxContainer = %VideoPage
@onready var shaders_page: VBoxContainer = %ShadersPage

@onready var resume_button: Button = %ResumeButton
@onready var mouseSensitivitySlider: HSlider = %MouseSensitivitySlider
@onready var mouseSensitivityValue: Label = %MouseSensitivityValue
@onready var audio_button: Button = %AudioButton
@onready var video_button: Button = %VideoButton
@onready var quit_button: Button = %QuitButton

@onready var audio_rows: VBoxContainer = %AudioRows
@onready var audio_back_button: Button = %AudioBackButton

@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var vsync_check: CheckButton = %VsyncCheck
@onready var shaders_button: Button = %ShadersButton
@onready var shader_status: Label = %ShaderStatus
@onready var video_back_button: Button = %VideoBackButton

@onready var shader_picker: ShaderPresetPicker = %ShaderPicker
@onready var shaders_back_button: Button = %ShadersBackButton

var _main_return_focus: Control
var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _was_tree_paused: bool = false
var _is_open: bool = false
var _page: Page = Page.MAIN
var _audio_rows: Dictionary[String, Dictionary] = {}


func _ready() -> void:
	_build_audio_rows()
	Settings.shader_preset_changed.connect(_on_shader_preset_changed)

	resume_button.pressed.connect(close_menu)
	mouseSensitivitySlider.min_value = Settings.MIN_MOUSE_SENSITIVITY * 100.0
	mouseSensitivitySlider.max_value = Settings.MAX_MOUSE_SENSITIVITY * 100.0
	mouseSensitivitySlider.value_changed.connect(onMouseSensitivityChanged)
	audio_button.pressed.connect(_on_open_audio)
	video_button.pressed.connect(_on_open_video)
	shaders_button.pressed.connect(_on_open_shaders)
	quit_button.pressed.connect(_on_quit_pressed)
	audio_back_button.pressed.connect(_back_to_main)
	video_back_button.pressed.connect(_back_to_main)
	shaders_back_button.pressed.connect(_back_to_video)

	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	vsync_check.toggled.connect(_on_vsync_toggled)

	shader_picker.preset_selected.connect(_on_shader_preset_selected)
	shader_picker.setup(ShaderPresets.ALL, Settings.shader_preset)

	if OS.has_feature("web"):
		quit_button.visible = false
		vsync_check.disabled = true
		vsync_check.tooltip_text = "VSync is controlled by the browser"

	_refresh_audio()
	_refresh_video()
	_show_page(Page.MAIN)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	if not _is_open:
		if not get_tree().get_nodes_in_group("modal").is_empty():
			get_viewport().set_input_as_handled()
			return
		open_menu()
	elif _page == Page.MAIN:
		close_menu(false)
	elif _page == Page.SHADERS:
		_back_to_video()
	else:
		_back_to_main()

	get_viewport().set_input_as_handled()


func open_menu(restoreMouseCapture: bool = false) -> void:
	if _is_open:
		return

	_refresh_audio()
	_refresh_video()
	_show_page(Page.MAIN)
	_previous_mouse_mode = Input.mouse_mode
	if restoreMouseCapture or _previous_mouse_mode == Input.MOUSE_MODE_HIDDEN:
		_previous_mouse_mode = Input.MOUSE_MODE_CAPTURED
	_was_tree_paused = get_tree().paused
	MouseCapture.showCursor()
	get_tree().paused = true
	_is_open = true
	show()
	resume_button.grab_focus()


func close_menu(captureNow: bool = true) -> void:
	if not _is_open:
		return

	_is_open = false
	hide()
	get_tree().paused = _was_tree_paused
	Settings.save_settings()
	if _previous_mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = _previous_mouse_mode
	elif captureNow:
		MouseCapture.capture()
	else:
		MouseCapture.tryCapture()


func _show_page(page: Page) -> void:
	_page = page
	main_page.visible = page == Page.MAIN
	audio_page.visible = page == Page.AUDIO
	video_page.visible = page == Page.VIDEO
	shaders_page.visible = page == Page.SHADERS
	var halfWidth := (SHADERS_MENU_WIDTH if page == Page.SHADERS else MENU_WIDTH) / 2.0
	panel.offset_left = -halfWidth
	panel.offset_right = halfWidth

	match page:
		Page.MAIN:
			title.text = "PAUSED"
			hint.text = "Esc to resume"
			mouseSensitivitySlider.set_value_no_signal(Settings.mouseSensitivity * 100.0)
			_update_value_label(mouseSensitivityValue, mouseSensitivitySlider.value)
			if visible:
				resume_button.grab_focus()
		Page.AUDIO:
			title.text = "AUDIO SETTINGS"
			hint.text = "Esc to go back"
			_refresh_audio()
			if visible:
				_focus_first_audio_slider()
		Page.VIDEO:
			title.text = "VIDEO SETTINGS"
			hint.text = "Esc to go back"
			_refresh_video()
			if visible:
				fullscreen_check.grab_focus()
		Page.SHADERS:
			title.text = "SHADERS"
			hint.text = "Esc to go back"
			if visible:
				shader_picker.focus_active()


func _on_open_audio() -> void:
	_main_return_focus = audio_button
	_show_page(Page.AUDIO)


func _on_open_video() -> void:
	_main_return_focus = video_button
	_show_page(Page.VIDEO)


func _on_open_shaders() -> void:
	_show_page(Page.SHADERS)


func _back_to_main() -> void:
	_show_page(Page.MAIN)
	if is_instance_valid(_main_return_focus):
		_main_return_focus.grab_focus()


func _back_to_video() -> void:
	_show_page(Page.VIDEO)
	shaders_button.grab_focus()


func _build_audio_rows() -> void:
	for bus_name: String in Settings.get_bus_names():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)

		var label := Label.new()
		label.custom_minimum_size = Vector2(90, 0)
		label.text = bus_name
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", AUDIO_TEXT_COLOR)
		row.add_child(label)

		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(0, 24)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.max_value = 100.0
		slider.step = 1.0
		slider.value_changed.connect(_on_audio_volume_changed.bind(bus_name))
		row.add_child(slider)

		var value_label := Label.new()
		value_label.custom_minimum_size = Vector2(58, 0)
		value_label.text = "100%"
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value_label.add_theme_color_override("font_color", AUDIO_TEXT_COLOR)
		row.add_child(value_label)

		audio_rows.add_child(row)
		_audio_rows[bus_name] = {"slider": slider, "value": value_label}


func _focus_first_audio_slider() -> void:
	if _audio_rows.is_empty():
		return

	var first: HSlider = _audio_rows.values()[0]["slider"]
	first.grab_focus()


func _refresh_audio() -> void:
	for bus_name: String in _audio_rows:
		var row: Dictionary = _audio_rows[bus_name]
		var slider: HSlider = row["slider"]
		var value_label: Label = row["value"]

		slider.set_value_no_signal(Settings.get_bus_volume(bus_name) * 100.0)
		_update_value_label(value_label, slider.value)


func _refresh_video() -> void:
	var mode := DisplayServer.window_get_mode()
	var is_fullscreen := (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)

	fullscreen_check.set_pressed_no_signal(is_fullscreen)
	vsync_check.set_pressed_no_signal(
		DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_ENABLED
	)
	_update_shader_status()


func _on_shader_preset_selected(preset_id: String) -> void:
	Settings.set_shader_preset(preset_id)


func _on_shader_preset_changed(preset_id: String) -> void:
	shader_picker.set_active(preset_id)
	_update_shader_status()


func _update_shader_status() -> void:
	var preset := ShaderPresets.get_data(Settings.shader_preset)
	var label := str(preset.get("label", "Off"))
	shader_status.text = "Current: " + label


func _on_audio_volume_changed(value: float, bus_name: String) -> void:
	Settings.set_bus_volume_percent(bus_name, value)
	var value_label: Label = _audio_rows[bus_name]["value"]
	_update_value_label(value_label, value)


func onMouseSensitivityChanged(percent: float) -> void:
	Settings.setMouseSensitivity(percent / 100.0)
	_update_value_label(mouseSensitivityValue, percent)


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	Settings.set_fullscreen(toggled_on)


func _on_vsync_toggled(toggled_on: bool) -> void:
	Settings.set_vsync_enabled(toggled_on)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _update_value_label(label: Label, value: float) -> void:
	label.text = "%d%%" % roundi(value)
