extends CharacterBody2D

@export var speed = 400
signal platform_changed(direction_plat)

var direction_plat = 0
var current_tween: Tween = null

func _ready() -> void:
	add_to_group("platform")
	var screen_rect = get_viewport_rect()
	var sprite = $Sprite2D
	position.x = screen_rect.size.x / 2
	position.y = screen_rect.size.y * 0.95

func _physics_process(delta):
	var screen_rect = get_viewport_rect()
	
	velocity = Vector2.ZERO
	if Input.is_action_pressed("left") and position.x > 48:
		velocity.x = -speed
		direction_plat = -1
	elif Input.is_action_pressed("right") and position.x < screen_rect.size.x - 48:
		velocity.x = speed
		direction_plat = 1
	else:
		direction_plat = 0
	position.y = screen_rect.size.y * 0.95
	move_and_slide()
	
	emit_signal("platform_changed", direction_plat)

func play_hit_animation():
	if current_tween:
		current_tween.kill()
	
	var sprite = $Sprite2D
	var base_scale = sprite.scale
	var target_scale = base_scale * 1.1
	
	current_tween = create_tween()
	current_tween.tween_property(sprite, "scale", target_scale, 0.1)
	current_tween.tween_property(sprite, "scale", base_scale, 0.1)
