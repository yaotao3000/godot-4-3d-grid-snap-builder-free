extends Node3D

## Standalone 3D Modular 2.0m Grid-Snapping Builder Starter (Godot 4.6, MIT)
## Controls:
## - Keys 1..4: Switch modular piece (Floor / Wall / Pillar / Crate)
## - R: Rotate piece 90 degrees
## - Left-click: Place piece at snapped 2m cell
## - Right-click: Remove piece at hovered cell
## - Q / E: Orbit camera

const GRID_SIZE := 2.0

var piece_names := ["Floor Tile (2x2m)", "Stone Wall (2x3m)", "Corner Pillar", "Supply Crate"]
var current_piece := 1
var current_yaw_deg := 0.0
var placed_nodes: Dictionary = {}

var camera: Camera3D
var camera_yaw := 0.72
var camera_dist := 17.5
var ghost_root: Node3D
var hud_label: Label
var hovered_cell := Vector2i(0, 0)

var _capture_frames := 0
var _capture_path := ""

func _ready() -> void:
	_setup_environment()
	_setup_camera()
	_setup_ground_grid()
	_setup_hud()
	_spawn_starter_courtyard()
	_rebuild_ghost()

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture_path = arg.substr(10)
			_capture_frames = 5

func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("#2f5578")
	mat.sky_horizon_color = Color("#b8c9d9")
	mat.ground_bottom_color = Color("#202630")
	sky.sky_material = mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.65
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 38, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 48.0
	add_child(camera)
	_update_camera()

func _update_camera() -> void:
	var target := Vector3(0.0, 1.2, 0.0)
	camera.position = Vector3(
		cos(camera_yaw) * camera_dist,
		10.5,
		sin(camera_yaw) * camera_dist
	)
	camera.look_at(target, Vector3.UP)

func _setup_ground_grid() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(28, 28)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#293440")
	mat.roughness = 0.92
	ground.material_override = mat
	ground.position.y = -0.02
	add_child(ground)

	# 2.0m visual grid lines
	var im := ImmediateMesh.new()
	var grid_mi := MeshInstance3D.new()
	grid_mi.mesh = im
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(0.55, 0.72, 0.88, 0.45)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grid_mi.material_override = lmat
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(-6, 7):
		var c := float(i) * GRID_SIZE
		im.surface_add_vertex(Vector3(c, 0.01, -12.0))
		im.surface_add_vertex(Vector3(c, 0.01, 12.0))
		im.surface_add_vertex(Vector3(-12.0, 0.01, c))
		im.surface_add_vertex(Vector3(12.0, 0.01, c))
	im.surface_end()
	add_child(grid_mi)

func _setup_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 18)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.16, 0.88)
	sb.border_color = Color("#58b4e6")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	canvas.add_child(panel)

	hud_label = Label.new()
	hud_label.add_theme_color_override("font_color", Color("#edf4fc"))
	panel.add_child(hud_label)
	_refresh_hud()

func _refresh_hud() -> void:
	if hud_label == null:
		return
	hud_label.text = "2.0m MODULAR GRID BUILDER  |  Piece: [%d] %s  |  Cell: (%d, %d)  |  Rot: %d°  |  Placed: %d
[1-4] Piece   [R] Rotate 90°   [LMB] Place   [RMB] Remove   [Q/E] Orbit" % [
		current_piece + 1, piece_names[current_piece],
		hovered_cell.x, hovered_cell.y, int(current_yaw_deg), placed_nodes.size()
	]

