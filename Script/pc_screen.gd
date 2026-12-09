class_name PCScreen
extends Control

var _player: Player
var _pc_viewport: SubViewport
var _display: TextureRect


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_setup_ui()


func _setup_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_display = TextureRect.new()
	_display.name = "Display"
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode = TextureRect.STRETCH_SCALE
	_display.mouse_filter = Control.MOUSE_FILTER_STOP
	_display.gui_input.connect(_on_display_gui_input)
	add_child(_display)


func open(viewport: SubViewport, player_node: Player = null) -> void:
	if not is_instance_valid(viewport):
		return

	_pc_viewport = viewport
	_player = player_node

	_display.texture = viewport.get_texture()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	visible = true


func close() -> void:
	if not visible:
		return

	visible = false

	if is_instance_valid(_pc_viewport):
		_pc_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

	_pc_viewport = null

	if is_instance_valid(_player):
		_player.close_pc()


func _on_display_gui_input(event: InputEvent) -> void:
	if not is_instance_valid(_pc_viewport):
		return

	if event is InputEventMouse:
		var disp_size := _display.size
		if disp_size.x <= 0.0 or disp_size.y <= 0.0:
			return

		var mouse_event := event.duplicate() as InputEventMouse
		var local_pos := _display.get_local_mouse_position()
		var vp_size := Vector2(_pc_viewport.size)

		mouse_event.position = (local_pos * vp_size / disp_size).clamp(Vector2.ZERO, vp_size)
		mouse_event.global_position = mouse_event.position
		_pc_viewport.push_input(mouse_event, true)

	elif event is InputEventKey:
		_pc_viewport.push_input(event)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("exit") and not event.is_echo():
		close()
		get_viewport().set_input_as_handled()
