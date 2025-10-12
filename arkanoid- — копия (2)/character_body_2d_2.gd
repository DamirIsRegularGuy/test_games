extends CharacterBody2D

@export var initial_speed = 400.0
@export var min_speed = 300.0
@export var max_speed = 600.0
var speed = initial_speed
var direction = Vector2(-1, 1).normalized()
var direct_platform = 0
var speed_increase = 10.0
@onready var game = get_node("/root/Game")

func _ready() -> void:
	var screen_rect = get_viewport_rect()
	position = screen_rect.size / 2
	var platform = get_tree().get_first_node_in_group("platform")
	if platform:
		platform.platform_changed.connect(_on_platform_changed)
	else:
		push_warning("Platform node not found in group 'platform'")
	if game == null:
		push_error("Game node not found at /root/Game!")

func _physics_process(delta: float) -> void:
	if game == null or game.is_game_over:  # Обновлено
		return
	
	velocity = direction * speed
	var collision = move_and_collide(velocity * delta)

	if collision:
		var collider = collision.get_collider()

		if collider.name == "platform":
			var collision_shape = collider.get_node_or_null("CollisionShape2D")
			var platform_width = 96.0
			if collision_shape and collision_shape.shape is RectangleShape2D:
				platform_width = collision_shape.shape.extents.x * 2
			
			var platform_velocity = direct_platform * 0.2
			var relative_x = (position.x - collider.position.x) / platform_width

			direction = direction.bounce(collision.get_normal())
			direction.x += platform_velocity
			direction.x += relative_x * 0.5
			direction = direction.normalized()

			speed = clamp(speed + speed_increase, min_speed, max_speed)
			
			collider.play_hit_animation()
			game.add_score(10)

		if collider.is_in_group("blocks"):
			collider.destroy()
			direction = direction.bounce(collision.get_normal())
			speed = clamp(speed + speed_increase, min_speed, max_speed)
			game.add_score(100)
			game.check_win_condition()

	var screen_rect = get_viewport_rect()
	if position.x < 0 or position.x > screen_rect.size.x:
		direction.x = -direction.x
		position.x = clamp(position.x, 0, screen_rect.size.x)
	if position.y < 0:
		direction.y = -direction.y
		position.y = 0
	elif position.y > screen_rect.size.y:
		print("Calling game.game_over()")
		game.game_over()
		hide()

func _on_platform_changed(direction_plat: float) -> void:
	direct_platform = direction_plat

func reset():
	var screen_rect = get_viewport_rect()
	position = screen_rect.size / 2
	speed = initial_speed
	direction = Vector2(-1, 1).normalized()
	show()
