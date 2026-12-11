extends CanvasLayer

@onready var target_manager: Node = _find_node_safe("TargetManager")
@onready var arena_env: WorldEnvironment = _find_node_safe("WorldEnvironment") as WorldEnvironment

var panel: PanelContainer
var hud_label: Label
var mode_option: OptionButton
var sens_slider: HSlider
var sens_spin: SpinBox
var fov_slider: HSlider
var fov_spin: SpinBox
var crosshair_color_picker: ColorPickerButton
var target_color_picker: ColorPickerButton
var sky_color_picker: ColorPickerButton
var menu_open: bool = false
var _syncing_ui: bool = false

func _find_node_safe(node_name: String) -> Node:
	var parent := get_parent()
	if parent != null:
		if parent.name == node_name:
			return parent
		var sibling := parent.find_child(node_name, true, false)
		if sibling != null:
			return sibling
	var scene := get_tree().current_scene if get_tree() != null else null
	if scene != null:
		if scene.name == node_name:
			return scene
		return scene.find_child(node_name, true, false)
	return null

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud_and_menu()
	_set_menu_open(false)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB):
		_set_menu_open(not menu_open)
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if target_manager != null and hud_label != null:
		var shots: int = int(target_manager.get("shots"))
		var hits: int = int(target_manager.get("hits"))
		var score: int = int(target_manager.get("score"))
		var acc: float = (float(hits) / float(shots) * 100.0) if shots > 0 else 0.0
		hud_label.text = "Score: %d  |  Shots: %d  |  Hits: %d  |  Acc: %.1f%%  |  [ESC / TAB] Menu" % [score, shots, hits, acc]

	if menu_open and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _set_menu_open(open: bool) -> void:
	menu_open = open
	if panel != null:
		panel.visible = open
	if open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if sens_spin != null:
			sens_spin.get_line_edit().release_focus()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_hud_and_menu() -> void:
	hud_label = Label.new()
	hud_label.position = Vector2(18, 14)
	hud_label.add_theme_font_size_override("font_size", 18)
	hud_label.add_theme_color_override("font_color", Color.WHITE)
	hud_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	hud_label.add_theme_constant_override("shadow_offset_x", 2)
	hud_label.add_theme_constant_override("shadow_offset_y", 2)
	hud_label.text = "Score: 0  |  Shots: 0  |  Hits: 0  |  Acc: 0.0%  |  [ESC / TAB] Menu"
	add_child(hud_label)

	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(460, 360)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.09, 0.1, 0.13, 0.94)
	panel_style.border_color = Color(0.35, 0.38, 0.46, 1.0)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel_style.content_margin_left = 16
	panel_style.content_margin_right = 16
	panel_style.content_margin_top = 14
	panel_style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Aim Trainer Settings (ESC / TAB)"
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)

	mode_option = OptionButton.new()
	for mode_name in ["Gridshot", "Sixshot", "Microflick", "Strafetrack"]:
		mode_option.add_item(mode_name)
	for i in mode_option.get_item_count():
		if mode_option.get_item_text(i) == Settings.current_mode:
			mode_option.selected = i
			break
	mode_option.item_selected.connect(_on_mode_selected)
	vbox.add_child(mode_option)

	var sens_controls := _add_numeric_slider_row(vbox, "Val Sens", 0.01, 5.0, 0.001, 3, Settings.valorant_sensitivity)
	sens_slider = sens_controls[0]
	sens_spin = sens_controls[1]
	sens_slider.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		_syncing_ui = true
		sens_spin.value = v
		Settings.valorant_sensitivity = v
		Settings.emit_settings_changed()
		_syncing_ui = false
	)
	sens_spin.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		_syncing_ui = true
		sens_slider.value = v
		Settings.valorant_sensitivity = v
		Settings.emit_settings_changed()
		_syncing_ui = false
	)

	var fov_controls := _add_numeric_slider_row(vbox, "FOV", 70.0, 120.0, 0.5, 1, Settings.fov)
	fov_slider = fov_controls[0]
	fov_spin = fov_controls[1]
	fov_slider.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		_syncing_ui = true
		fov_spin.value = v
		Settings.fov = v
		Settings.emit_settings_changed()
		_syncing_ui = false
	)
	fov_spin.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		_syncing_ui = true
		fov_slider.value = v
		Settings.fov = v
		Settings.emit_settings_changed()
		_syncing_ui = false
	)

	crosshair_color_picker = _add_color_row(vbox, "Crosshair", Settings.crosshair_color)
	crosshair_color_picker.color_changed.connect(func(c: Color) -> void:
		Settings.crosshair_color = c
		Settings.emit_settings_changed()
	)

	target_color_picker = _add_color_row(vbox, "Targets", Settings.target_color)
	target_color_picker.color_changed.connect(func(c: Color) -> void:
		Settings.target_color = c
		Settings.emit_settings_changed()
	)

	sky_color_picker = _add_color_row(vbox, "Skybox", Settings.sky_color)
	sky_color_picker.color_changed.connect(func(c: Color) -> void:
		Settings.sky_color = c
		Settings.sky_top_color = c
		Settings.emit_settings_changed()
	)

	var resume_btn := Button.new()
	resume_btn.text = "Resume"
	resume_btn.pressed.connect(func() -> void: _set_menu_open(false))
	vbox.add_child(resume_btn)

func _add_numeric_slider_row(
	parent_box: VBoxContainer,
	label_text: String,
	min_v: float,
	max_v: float,
	step_v: float,
	decimals: int,
	init_v: float
) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(90, 0)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = init_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var spin := SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = step_v
	spin.value = snapped(init_v, pow(10.0, -decimals))
	spin.custom_minimum_size = Vector2(96, 0)
	spin.select_all_on_focus = true

	row.add_child(lbl)
	row.add_child(slider)
	row.add_child(spin)
	parent_box.add_child(row)
	return [slider, spin]

func _add_color_row(parent_box: VBoxContainer, label_text: String, init_color: Color) -> ColorPickerButton:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(90, 0)
	var picker := ColorPickerButton.new()
	picker.color = init_color
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	row.add_child(picker)
	parent_box.add_child(row)
	return picker

func _on_mode_selected(index: int) -> void:
	if target_manager != null and target_manager.has_method("start_mode"):
		target_manager.call("start_mode", mode_option.get_item_text(index))
