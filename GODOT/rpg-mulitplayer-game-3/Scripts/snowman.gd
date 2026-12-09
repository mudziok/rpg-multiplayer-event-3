class_name Snowman
extends CharacterBody3D

# - Powiedz mi, po co jest ten bałwan?
# - Właśnie po co?
# - Otóż to, nikt nie wie po co, więc nie musisz się obawiać, że ktoś zapyta. Wiesz co robi ten bałwan? On odpowiada żywotnym potrzebom całego społeczeństwa. To jest bałwan na skalę naszych możliwości. Ty wiesz co my robimy tym bałwanem? My otwieramy oczy niedowiarkom. Patrzcie, mówimy, to nasze, przez nas wykonane i to nie jest nasze ostatnie słowo! I nikt nie ma prawa się przyczepić, bo to jest bałwan społeczny, w oparciu o sześć instytucji – który sobie stopnieje, do wiosny na świeżym powietrzu, i co się wtedy zrobi?

@export var follow_speed: float
@export var rotation_speed: float

var follows: bool = false
var player: Node3D
var sound_ref

func set_player(player_node):
	player = player_node
	$Health.health_changed.connect(_on_damage)

func on_hit():
	$DamageSound.play()
	follows = true
	$Health.take_damage(1)
	
func _on_damage(new_health: int):
	if new_health <= 0:
		# - Protokół zniszczenia...
		# - Prawdziwe pieniądze zarabia się tylko na drogich, śnieżnych inwestycjach.
		$DamageSound.finished.connect(_remove_snowman)
		follows = false
		$CollisionShape3D.set_deferred("disabled", true)
		$Model.hide()

func _remove_snowman():
	#pewnie można sprzątnąć tego bałwana tez jakoś po ludzku
	queue_free()

func _physics_process(delta: float) -> void:
	if follows:
		var towards_player = player.global_position - global_position
		towards_player.y = 0
		velocity = follow_speed * delta * towards_player.normalized()
		var look_at = transform.looking_at(player.global_position)
		transform = transform.interpolate_with(look_at, delta * rotation_speed)
		move_and_slide()
