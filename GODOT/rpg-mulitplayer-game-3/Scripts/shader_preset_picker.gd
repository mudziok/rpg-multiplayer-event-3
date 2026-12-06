class_name ShaderPresetPicker
extends HBoxContainer

signal preset_selected(preset_id: String)

const TEXT_COLOR := Color(0.88, 0.89, 0.94)
const HOVER_TEXT_COLOR := Color(1, 1, 1)
const ACCENT_COLOR := Color(1, 0.87, 0.42)

@onready var _list: VBoxContainer = $ListPanel/ListScroll/ShaderList
@onready var _preview: TextureRect = $PreviewPanel/ShaderPreview
@onready var _description: Label = $PreviewPanel/ShaderDescription

var _presets: Array[Dictionary] = []
var _buttons: Dictionary[String, Button] = {}
var _preview_textures: Dictionary[String, Texture2D] = {}
var _button_group: ButtonGroup
var _active_id: String = ""


func setup(presets: Array[Dictionary], active_id: String) -> void:
	_presets = presets
	_button_group = ButtonGroup.new()
	_button_group.allow_unpress = false
	_build_list()
	set_active(active_id)


func set_active(preset_id: String) -> void:
	if not _buttons.has(preset_id):
		preset_id = str(_presets[0]["id"]) if not _presets.is_empty() else ""

	_active_id = preset_id
	for id: String in _buttons:
		var is_active := id == _active_id
		var button: Button = _buttons[id]
		button.set_pressed_no_signal(is_active)

		var active_mark: Label = button.get_node_or_null("ActiveMark")
		if active_mark != null:
			active_mark.visible = is_active

	_update_details(_active_id)


func focus_active() -> void:
	if _buttons.is_empty():
		return

	var button: Button = _buttons.get(_active_id)
	if button == null:
		button = _buttons.values()[0]
	button.grab_focus()


func _build_list() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()

	var styles := _create_row_styles()
	for preset in _presets:
		var preset_id := str(preset["id"])
		var button := Button.new()
		button.name = "Shader_" + preset_id
		button.text = preset["label"]
		button.tooltip_text = preset["description"]
		button.toggle_mode = true
		button.button_group = _button_group
		button.custom_minimum_size = Vector2(0, 40)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_ALL

		button.add_theme_stylebox_override("normal", styles["normal"])
		button.add_theme_stylebox_override("hover", styles["hover"])
		button.add_theme_stylebox_override("pressed", styles["pressed"])
		button.add_theme_stylebox_override("focus", styles["focus"])
		button.add_theme_color_override("font_color", TEXT_COLOR)
		button.add_theme_color_override("font_hover_color", HOVER_TEXT_COLOR)
		button.add_theme_color_override("font_pressed_color", ACCENT_COLOR)
		button.add_theme_color_override("font_focus_color", ACCENT_COLOR)
		button.add_theme_font_size_override("font_size", 17)
		button.pressed.connect(_on_preset_pressed.bind(preset_id))

		var active_mark := Label.new()
		active_mark.name = "ActiveMark"
		active_mark.text = "✓"
		active_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		active_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		active_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		active_mark.add_theme_color_override("font_color", ACCENT_COLOR)
		active_mark.add_theme_font_size_override("font_size", 17)
		active_mark.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		active_mark.offset_left = -32.0
		active_mark.offset_right = -14.0
		active_mark.offset_top = -11.0
		active_mark.offset_bottom = 11.0
		button.add_child(active_mark)

		_list.add_child(button)
		_buttons[preset_id] = button

		# Do not let Left/Right jump from a preset row to the Back button.
		var self_path := button.get_path()
		button.focus_neighbor_left = self_path
		button.focus_neighbor_right = self_path


func _on_preset_pressed(preset_id: String) -> void:
	if preset_id == _active_id:
		return
	preset_selected.emit(preset_id)


func _update_details(preset_id: String) -> void:
	var preset := ShaderPresets.get_data(preset_id)
	if preset.is_empty():
		_preview.texture = null
		_description.text = ""
		return

	if not _preview_textures.has(preset_id):
		_preview_textures[preset_id] = load(preset["preview"]) as Texture2D

	_preview.texture = _preview_textures[preset_id]
	_description.text = preset["description"]


func _create_row_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 14.0
	style.content_margin_right = 30.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _create_row_styles() -> Dictionary[String, StyleBoxFlat]:
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = Color(1, 0.87, 0.42, 0.9)
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(3)

	return {
		"normal": _create_row_style(
			Color(0.08, 0.095, 0.15, 0.98),
			Color(0.15, 0.18, 0.27, 1),
		),
		"hover": _create_row_style(
			Color(0.12, 0.14, 0.22, 0.98),
			Color(0.24, 0.3, 0.44, 1),
		),
		"pressed": _create_row_style(
			Color(0.16, 0.18, 0.27, 0.98),
			Color(1, 0.87, 0.42, 0.62),
		),
		"focus": focus,
	}
