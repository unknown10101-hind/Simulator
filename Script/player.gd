class_name Player
extends CharacterBody3D

@export_group("Movement")
@export var MOUSE_SENSITIVITY: float = 0.002
@export var WALK_SPEED: float = 5.0
@export var RUN_SPEED: float = 8.0
@export var JUMP_VELOCITY: float = 4.5
@export var ACCELERATION: float = 10.0
@export var DECELERATION: float = 12.0

@export_group("PC Interface")
@export var pc_screen: PCScreen

@export_group("Camera")
@export var CAMERA_CONTROLLER: Node3D
@export var CAMERA: Camera3D
@export var CROSSHAIR: Node2D

@export_group("Interaction")
@export var RAY_LENGTH: float = 100.0
@export_flags_3d_physics var COLLISION_MASK: int = 0xFFFFFFFF

var on_pc: bool = false
var camera_pitch: float = 0.0
var _ray_query: PhysicsRayQueryParameters3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_ray_query = PhysicsRayQueryParameters3D.new()
	_ray_query.collision_mask = COLLISION_MASK
	_ray_query.collide_with_bodies = true
	_ray_query.collide_with_areas = true
	_ray_query.exclude = [get_rid()]

	if is_instance_valid(pc_screen):
		pc_screen.visible = false
	if is_instance_valid(CROSSHAIR):
		CROSSHAIR.visible = true


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("exit") and not event.is_echo():
		if on_pc:
			close_pc()
		else:
			Input.mouse_mode = (
				Input.MOUSE_MODE_VISIBLE
				if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
				else Input.MOUSE_MODE_CAPTURED
			)
		get_viewport().set_input_as_handled()
		return

	if on_pc:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				_cast_click_ray()

	elif event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
			camera_pitch = clampf(
				camera_pitch - event.relative.y * MOUSE_SENSITIVITY,
				deg_to_rad(-85.0),
				deg_to_rad(85.0)
			)
			if is_instance_valid(CAMERA_CONTROLLER):
				CAMERA_CONTROLLER.rotation.x = camera_pitch


func _cast_click_ray() -> void:
	if not is_instance_valid(CAMERA) or not is_instance_valid(CROSSHAIR):
		return

	var screen_position := CROSSHAIR.get_global_transform_with_canvas().origin
	var ray_origin := CAMERA.project_ray_origin(screen_position)
	var ray_direction := CAMERA.project_ray_normal(screen_position)

	_ray_query.from = ray_origin
	_ray_query.to = ray_origin + ray_direction * RAY_LENGTH
	_ray_query.collision_mask = COLLISION_MASK

	var result := get_world_3d().direct_space_state.intersect_ray(_ray_query)
	if result.is_empty():
		return

	var collider := result.get("collider") as Node
	if not is_instance_valid(collider):
		return

	if collider is TollDoor:
		collider.open_gate()
		return
	if collider.has_method("open_gate"):
		collider.open_gate()
		return

	var toll_pc := _find_toll_pc(collider)
	if is_instance_valid(toll_pc):
		open_pc(toll_pc)


func _find_toll_pc(node: Node) -> TollPC:
	var current := node
	var root := get_tree().root
	while current and current != root:
		if current is TollPC:
			return current as TollPC
		current = current.get_parent()
	return null


func open_pc(toll_pc: TollPC) -> void:
	if on_pc:
		return

	if not is_instance_valid(pc_screen):
		push_warning("PCScreen dependency is not assigned on Player.")
		return

	var viewport := toll_pc.get_sub_viewport()
	if not is_instance_valid(viewport):
		push_warning("SubViewport not found on TollPC.")
		return

	pc_screen.open(viewport, self)
	on_pc = true
	velocity.x = 0.0
	velocity.z = 0.0

	if is_instance_valid(CROSSHAIR):
		CROSSHAIR.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_pc() -> void:
	if not on_pc:
		return

	on_pc = false

	if is_instance_valid(pc_screen):
		pc_screen.close()
	if is_instance_valid(CROSSHAIR):
		CROSSHAIR.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	_update_gravity(delta)
	_update_movement(delta)
	_update_jump()
	move_and_slide()


func _update_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta


func _update_movement(delta: float) -> void:
	if on_pc:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var input_dir := Input.get_vector("turn_left", "turn_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed := RUN_SPEED if Input.is_action_pressed("shift") else WALK_SPEED

	if direction != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, direction.x * speed, ACCELERATION * delta)
		velocity.z = move_toward(velocity.z, direction.z * speed, ACCELERATION * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECELERATION * delta)


func _update_jump() -> void:
	if not on_pc and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
