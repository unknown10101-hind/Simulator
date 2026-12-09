
extends CharacterBody3D

@export_group("Movement")
@export var speed: float = 3.0
@export var waypoint_distance: float = 0.3
@export var wait_time: float = 1.0

@export_group("Waypoints")
@export var waypoints: Array[Marker3D] = []

var current_waypoint_index: int = 0
var waiting: bool = false
var wait_timer: float = 0.0

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	if waypoints.is_empty():
		move_and_slide()
		return

	if waiting:
		wait_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

		if wait_timer <= 0.0:
			waiting = false

		move_and_slide()
		return

	var target_position: Vector3 = waypoints[current_waypoint_index].global_position

	var direction: Vector3 = target_position - global_position
	direction.y = 0.0

	if direction.length() <= waypoint_distance:
		velocity.x = 0.0
		velocity.z = 0.0

		waiting = true
		wait_timer = wait_time

		current_waypoint_index = (current_waypoint_index + 1) % waypoints.size()

	else:
		direction = direction.normalized()

		velocity.x = direction.x * speed
		velocity.z = direction.z * speed

		look_at(global_position + direction, Vector3.UP)

	move_and_slide()
