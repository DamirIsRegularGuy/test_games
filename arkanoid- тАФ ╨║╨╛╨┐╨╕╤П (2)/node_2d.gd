extends Node2D

@export var block_scene: PackedScene
@export var block_count: int = 10

var score = 0
var is_game_over = false

func _ready() -> void:
	if not InputMap.has_action("restart"):
		InputMap.add_action("restart")
		var key = InputEventKey.new()
		key.physical_keycode = KEY_R
		InputMap.action_add_event("restart", key)
	spawn_blocks()
	update_score_label()

func spawn_blocks():
	# Удаление старых блоков
	for block in get_tree().get_nodes_in_group("blocks"):
		block.queue_free()

	# Получение пути
	var path = $blockpath
	if not path or not path.curve:
		push_error("Path2D 'blockpath' or its curve is not valid!")
		return

	var curve = path.curve
	var path_length = curve.get_baked_length()
	var step = path_length / block_count

	for i in range(block_count):
		var offset = i * step
		var spawn_position = curve.sample_baked(offset)
		var block = block_scene.instantiate()
		block.position = spawn_position
		block.position += path.position  # Чтобы совпадало с координатами в сцене

		# Важно: добавляем в группу, если нужно отслеживать
		block.add_to_group("blocks")

		add_child(block)

func add_score(points: int):
	score += points
	update_score_label()

func update_score_label():
	var score_label = get_node_or_null("ScoreLabel")
	if score_label:
		if is_game_over:
			score_label.text = "Game Over\nScore: %s\nPress R to Restart" % score
		else:
			score_label.text = "Score: %s" % score

func game_over():
	print("game_over() called")
	is_game_over = true
	update_score_label()

func check_win_condition():
	if get_tree().get_nodes_in_group("blocks").is_empty():
		is_game_over = true
		var score_label = get_node_or_null("ScoreLabel")
		if score_label:
			score_label.text = "You Win!\nScore: %s\nPress R to Restart" % score

func _input(event):
	if is_game_over and event.is_action_pressed("restart"):
		for block in get_tree().get_nodes_in_group("blocks"):
			block.queue_free()
		score = 0
		is_game_over = false

		var ball = get_node_or_null("Ball")
		if ball and ball.has_method("reset"):
			ball.reset()

		spawn_blocks()
		update_score_label()

func _process(delta: float) -> void:
	pass
