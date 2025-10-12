extends Node2D

@export var block: PackedScene
@export var grid_width: int = 20
@export var grid_height: int = 20
@export var block_size: int = 32
@export var initial_move_delay: float = 0.5  # Начальная скорость падения
@export var speed_increase_rate: float = 0.0005  # Насколько ускоряется игра
@export var min_move_delay: float = 0.1  # Максимальная скорость падения

var current_piece = []
var shadow_piece = []  # Массив для блоков тени
var grid = []
var game_over = false
var score = 0
var move_timer = 0.0
var move_delay = 0.5  # Текущая задержка между движениями
var time_since_start = 0.0  # Время с начала игры
var current_piece_color: Color  # Цвет текущей фигурки

var shapes = [
	[Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(3, 0)],  # I
	[Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)],  # O
	[Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(1, 1)],  # T
	[Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(2, 1)],  # L
	[Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(0, 1)],  # J
	[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(2, 1)],  # S
	[Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(2, 0)],  # Z
	[Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(2, 1), Vector2(2,2)], 
]

var shape_colors = [
	Color(0, 1, 1),  # Cyan
	Color(1, 1, 0),  # Yellow
	Color(1, 0, 1),  # Purple
	Color(1, 0.5, 0),  # Orange
	Color(0, 0, 1),  # Blue
	Color(0, 1, 0),  # Green
	Color(1, 0, 0),  # Red
]

# Заполнение сетки
func initialize_grid():
	grid = []
	for y in range(grid_height):
		var row = []
		for x in range(grid_width):
			row.append(null)
		grid.append(row)

# Создание новой фигурки
func spawn_tetromino():
	var shape = shapes[randi() % shapes.size()]
	current_piece_color = shape_colors[randi() % shape_colors.size()]
	current_piece.clear()
	
	var offset_x = (grid_width / 2 - 2) * block_size  # Смещение для центрирования
	for pos in shape:
		var block_instance = block.instantiate()
		var pos_x = (pos.x + offset_x / block_size) * block_size
		var pos_y = pos.y * block_size
		block_instance.position = Vector2(pos_x, pos_y)
		block_instance.modulate = current_piece_color
		add_child(block_instance)
		current_piece.append(block_instance)
	
	# Проверяем коллизию при создании
	if check_collision():
		game_over = true
		for block in current_piece:
			block.queue_free()
		current_piece.clear()
		for block in shadow_piece:
			block.queue_free()
		shadow_piece.clear()
		return
	
	update_shadow()  # Обновляем тень при создании новой фигурки

# Вычисление позиции тени
func calculate_shadow_position():
	var shadow_positions = []
	for block in current_piece:
		shadow_positions.append(block.position)  # Копируем текущие позиции
	
	var drop_distance = 0
	while true:
		for i in range(shadow_positions.size()):
			shadow_positions[i] += Vector2(0, block_size)  # Пробуем опустить на один шаг вниз
		
		for pos in shadow_positions:
			var grid_x = int(pos.x / block_size)
			var grid_y = int(pos.y / block_size)
			if grid_y >= grid_height or grid_x < 0 or grid_x >= grid_width or (grid_y >= 0 and grid[grid_y][grid_x] != null):
				# Коллизия обнаружена, возвращаем позиции на шаг назад
				for i in range(shadow_positions.size()):
					shadow_positions[i] -= Vector2(0, block_size)
				return shadow_positions
		drop_distance += 1
		if drop_distance > grid_height:  # Защита от бесконечного цикла
			return shadow_positions


# Обновление тени
func update_shadow():
	# Удаляем старую тень
	for block in shadow_piece:
		block.queue_free()
	shadow_piece.clear()
	
	# Вычисляем позиции тени
	var shadow_positions = calculate_shadow_position()
	
	# Создаем новые блоки тени
	for pos in shadow_positions:
		var block_instance = block.instantiate()
		block_instance.position = pos
		block_instance.modulate = Color(1, 1, 1, 0.3)  # Полупрозрачный белый
		add_child(block_instance)
		block_instance.modulate = current_piece_color * Color(1, 1, 1, 0.3)
		shadow_piece.append(block_instance)

# Движение фигурки вниз
func move_piece_down():
	for block in current_piece:
		block.position.y += block_size
	
	if check_collision():
		# Возвращаем фигурку на предыдущую позицию
		for block in current_piece:
			block.position.y -= block_size
		
		# Закрепляем фигурку на поле
		place_piece()
		
		# Создаём новую фигурку
		spawn_tetromino()
	else:
		update_shadow()  # Обновляем тень, если нет коллизии

# Проверка коллизии
func check_collision():
	for block in current_piece:
		var grid_x = int(block.position.x / block_size)
		var grid_y = int(block.position.y / block_size)
		
		if grid_y >= grid_height or grid_x < 0 or grid_x >= grid_width or (grid_y >= 0 and grid[grid_y][grid_x] != null):
			return true  
	return false  

