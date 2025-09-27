extends Node2D

# Constants for better maintainability
const SPEED_DEFAULT = 300.0
const SPEED_BOOST = 500.0
const ECHO_RECORD_FRAMES = 2
const MAX_ECHO_POSITIONS = 1000  # Prevent excessive memory usage
const WALL_LAYER = 1  # Collision layer for walls
const PLAYER_LAYER = 2  # Collision layer for player and echoes

var speed = SPEED_DEFAULT
var echo_positions = []
var recording = true
var echoes = []
var echo_colors = [
	Color(0, 0.8, 1, 0.7),  # Bright blue
	Color(0.6, 0, 1, 0.6),  # Purple
	Color(1, 0.3, 0.8, 0.5),  # Pink
	Color(1, 0.5, 0, 0.4)   # Orange
]
var frame_counter = 0
var switches = []
var doors = []
var boost_pads = []
var player_body: CharacterBody2D
var has_won = false

func _ready():
	print("Entering _ready")  # Debug: Confirm _ready is called
	# Create background
	create_background()
	
	# Initialize player
	player_body = CharacterBody2D.new()
	player_body.position = Vector2(100, 100)
	var collision_shape = CollisionShape2D.new()
	collision_shape.shape = RectangleShape2D.new()
	collision_shape.shape.extents = Vector2(16, 16)
	player_body.add_child(collision_shape)
	player_body.collision_layer = PLAYER_LAYER
	player_body.collision_mask = WALL_LAYER
	player_body.z_index = 1  # Player above walls and background
	add_child(player_body)
	
	var player_visual = ColorRect.new()
	player_visual.size = Vector2(32, 32)
	player_visual.color = Color(0, 1, 1)
	player_body.add_child(player_visual)
	
	# Call create_level_elements
	print("Calling create_level_elements")  # Debug: Confirm function call
	create_level_elements()
	
	# Add Camera2D to center view on maze
	var camera = Camera2D.new()
	camera.position = Vector2(400, 300)  # Center of 800x600 maze
	camera.zoom = Vector2(1, 1)  # Default zoom
	camera.enabled = true  # Make this the active camera
	add_child(camera)
	
	# Debug: Confirm nodes are added
	print("Player created at: ", player_body.position)

func create_background():
	# Add a light gray background to make walls visible
	var background = ColorRect.new()
	background.size = Vector2(800, 600)  # Cover maze area
	background.color = Color(0.8, 0.8, 0.8)  # Light gray
	background.z_index = -1  # Behind all other elements
	add_child(background)
	print("Background created")

func create_level_elements():
	print("Inside create_level_elements")  # Debug: Confirm function execution
	create_maze_walls()
	create_puzzle_elements()

func create_maze_walls():
	var wall_color = Color(0.3, 0.3, 0.3, 1.0)  # Ensure alpha is 1.0
	
	# Create outer border walls
	create_wall_rect(50, 50, 700, 20, wall_color)   # Top wall
	create_wall_rect(50, 50, 20, 500, wall_color)   # Left wall
	create_wall_rect(730, 50, 20, 500, wall_color)  # Right wall
	create_wall_rect(50, 530, 700, 20, wall_color)  # Bottom wall
	
	# Inner maze walls
	create_wall_rect(150, 150, 100, 20, wall_color)
	create_wall_rect(300, 200, 20, 100, wall_color)
	create_wall_rect(450, 150, 100, 20, wall_color)
	create_wall_rect(200, 300, 150, 20, wall_color)
	create_wall_rect(500, 250, 20, 150, wall_color)
	create_wall_rect(150, 450, 200, 20, wall_color)
	create_wall_rect(450, 400, 150, 20, wall_color)

func create_wall_rect(x, y, width, height, color):
	var wall = StaticBody2D.new()
	wall.position = Vector2(x, y)
	var collision_shape = CollisionShape2D.new()
	collision_shape.shape = RectangleShape2D.new()
	collision_shape.shape.extents = Vector2(width / 2, height / 2)
	collision_shape.position = Vector2(width / 2, height / 2)
	wall.add_child(collision_shape)
	wall.collision_layer = WALL_LAYER
	wall.collision_mask = PLAYER_LAYER
	wall.z_index = 0  # Walls below player and elements
	add_child(wall)
	
	var wall_visual = ColorRect.new()
	wall_visual.size = Vector2(width, height)
	wall_visual.color = color
	wall.add_child(wall_visual)
	
	# Debug: Confirm wall creation
	print("Wall created at: ", wall.position, " size: ", wall_visual.size)

