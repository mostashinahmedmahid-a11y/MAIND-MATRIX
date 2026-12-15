extends Node3D

# ============ CONSTANTS ============
const COLORS := [
	Color("#35D7FF"),
	Color("#A78BFA"),
	Color("#FBBF24"),
	Color("#FB7185")
]
const TILE_SIZE := 1.12
const TILE_SPACING := 1.65
const TOP_ROW_Z := -0.7
const BOTTOM_ROW_Z := 1.5

# ============ STATE ============
var level := 1
var score := 0
var lives := 3
var answered := false
var answer_index := 3
var current_puzzle: Dictionary = {}
var tiles: Array[MeshInstance3D] = []
var labels: Array[Label3D] = []
var tile_bodies: Array[StaticBody3D] = []

var status_label: Label
var level_label: Label
var score_label: Label
var lives_label: Label
var hint_label: Label
var root_ui: CanvasLayer

var last_tap_time := 0.0

# ============ READY ============
func _ready() -> void:
	_make_world()
	_make_ui()
	_build_board()

# ============ WORLD SETUP ============
func _make_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#080D25")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#A9C7FF")
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 6.8, 9.5)
	camera.rotation_degrees = Vector3(-34, 0, 0)
	camera.current = true
	add_child(camera)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -25, 0)
	light.light_energy = 1.3
	add_child(light)

	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 3, 2)
	fill.light_color = Color("#3C8DFF")
	fill.light_energy = 1.2
	fill.omni_range = 12
	add_child(fill)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14, 14)
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#101936")
	floor_mat.roughness = 0.85
	floor_mesh.material_override = floor_mat
	floor_mesh.position.y = -0.28
	add_child(floor_mesh)

# ============ UI SETUP ============
func _make_ui() -> void:
	root_ui = CanvasLayer.new()
	add_child(root_ui)

	var panel := ColorRect.new()
	panel.color = Color(0.025, 0.04, 0.11, 0.96)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 35)
	margin.add_theme_constant_override("margin_bottom", 30)
	root_ui.add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	margin.add_child(v)

	var title := Label.new()
	title.text = "MIND MATRIX"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#55DFFF"))
	v.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "THINK • CONNECT • SOLVE"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("#A8B8E8"))
	v.add_child(subtitle)

	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 30)
	v.add_child(stats)

	level_label = Label.new()
	score_label = Label.new()
	lives_label = Label.new()
	for item in [level_label, score_label, lives_label]:
		item.add_theme_font_size_override("font_size", 16)
		item.add_theme_color_override("font_color", Color.WHITE)
		stats.add_child(item)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var instruction := Label.new()
	instruction.text = "WHICH TILE COMPLETES THE PATTERN?"
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instruction.add_theme_font_size_override("font_size", 19)
	instruction.add_theme_color_override("font_color", Color("#DDE8FF"))
	v.add_child(instruction)

	status_label = Label.new()
	status_label.text = "Study the sequence, then tap the missing tile."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", Color("#9FB2E8"))
	v.add_child(status_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	v.add_child(buttons)

	var hint_button := Button.new()
	hint_button.text = "HINT"
	hint_button.custom_minimum_size = Vector2(125, 54)
	hint_button.pressed.connect(_show_hint)
	buttons.add_child(hint_button)

	var next_button := Button.new()
	next_button.text = "NEXT LEVEL"
	next_button.custom_minimum_size = Vector2(160, 54)
	next_button.pressed.connect(_next_level)
	buttons.add_child(next_button)

	hint_label = Label.new()
	hint_label.text = ""
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_color_override("font_color", Color("#FBBF24"))
	hint_label.add_theme_font_size_override("font_size", 14)
	v.add_child(hint_label)

	var bottom := Control.new()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(bottom)

	var footer := Label.new()
	footer.text = "3D MATH PUZZLE  •  OFFLINE PROTOTYPE"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color("#62739F"))
	v.add_child(footer)

# ============ PUZZLE GENERATOR ============
func _generate_puzzle() -> Dictionary:
	var puzzle_type := (level - 1) % 4
	match puzzle_type:
		0:
			var start := randi_range(1, 10)
			var step := randi_range(2, 9)
			return {
				"display": [start, start + step, start + 2 * step, "?"],
				"answer": start + 3 * step,
				"hint": "Each number increases by %d." % step
			}
		1:
			var n := randi_range(3, 7)
			var vals := []
			for i in range(n, n + 4):
				vals.append(i * i)
			return {
				"display": vals.slice(0, 3) + ["?"],
				"answer": (n + 3) * (n + 3),
				"hint": "These are perfect squares: %d², %d², %d², ..." % [n, n + 1, n + 2]
			}
		2:
			var a := randi_range(2, 6)
			return {
				"display": [a, a * 2, a * 4, "?"],
				"answer": a * 8,
				"hint": "Each number is double the previous one."
			}
		3:
			var x := randi_range(1, 8)
			var y := randi_range(x + 1, x + 6)
			return {
				"display": [x, y, x + y, "?"],
				"answer": x + 2 * y,
				"hint": "Each number is the sum of the two before it."
			}
	return {}