func _make_piece(kind: int, is_ghost: bool = false) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	if is_ghost:
		mat.albedo_color = Color(0.32, 0.82, 1.0, 0.45)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		mat.roughness = 0.72
	match kind:
		0: # Floor 2x2
			var b := BoxMesh.new()
			b.size = Vector3(1.96, 0.18, 1.96)
			mi.mesh = b
			mi.position.y = 0.09
			if not is_ghost:
				mat.albedo_color = Color("#8f9aa6")
		1: # Wall 2x3
			var b := BoxMesh.new()
			b.size = Vector3(1.98, 2.6, 0.32)
			mi.mesh = b
			mi.position.y = 1.3
			if not is_ghost:
				mat.albedo_color = Color("#c9bda8")
		2: # Corner Pillar
			var b := BoxMesh.new()
			b.size = Vector3(0.52, 3.0, 0.52)
			mi.mesh = b
			mi.position.y = 1.5
			if not is_ghost:
				mat.albedo_color = Color("#74808f")
		3: # Supply Crate
			var b := BoxMesh.new()
			b.size = Vector3(1.05, 1.05, 1.05)
			mi.mesh = b
			mi.position.y = 0.525
			if not is_ghost:
				mat.albedo_color = Color("#c88442")
	mi.material_override = mat
	root.add_child(mi)
	return root

func _place_at(cell: Vector2i, kind: int, yaw_deg: float) -> void:
	var key := "%d:%d:%d" % [cell.x, cell.y, kind]
	if placed_nodes.has(key):
		return
	var node := _make_piece(kind, false)
	node.position = Vector3(cell.x * GRID_SIZE, 0.0, cell.y * GRID_SIZE)
	node.rotation_degrees.y = yaw_deg
	add_child(node)
	placed_nodes[key] = node
	_refresh_hud()

func _spawn_starter_courtyard() -> void:
	for x in range(-2, 3):
		for z in range(-2, 3):
			_place_at(Vector2i(x, z), 0, 0.0)
	for x in range(-2, 3):
		_place_at(Vector2i(x, -2), 1, 0.0)
	for z in range(-1, 2):
		_place_at(Vector2i(-2, z), 1, 90.0)
	for c in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
		_place_at(c, 2, 0.0)
	_place_at(Vector2i(1, 0), 3, 0.0)
	_place_at(Vector2i(0, 1), 3, 0.0)
	hovered_cell = Vector2i(2, 0)

func _rebuild_ghost() -> void:
	if ghost_root != null:
		ghost_root.queue_free()
	ghost_root = _make_piece(current_piece, true)
	ghost_root.position = Vector3(hovered_cell.x * GRID_SIZE, 0.0, hovered_cell.y * GRID_SIZE)
	ghost_root.rotation_degrees.y = current_yaw_deg
	add_child(ghost_root)
	_refresh_hud()

func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_Q):
		camera_yaw -= delta * 1.4
		_update_camera()
	elif Input.is_key_pressed(KEY_E):
		camera_yaw += delta * 1.4
		_update_camera()

	if _capture_frames > 0:
		_capture_frames -= 1
		if _capture_frames == 0 and _capture_path != "":
			var img := get_viewport().get_texture().get_image()
			img.save_png(_capture_path)
			get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1: current_piece = 0; _rebuild_ghost()
			KEY_2: current_piece = 1; _rebuild_ghost()
			KEY_3: current_piece = 2; _rebuild_ghost()
			KEY_4: current_piece = 3; _rebuild_ghost()
			KEY_R:
				current_yaw_deg = fmod(current_yaw_deg + 90.0, 360.0)
				_rebuild_ghost()
	elif event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		var origin := camera.project_ray_origin(m.position)
		var dir := camera.project_ray_normal(m.position)
		if not is_zero_approx(dir.y):
			var t := -origin.y / dir.y
			if t > 0.0:
				var hit := origin + dir * t
				hovered_cell = Vector2i(int(round(hit.x / GRID_SIZE)), int(round(hit.z / GRID_SIZE)))
				if ghost_root:
					ghost_root.position = Vector3(hovered_cell.x * GRID_SIZE, 0.0, hovered_cell.y * GRID_SIZE)
				_refresh_hud()
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_place_at(hovered_cell, current_piece, current_yaw_deg)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			for kind in [3, 2, 1, 0]:
				var key := "%d:%d:%d" % [hovered_cell.x, hovered_cell.y, kind]
				if placed_nodes.has(key):
					placed_nodes[key].queue_free()
					placed_nodes.erase(key)
					_refresh_hud()
					break