func create_puzzle_elements():
	var switch_positions = [
		Vector2(100, 200),
		Vector2(400, 350),
		Vector2(600, 480)
	]
	
	for i in range(switch_positions.size()):
		var switch = PressureSwitch.new()
		switch.setup(Vector2(switch_positions[i].x, switch_positions[i].y), self, i + 1)
		switches.append(switch)
		switch.switch_node.z_index = 1  # Above walls
		add_child(switch.switch_node)
	
	var door = Door.new()
	door.setup(Vector2(350, 280), self, switches)
	doors.append(door)
	door.door_node.z_index = 1
	add_child(door.door_node)
	
	var boost_pad = BoostPad.new()
	boost_pad.setup(Vector2(600, 200), self)
	boost_pads.append(boost_pad)
	boost_pad.pad_node.z_index = 1
	add_child(boost_pad.pad_node)
	
	var instructions = Label.new()
	instructions.text = "TEMPORAL MAZE - Arrows: Move, Space: Echo, ESC: Reset"
	instructions.position = Vector2(100, 20)
	instructions.add_theme_color_override("font_color", Color.CYAN)
	instructions.z_index = 2  # Above all elements
	add_child(instructions)

func _physics_process(delta):
	if has_won:
		return
	
	frame_counter += 1
	
	if recording and frame_counter % ECHO_RECORD_FRAMES == 0 and echo_positions.size() < MAX_ECHO_POSITIONS:
		echo_positions.append(player_body.position)
	
	var input_vector = Vector2.ZERO
	if Input.is_action_pressed("ui_right"):
		input_vector.x += 1
	if Input.is_action_pressed("ui_left"):
		input_vector.x -= 1
	if Input.is_action_pressed("ui_up"):
		input_vector.y -= 1
	if Input.is_action_pressed("ui_down"):
		input_vector.y += 1
	
	if input_vector.length() > 0:
		input_vector = input_vector.normalized()
		player_body.velocity = input_vector * speed
		player_body.move_and_slide()
	else:
		player_body.velocity = Vector2.ZERO
	
	for echo in echoes:
		echo.update_echo(delta)
	
	for door in doors:
		door.update_door()
	
	for pad in boost_pads:
		pad.check_boost(self)
	
	check_all_interactions()

func check_all_interactions():
	var all_entities = [{"type": "player", "position": player_body.position}]
	
	for echo in echoes:
		if echo.echo_node:
			all_entities.append({"type": "echo", "position": echo.echo_node.position})
	
	for switch in switches:
		switch.check_interactions(all_entities)
	
	if doors[0].is_open and player_body.position.distance_to(doors[0].door_node.position + Vector2(7.5, 20)) < 30:
		has_won = true
		var win_label = Label.new()
		win_label.text = "YOU WIN!"
		win_label.position = Vector2(350, 250)
		win_label.add_theme_color_override("font_color", Color.GREEN)
		win_label.z_index = 2
		add_child(win_label)
		print("Victory!")

func _input(event):
	if has_won:
		return
	
	if event.is_action_pressed("ui_accept"):
		create_echo()
	
	if event.is_action_pressed("ui_cancel"):
		reset_level()

func create_echo():
	if echo_positions.size() > 0:
		var echo = Echo.new()
		var color_index = echoes.size() % echo_colors.size()
		echo.setup(echo_positions.duplicate(), self, echo_colors[color_index])
		echoes.append(echo)
		echo.echo_node.z_index = 1  # Echoes above walls
		add_child(echo.echo_node)
		echo_positions.clear()
		print("Echo #", echoes.size(), " created!")
		create_screen_shake()

func reset_level():
	for echo in echoes:
		echo.cleanup()
	echoes.clear()
	echo_positions.clear()
	player_body.position = Vector2(100, 100)
	player_body.velocity = Vector2.ZERO
	speed = SPEED_DEFAULT
	for switch in switches:
		switch.is_pressed = false
		switch.switch_node.get_child(0).color = Color.RED
	for door in doors:
		door.is_open = false
		door.door_node.get_child(0).color = Color(0.5, 0.3, 0.1)
	has_won = false
	print("Level reset!")

func create_screen_shake():
	var tween = create_tween()
	for i in range(10):
		var shake_func = func(): player_body.position += Vector2(randf_range(-3, 3), randf_range(-3, 3))
		tween.tween_callback(shake_func)
		tween.tween_interval(0.02)

