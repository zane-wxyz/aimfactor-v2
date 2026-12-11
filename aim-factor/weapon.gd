extends CharacterBody3D

@export var fire_cooldown: float = 0.08
@export var ray_length: float = 200.0
@export var recoil_kick: float = 0.08
@export var recoil_return_speed: float = 14.0
@export var pitch_min_deg: float = -85.0
@export var pitch_max_deg: float = 85.0
@export var eye_height: float = 1.65

@onready var head: Node3D = find_child("Head", true, false) as Node3D
@onready var camera: Camera3D = find_child("Camera3D", true, false) as Camera3D
@onready var weapon_mesh: Node3D = find_child("Sketchfab_Scene", true, false) as Node3D
@onready var target_manager: Node = find_child("TargetManager", true, false)
@onready var menu_ui: CanvasLayer = find_child("MenuUI", true, false) as CanvasLayer

var _settings: Node = null
var _cooldown_timer: float = 0.0
var _recoil_offset: Vector3 = Vector3.ZERO
var _base_weapon_pos: Vector3 = Vector3.ZERO

func _ready() -> void:
	if weapon_mesh != null:
		_base_weapon_pos = weapon_mesh.position
	if head != null:
		head.position = Vector3(0.0, eye_height, 0.0)
	if camera != null:
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO

	_settings = get_node_or_null("/root/Settings")
	if _settings != null and _settings.has_signal("settings_changed"):
		_settings.connect("settings_changed", _apply_settings)
	_apply_settings()
	_ensure_arena_floor_and_lights()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _is_menu_open() -> bool:
	if menu_ui != null and "menu_open" in menu_ui:
		return bool(menu_ui.get("menu_open"))
	return false

func _apply_settings() -> void:
	if camera != null and _settings != null and "fov" in _settings:
		camera.fov = float(_settings.get("fov"))

func _ensure_arena_floor_and_lights() -> void:
	var floor_node := find_child("ArenaFloorBody", true, false) as StaticBody3D
	if floor_node == null:
		floor_node = StaticBody3D.new()
		floor_node.name = "ArenaFloorBody"
		floor_node.position = Vector3(0.0, -0.5, -8.0)

		var box := BoxMesh.new()
		box.size = Vector3(80.0, 1.0, 80.0)

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.16, 0.18, 0.24, 1.0)
		mat.roughness = 0.75
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		var floor_mesh := MeshInstance3D.new()
		floor_mesh.name = "ArenaFloor"
		floor_mesh.mesh = box
		floor_mesh.material_override = mat
		floor_node.add_child(floor_mesh)

		var shape := BoxShape3D.new()
		shape.size = Vector3(80.0, 1.0, 80.0)
		var col := CollisionShape3D.new()
		col.shape = shape
		floor_node.add_child(col)

		add_child(floor_node)

	if find_child("ArenaKeyLight", true, false) == null:
		var sun := DirectionalLight3D.new()
		sun.name = "ArenaKeyLight"
		sun.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
		sun.light_energy = 1.8
		add_child(sun)

	if find_child("ArenaFillLight", true, false) == null:
		var fill := OmniLight3D.new()
		fill.name = "ArenaFillLight"
		fill.position = Vector3(0.0, 3.5, -2.0)
		fill.light_energy = 2.6
		fill.omni_range = 30.0
		add_child(fill)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func _process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer = max(0.0, _cooldown_timer - delta)
	_recoil_offset = _recoil_offset.lerp(Vector3.ZERO, min(1.0, recoil_return_speed * delta))
	if weapon_mesh != null:
		weapon_mesh.position = _base_weapon_pos + _recoil_offset

func _input(event: InputEvent) -> void:
	if _is_menu_open():
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		_fire()

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventMouseMotion:
		var sens_val: float = 0.5
		if _settings != null and "valorant_sensitivity" in _settings:
			sens_val = float(_settings.get("valorant_sensitivity"))
		var sens: float = sens_val * 0.0022
		if head != null:
			head.rotate_y(-event.relative.x * sens)
		elif camera != null:
			camera.rotate_y(-event.relative.x * sens)

		if camera != null:
			camera.rotate_x(-event.relative.y * sens)
			camera.rotation.x = clamp(
				camera.rotation.x,
				deg_to_rad(pitch_min_deg),
				deg_to_rad(pitch_max_deg)
			)

func _fire() -> void:
	if _cooldown_timer > 0.0 or camera == null:
		return
	_cooldown_timer = fire_cooldown
	_recoil_offset = Vector3(0.0, 0.015, recoil_kick)

	var space_state := camera.get_world_3d().direct_space_state
	var origin := camera.global_position
	var direction := -camera.global_transform.basis.z.normalized()
	var end := origin + direction * ray_length

	var query := PhysicsRayQueryParameters3D.create(origin, end)
	query.collide_with_areas = true
	query.collide_with_bodies = true

	var result := space_state.intersect_ray(query)
	var hit_collider: Object = result.get("collider", null) if not result.is_empty() else null

	if target_manager != null and target_manager.has_method("register_shot"):
		target_manager.call("register_shot", hit_collider)
