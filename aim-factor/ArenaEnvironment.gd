extends WorldEnvironment

var _floor_mesh: MeshInstance3D
var _wall_mesh: MeshInstance3D
var _key_light: DirectionalLight3D
var _fill_light: OmniLight3D

func _ready() -> void:
	Settings.settings_changed.connect(_update_env)
	_ensure_patterned_arena()
	_ensure_lights()
	_update_env()

func _make_grid_texture(cell_px: int = 64, line_px: int = 2) -> ImageTexture:
	var img := Image.create(cell_px, cell_px, false, Image.FORMAT_RGBA8)
	var base := Color(0.11, 0.13, 0.18, 1.0)
	var line := Color(0.28, 0.34, 0.46, 1.0)
	img.fill(base)

	for x in cell_px:
		for y in line_px:
			img.set_pixel(x, y, line)
	for y in cell_px:
		for x in line_px:
			img.set_pixel(x, y, line)

	return ImageTexture.create_from_image(img)

func _ensure_patterned_arena() -> void:
	var parent := get_parent()
	if parent == null:
		return

	var grid_tex := _make_grid_texture(64, 2)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = grid_tex
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.25, 0.25, 0.25)
	mat.roughness = 0.72
	mat.metallic = 0.08
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_floor_mesh = parent.find_child("ArenaFloor", true, false) as MeshInstance3D
	if _floor_mesh == null:
		_floor_mesh = MeshInstance3D.new()
		_floor_mesh.name = "ArenaFloor"
		var plane := PlaneMesh.new()
		plane.size = Vector2(90.0, 90.0)
		_floor_mesh.mesh = plane
		_floor_mesh.position = Vector3(0.0, 0.0, -10.0)
		parent.add_child(_floor_mesh)
	_floor_mesh.material_override = mat

	_wall_mesh = parent.find_child("ArenaBackdrop", true, false) as MeshInstance3D
	if _wall_mesh == null:
		_wall_mesh = MeshInstance3D.new()
		_wall_mesh.name = "ArenaBackdrop"
		var quad := QuadMesh.new()
		quad.size = Vector2(44.0, 20.0)
		_wall_mesh.mesh = quad
		_wall_mesh.position = Vector3(0.0, 5.5, -18.5)
		parent.add_child(_wall_mesh)
	_wall_mesh.material_override = mat

func _ensure_lights() -> void:
	var parent := get_parent()
	if parent == null:
		return

	_key_light = parent.find_child("ArenaKeyLight", true, false) as DirectionalLight3D
	if _key_light == null:
		_key_light = DirectionalLight3D.new()
		_key_light.name = "ArenaKeyLight"
		_key_light.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
		_key_light.light_energy = 1.6
		_key_light.shadow_enabled = true
		parent.add_child(_key_light)

	_fill_light = parent.find_child("ArenaFillLight", true, false) as OmniLight3D
	if _fill_light == null:
		_fill_light = OmniLight3D.new()
		_fill_light.name = "ArenaFillLight"
		_fill_light.position = Vector3(0.0, 3.5, -2.0)
		_fill_light.light_energy = 2.4
		_fill_light.omni_range = 28.0
		parent.add_child(_fill_light)

func _update_env() -> void:
	if environment == null:
		environment = Environment.new()
		environment.background_mode = Environment.BG_SKY

	if environment.sky == null:
		environment.sky = Sky.new()
	if environment.sky.sky_material == null:
		environment.sky.sky_material = ProceduralSkyMaterial.new()

	var sky_mat := environment.sky.sky_material as ProceduralSkyMaterial
	if sky_mat != null:
		sky_mat.sky_top_color = Settings.sky_top_color
		sky_mat.sky_horizon_color = Settings.sky_horizon_color
		sky_mat.ground_bottom_color = Settings.ground_color
		sky_mat.ground_horizon_color = Settings.sky_horizon_color

	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 1.15
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
