extends CharacterBody3D

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

const MOVE_SPEED := 6.5
const ACCEL := 45.0
const FRICTION := 35.0
const GRAVITY := 18.0
const VAL_RAD_PER_COUNT := deg_to_rad(Settings.VALORANT_YAW_DEG)

var yaw: float = 0.0
var pitch: float = 0.0

func _ready() -> void:
	Settings.settings_changed.connect(_apply_camera_settings)
	_apply_camera_settings()
	set_gameplay_active(true)

func set_gameplay_active(active: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if active else Input.MOUSE_MODE_VISIBLE
	set_process_unhandled_input(active)
	set_physics_process(active)

func _apply_camera_settings() -> void:
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = Settings.fov_horizontal

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var delta_rad: Vector2 = event.screen_relative * Settings.valorant_sens * VAL_RAD_PER_COUNT
		yaw -= delta_rad.x
		pitch = clamp(pitch - delta_rad.y, -PI * 0.495, PI * 0.495)
		rotation.y = yaw
		head.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if wish_dir != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, wish_dir.x * MOVE_SPEED, ACCEL * delta)
		velocity.z = move_toward(velocity.z, wish_dir.z * MOVE_SPEED, ACCEL * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		velocity.z = move_toward(velocity.z, 0.0, FRICTION * delta)

	move_and_slide()