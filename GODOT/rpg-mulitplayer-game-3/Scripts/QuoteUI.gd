extends Control

@export var quotesData: Array[QuoteData] = []
@export var quoteLabel: Label
@export var authorLabel: RichTextLabel
@export var pressKeyToContinueLabel: Label

var fadeInDuration = 0.15
var pressKeyToContinueLabelFadeInDelay = 0.15

var fadeOutDuration = 0.3

var canClose = false

func _ready():
	add_to_group("modal")
	modulate.a = 1.0
	quoteLabel.modulate.a = 0.0
	authorLabel.modulate.a = 0.0
	pressKeyToContinueLabel.modulate.a = 0.0
	canClose = false
	
	var randomQuote = quotesData.pick_random()
	
	quoteLabel.text = randomQuote.quote
	authorLabel.text = "[i]" + randomQuote.author + "[/i]"
	
	var tween = create_tween()
	tween.tween_property(quoteLabel, "modulate:a", 1.0, fadeInDuration)
	await tween.finished
	
	tween = create_tween()
	tween.tween_property(authorLabel, "modulate:a", 1.0, fadeInDuration)
	await tween.finished
	
	canClose = true
	
	tween = create_tween()
	tween.tween_property(pressKeyToContinueLabel, "modulate:a", 1.0, fadeInDuration)
	await tween.finished

		
func _input(event: InputEvent):
	if not canClose:
		return
		
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.pressed and not event.is_echo():
		if event is InputEventKey or event.is_action_pressed("shoot"):
			MouseCapture.capture()
		get_viewport().set_input_as_handled()
		_close()
		return
		
func _close():
	canClose = false
	set_process_input(false)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fadeOutDuration)
	await tween.finished
	hide()
	remove_from_group("modal")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