# ============ BOARD BUILD ============
func _build_board() -> void:
	_clear_board()
	answered = false
	current_puzzle = _generate_puzzle()

	level_label.text = "LV %02d" % level
	score_label.text = "SCORE %04d" % score
	lives_label.text = "❤".repeat(lives)
	status_label.text = "Find the rule. Tap the missing tile."
	status_label.add_theme_color_override("font_color", Color("#9FB2E8"))
	hint_label.text = ""

	var seq: Array = current_puzzle["display"]
	for i in range(4):
		var pos := Vector3((i - 1.5) * TILE_SPACING, 0.35, TOP_ROW_Z)
		var is_question := (i == 3)
		_create_tile(pos, seq[i], i, is_question, -1)

	var correct: int = int(current_puzzle["answer"])
	var options: Array = _make_options(correct)
	answer_index = options.find(correct)
	for i in range(4):
		var pos := Vector3((i - 1.5) * TILE_SPACING, 0.35, BOTTOM_ROW_Z)
		_create_tile(pos, options[i], i, false, i)

func _make_options(correct: int) -> Array:
	var opts: Array = [correct]
	var attempts := 0
	while opts.size() < 4 and attempts < 50:
		attempts += 1
		var offset := randi_range(1, max(3, int(abs(correct) * 0.5)))
		var fake := correct + (offset if randf() > 0.5 else -offset)
		if fake != correct and fake > 0 and not opts.has(fake):
			opts.append(fake)
	while opts.size() < 4:
		var f := randi_range(1, 100)
		if not opts.has(f):
			opts.append(f)
	opts.shuffle()
	return opts

func _create_tile(pos: Vector3, value: Variant, tile_id: int, is_question: bool, answer_id: int) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(TILE_SIZE, 0.32, TILE_SIZE)
	mesh_instance.mesh = box

	var mat := StandardMaterial3D.new()
	if is_question:
		mat.albedo_color = Color("#3A4A7A")
	else:
		mat.albedo_color = COLORS[tile_id % COLORS.size()]
	mat.metallic = 0.25
	mat.roughness = 0.28
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 0.35
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	mesh_instance.add_to_group("board_items")
	add_child(mesh_instance)
	tiles.append(mesh_instance)

	var label := Label3D.new()
	label.text = str(value)
	label.font_size = 96 if is_question else 72
	label.pixel_size = 0.005
	label.position = pos + Vector3(0, 0.25, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color.WHITE
	label.add_to_group("board_items")
	add_child(label)
	labels.append(label)

	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(TILE_SIZE, 0.5, TILE_SIZE)
	shape.shape = box_shape
	body.add_child(shape)
	body.add_to_group("board_items")
	body.set_meta("tile_id", tile_id)
	body.set_meta("is_answer", answer_id >= 0)
	body.set_meta("answer_id", answer_id)
	add_child(body)
	tile_bodies.append(body)

func _clear_board() -> void:
	for node in get_tree().get_nodes_in_group("board_items"):
		if is_instance_valid(node):
			var parent := node.get_parent()
			if parent:
				parent.remove_child(node)
			node.queue_free()
	tiles.clear()
	labels.clear()
	tile_bodies.clear()

# ============ INPUT ============
func _input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var is_tap := false

	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
		is_tap = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		is_tap = true

	if not is_tap:
		return

	var now := Time.get_ticks_msec() / 1000.0
	if now - last_tap_time < 0.2:
		return
	last_tap_time = now

	_handle_screen_tap(pos)

func _handle_screen_tap(pos: Vector2) -> void:
	if answered:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := camera.project_ray_origin(pos)
	var dir := camera.project_ray_normal(pos)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 100.0)
	var result := space.intersect_ray(query)
	if result.is_empty():
		return
	var collider = result.collider
	if collider and collider.has_meta("answer_id"):
		var aid: int = int(collider.get_meta("answer_id"))
		if aid >= 0:
			_choose(aid)

# ============ GAME LOGIC ============
func _choose(choice: int) -> void:
	if answered:
		return
	answered = true

	if choice == answer_index:
		score += 100 + level * 10
		status_label.text = "✅ CORRECT! +%d points" % (100 + level * 10)
		status_label.add_theme_color_override("font_color", Color("#6EE7B7"))
		_highlight_tile(choice, Color("#2ECC71"))
	else:
		lives -= 1
		status_label.text = "❌ Wrong! Answer was %s" % str(current_puzzle["answer"])
		status_label.add_theme_color_override("font_color", Color("#FB7185"))
		_highlight_tile(choice, Color("#E74C3C"))
		_highlight_tile(answer_index, Color("#2ECC71"))
		if lives <= 0:
			_game_over()
			return

	score_label.text = "SCORE %04d" % score
	lives_label.text = "❤".repeat(max(0, lives))

func _highlight_tile(tile_id: int, color: Color) -> void:
	var mesh_idx := 4 + tile_id
	if mesh_idx < tiles.size():
		var mat: StandardMaterial3D = tiles[mesh_idx].material_override
		if mat:
			mat.albedo_color = color
			mat.emission = color
			mat.emission_energy_multiplier = 0.8

func _show_hint() -> void:
	if current_puzzle.has("hint"):
		hint_label.text = "💡 " + str(current_puzzle["hint"])

func _next_level() -> void:
	if lives <= 0:
		return
	level += 1
	_build_board()

func _game_over() -> void:
	status_label.text = "💀 GAME OVER! Final score: %d" % score
	status_label.add_theme_color_override("font_color", Color("#FB7185"))
	hint_label.text = "Restarting from level 1..."
	await get_tree().create_timer(2.0).timeout
	level = 1
	score = 0
	lives = 3
	_build_board()