# Echo class
class Echo:
	var positions = []
	var current_frame = 0
	var echo_node: CharacterBody2D
	var parent_node
	
	func setup(recorded_positions, parent, color):
		positions = recorded_positions
		parent_node = parent
		
		echo_node = CharacterBody2D.new()
		var collision_shape = CollisionShape2D.new()
		collision_shape.shape = RectangleShape2D.new()
		collision_shape.shape.extents = Vector2(16, 16)
		echo_node.add_child(collision_shape)
		echo_node.collision_layer = PLAYER_LAYER
		echo_node.collision_mask = WALL_LAYER
		
		var visual = ColorRect.new()
		visual.size = Vector2(32, 32)
		visual.color = color
		echo_node.add_child(visual)
		
		var outline = ColorRect.new()
		outline.size = Vector2(36, 36)
		outline.position = Vector2(-2, -2)
		outline.color = Color(1, 1, 1, 0.3)
		visual.add_child(outline)
		visual.move_child(outline, 0)
		
		if positions.size() > 0:
			echo_node.position = positions[0]
	
	func update_echo(delta):
		if current_frame < positions.size():
			var target_pos = positions[current_frame]
			var velocity = (target_pos - echo_node.position) / delta
			echo_node.velocity = velocity
			if echo_node.move_and_slide():
				current_frame = positions.size()
			else:
				echo_node.position = target_pos
				current_frame += 1
				if current_frame % 5 == 0:
					create_trail_dot()
	
	func create_trail_dot():
		var dot = ColorRect.new()
		dot.size = Vector2(4, 4)
		dot.position = echo_node.position + Vector2(14, 14)
		var base_color = echo_node.get_child(1).color
		dot.color = Color(base_color.r, base_color.g, base_color.b, 0.3)
		dot.z_index = 0  # Dots behind player and echoes
		parent_node.add_child(dot)
		
		var tween = dot.create_tween()
		tween.tween_property(dot, "modulate:a", 0.0, 1.0)
		tween.tween_callback(dot.queue_free)
	
	func cleanup():
		if echo_node:
			echo_node.queue_free()

# PressureSwitch class
class PressureSwitch:
	var switch_node: Node2D
	var is_pressed = false
	var activation_radius = 30
	var parent_node
	
	func setup(pos, parent, index):
		parent_node = parent
		switch_node = Node2D.new()
		switch_node.position = pos
		
		var visual = ColorRect.new()
		visual.size = Vector2(30, 15)
		visual.color = Color.RED
		switch_node.add_child(visual)
		
		var label = Label.new()
		label.text = "S" + str(index)
		label.position = Vector2(8, -20)
		label.add_theme_color_override("font_color", Color.WHITE)
		visual.add_child(label)
	
	func check_interactions(entities):
		var was_pressed = is_pressed
		is_pressed = false
		
		for entity in entities:
			var distance = entity.position.distance_to(switch_node.position + Vector2(15, 7.5))
			if distance < activation_radius:
				is_pressed = true
				break
		
		switch_node.get_child(0).color = Color.GREEN if is_pressed else Color.RED
		if is_pressed and not was_pressed:
			print("Switch ", switch_node.get_child(0).get_child(0).text, " activated!")

# Door class
class Door:
	var door_node: Node2D
	var required_switches
	var is_open = false
	
	func setup(pos, parent, switches):
		required_switches = switches
		door_node = Node2D.new()
		door_node.position = pos
		
		var visual = ColorRect.new()
		visual.size = Vector2(15, 40)
		visual.color = Color(0.5, 0.3, 0.1)
		door_node.add_child(visual)
		
		var label = Label.new()
		label.text = "EXIT"
		label.position = Vector2(20, 10)
		label.add_theme_color_override("font_color", Color.WHITE)
		visual.add_child(label)
	
	func update_door():
		var switches_active = 0
		for switch in required_switches:
			if switch.is_pressed:
				switches_active += 1
		
		var should_open = switches_active >= 3
		if should_open != is_open:
			is_open = should_open
			door_node.get_child(0).color = Color.GREEN if is_open else Color(0.5, 0.3, 0.1)
			print("Door ", "OPENED!" if is_open else "CLOSED!")

# BoostPad class
class BoostPad:
	var pad_node: Node2D
	var parent_node
	
	func setup(pos, parent):
		parent_node = parent
		pad_node = Node2D.new()
		pad_node.position = pos
		
		var visual = ColorRect.new()
		visual.size = Vector2(80, 40)
		#visual.color = Color.YELLOW
		pad_node.add_child(visual)
		
		var label = Label.new()
		label.text = "BOOST!"
		label.position = Vector2(15, 10)
		visual.add_child(label)
	
	func check_boost(player):
		var distance = player.player_body.position.distance_to(pad_node.position + Vector2(40, 20))
		if distance < 50:
			player.speed = SPEED_BOOST
			pad_node.get_child(0).color = Color.ORANGE
		else:
			player.speed = SPEED_DEFAULT
			pad_node.get_child(0).color = Color.YELLOW
