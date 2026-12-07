extends CanvasLayer

@onready var token_label: Label = $TokenLabel

func _ready() -> void:
	TokenManager.tokens_changed.connect(_update_tokens)
	TokenManager.lampTokenAwarded.connect(showLampReward)
	_update_tokens(TokenManager.get_tokens())

func _update_tokens(amount: int) -> void:
	token_label.text = "Tokens: %d" % amount


func showLampReward() -> void:
	$LampReward.show()
	$LampRewardTimer.start()
	$LampRewardSound.play()
