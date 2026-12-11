extends Node

signal settings_changed

@export var valorant_sensitivity: float = 0.5
@export var fov: float = 103.0

@export var crosshair_color: Color = Color.WHITE
@export var crosshair_size: float = 8.0
@export var crosshair_thickness: float = 2.0
@export var crosshair_gap: float = 4.0
@export var crosshair_dot: bool = false

@export var target_color: Color = Color(1.0, 0.2, 0.2, 1.0)

@export var sky_color: Color = Color(0.08, 0.09, 0.12, 1.0)
@export var sky_top_color: Color = Color(0.08, 0.09, 0.12, 1.0)
@export var sky_horizon_color: Color = Color(0.18, 0.21, 0.28, 1.0)
@export var ground_color: Color = Color(0.05, 0.05, 0.07, 1.0)

@export var current_mode: String = "Gridshot"

func emit_settings_changed() -> void:
	settings_changed.emit()
