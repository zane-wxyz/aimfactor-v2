extends Node3D

@export var arena_bounds := Vector3(7.0, 3.5, 0.0)
@export var spawn_center := Vector3(0.0, 2.2, -10.0)
@export var shoot_sound: AudioStream
@export var break_sound: AudioStream

var target_mat := StandardMaterial3D.new()
var pool: Array[Area3D] = []
var active_velocities: Dictionary = {}

var _shoot_player: AudioStreamPlayer
var _break_player: AudioStreamPlayer

var score: int = 0
var shots: int = 0
var hits: int = 0

func _ready() -> void:
	target_mat.roughness = 0.35
	target_mat.metallic = 0.05
	Settings.settings_changed.connect(_update_target_color)
	_update_target_color()

	_setup_audio()
	_build_pool(12)
	start_mode(Settings.current_mode)

func _setup_audio() -> void:
	_shoot_player = AudioStreamPlayer.new()
	_shoot_player.name = "ShootPlayer"
	_shoot_player.bus = "Master"
	if shoot_sound != null:
		_shoot_player.stream = shoot_sound
	elif ResourceLoader.exists("res://assets/shoot.wav"):
		_shoot_player.stream = load("res://assets/shoot.wav")
	add_child(_shoot_player)

	_break_player = AudioStreamPlayer.new()
	_break_player.name = "BreakPlayer"
	_break_player.bus = "Master"
	if break_sound != null:
		_break_player.stream = break_sound
	elif ResourceLoader.exists("res://assets/break.wav"):
		_break_player.stream = load("res://assets/break.wav")
	add_child(_break_player)

func play_shoot_sound() -> void:
	if _shoot_player != null and _shoot_player.stream != null:
		_shoot_player.stop()
		_shoot_player.play()

func play_break_sound() -> void:
	if _break_player != null and _break_player.stream != null:
		_break_player.stop()
		_break_player.play()

func _update_target_color() -> void:
	target_mat.albedo_color = Settings.target_color

func _build_pool(count: int) -> void:
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = 0.45
	sphere_mesh.height = 0.9
	sphere_mesh.radial_segments = 24
	sphere_mesh.rings = 12

	var shape := SphereShape3D.new()
	shape.radius = 0.45

	for i in count:
		var area := Area3D.new()
		var mesh_inst := MeshInstance3D.new()
		mesh_inst.mesh = sphere_mesh
		mesh_inst.material_override = target_mat

		var col := CollisionShape3D.new()
		col.shape = shape

		area.add_child(mesh_inst)
		area.add_child(col)
		add_child(area)
		_deactivate_target(area)
		pool.append(area)

func start_mode(mode_name: String) -> void:
	Settings.current_mode = mode_name
	score = 0
	shots = 0
	hits = 0
	for t in pool:
		_deactivate_target(t)

	match mode_name:
		"Gridshot":
			for i in 3:
				_spawn_target(0.45, false)
		"Sixshot":
			for i in 6:
				_spawn_target(0.22, false)
		"Microflick":
			for i in 3:
				_spawn_target(0.25, false)
		"Strafetrack":
			_spawn_target(0.45, true)

func _spawn_target(radius: float, moving: bool) -> void:
	for t in pool:
		if not t.visible:
			t.scale = Vector3.ONE * (radius / 0.45)
			t.position = _get_non_overlapping_pos(radius * 2.2)
			t.visible = true
			t.set_deferred("monitoring", true)
			t.set_deferred("monitorable", true)
			active_velocities[t] = Vector3(randf_range(-4.5, 4.5), randf_range(-1.5, 1.5), 0.0) if moving else Vector3.ZERO
			return

func _deactivate_target(t: Area3D) -> void:
	t.visible = false
	t.set_deferred("monitoring", false)
	t.set_deferred("monitorable", false)
	active_velocities.erase(t)

func _get_non_overlapping_pos(min_dist: float) -> Vector3:
	for attempt in 20:
		var candidate := spawn_center + Vector3(
			randf_range(-arena_bounds.x, arena_bounds.x),
			randf_range(-arena_bounds.y, arena_bounds.y),
			randf_range(-arena_bounds.z, arena_bounds.z)
		)
		var clear := true
		for t in pool:
			if t.visible and t.position.distance_to(candidate) < min_dist:
				clear = false
				break
		if clear:
			return candidate
	return spawn_center

func _physics_process(delta: float) -> void:
	for t in active_velocities.keys():
		var vel: Vector3 = active_velocities[t]
		if vel == Vector3.ZERO:
			continue
		t.position += vel * delta
		if abs(t.position.x - spawn_center.x) > arena_bounds.x:
			vel.x *= -1.0
		if abs(t.position.y - spawn_center.y) > arena_bounds.y:
			vel.y *= -1.0
		if randf() < 0.015:
			vel.x *= -1.0
		active_velocities[t] = vel

func register_shot(hit_collider: Object) -> void:
	shots += 1
	play_shoot_sound()
	var target := hit_collider as Area3D
	if target != null and target in pool:
		hits += 1
		score += 100
		play_break_sound()
		if Settings.current_mode != "Strafetrack":
			var old_radius: float = target.scale.x * 0.45
			_deactivate_target(target)
			_spawn_target(old_radius, false)