# Закрепление фигурки на поле
func place_piece():
	for block in current_piece:
		var grid_x = int(block.position.x / block_size)
		var grid_y = int(block.position.y / block_size)
		grid[grid_y][grid_x] = block 
	clear_full_lines()

# Удаление заполненных линий
func clear_full_lines():
	var full_lines = []
	
	# Находим все заполненные линии
	for y in range(grid_height - 1, -1, -1):  # Проверяем снизу вверх
		if not null in grid[y]:  # Если строка полностью заполнена
			full_lines.append(y)
	
	if full_lines.size() == 0:
		return
	
	# Удаляем блоки из заполненных линий
	for y in full_lines:
		for x in range(grid_width):
			if grid[y][x] != null:
				grid[y][x].queue_free()  # Удаляем блоки из сцены
				grid[y][x] = null
	
	# Перемещаем все блоки вниз
	for y in range(grid_height - 1, -1, -1):
		if y in full_lines:
			continue
		
		var drop_distance = 0
		for line in full_lines:
			if line > y:
				drop_distance += 1
		
		if drop_distance > 0:
			for x in range(grid_width):
				if grid[y][x] != null:
					# Перемещаем блок вниз
					grid[y + drop_distance][x] = grid[y][x]
					grid[y][x] = null
					grid[y + drop_distance][x].position.y = (y + drop_distance) * block_size
	
	# Добавляем новые пустые строки сверху
	for i in range(full_lines.size()):
		var empty_row = []
		for _x in range(grid_width):
			empty_row.append(null)
		grid[i] = empty_row
	
	score += full_lines.size() * 100  # Добавляем очки за удаленные линии

# Обновление позиций блоков
func update_blocks():
	for y in range(grid.size()):
		for x in range(grid[y].size()):
			if grid[y][x] != null:
				grid[y][x].position = Vector2(x * block_size, y * block_size)

# Обработка клавиш для управления фигурой
func _input(event):
	if game_over:
		return
	
	if event.is_action_pressed("ui_left"):
		for block in current_piece:
			block.position.x -= block_size
		if check_collision():
			for block in current_piece:
				block.position.x += block_size  # Отменяем движение влево
		else:
			update_shadow()  # Обновляем тень после движения влево

	elif event.is_action_pressed("ui_right"):
		for block in current_piece:
			block.position.x += block_size
		if check_collision():
			for block in current_piece:
				block.position.x -= block_size  # Отменяем движение вправо
		else:
			update_shadow()  # Обновляем тень после движения вправо

	elif event.is_action_pressed("ui_down"):
		move_piece_down()

	elif event.is_action_pressed("ui_up"):
		rotate_piece()

# Вращение фигуры
func rotate_piece():
	var pivot = current_piece[1].position  # Используем второй блок как точку вращения
	var new_positions = []
	for block in current_piece:
		var offset = block.position - pivot
		var new_position = pivot + Vector2(-offset.y, offset.x)  # Поворот на 90 градусов
		new_positions.append(new_position)
	
	# Проверяем, можно ли повернуть фигуру
	for i in range(current_piece.size()):
		var grid_x = int(new_positions[i].x / block_size)
		var grid_y = int(new_positions[i].y / block_size)
		
		if grid_y >= grid_height or grid_x < 0 or grid_x >= grid_width or (grid_y >= 0 and grid[grid_y][grid_x] != null):
			return  # Нельзя повернуть
	
	# Применяем поворот
	for i in range(current_piece.size()):
		current_piece[i].position = new_positions[i]
	update_shadow()  # Обновляем тень после поворота

# Обновление игры
func _process(delta: float) -> void:
	var score_label = get_node("Label")
	if game_over:
		score_label.text = "Game Over\nScore: " + str(score)
	else:
		score_label.text = "Score: " + str(score)
	
	if game_over:
		return
	
	time_since_start += delta
	
	# Обновляем скорость падения
	move_delay = max(
		min_move_delay,
		initial_move_delay - (time_since_start * speed_increase_rate)
	)
	
	move_timer += delta
	if move_timer >= move_delay:
		move_timer = 0.0
		move_piece_down()

# Отрисовка сетки
func _draw():
	# Вертикальные линии
	for x in range(grid_width + 1):
		draw_line(
			Vector2(x * block_size, 0),
			Vector2(x * block_size, grid_height * block_size),
			Color(0.5, 0.5, 0.5, 0.2),
			1.0
		)
	
	# Горизонтальные линии
	for y in range(grid_height + 1):
		draw_line(
			Vector2(0, y * block_size),
			Vector2(grid_width * block_size, y * block_size),
			Color(0.5, 0.5, 0.5, 0.2),
			1.0
		)

# Инициализация игры
func _ready() -> void:
	initialize_grid()
	spawn_tetromino()
	move_delay = initial_move_delay
	queue_redraw()  # Для отрисовки сетки
