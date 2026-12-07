extends Node

var onWeb := OS.has_feature("web")
var released := false

var wasCaptured := false
var cursorVisibleTime := 0.0


func isCaptured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

func capture():
	released = false
	cursorVisibleTime = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func tryCapture():
	released = false
	if not onWeb:
		capture()

func showCursor():
	wasCaptured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func toggle():
	if isCaptured():
		released = true
		wasCaptured = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		capture()

func canLook() -> bool:
	return isCaptured() or not onWeb

func captureOnInput(event: InputEvent, keysToo := false) -> bool:
	if not onWeb or isCaptured():
		return false
	if event.is_action_pressed("shoot"):
		capture()
		return true
	if keysToo and not released and event is InputEventKey and event.pressed and not event.echo and event.keycode != KEY_ESCAPE:
		capture()
	return false

func ignoreInput(event: InputEvent) -> bool:
	if not onWeb or isCaptured():
		return false
	if released:
		return true
	return event is InputEventMouseMotion and not get_viewport().get_visible_rect().has_point(event.position)

func checkWeb(delta: float) -> bool:
	if not onWeb:
		return false
	var captured := isCaptured()
	if wasCaptured and not captured and not released:
		wasCaptured = false
		return true
	wasCaptured = captured
	if not released and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		cursorVisibleTime += delta
		if cursorVisibleTime >= 0.25:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		cursorVisibleTime = 0.0
	return false
