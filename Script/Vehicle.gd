class_name Vehicle
extends RigidBody3D

const STATE_CODES: PackedStringArray = [
	"AP", "AR", "AS", "BR", "CG", "GA", "GJ",
	"HR", "HP", "JH", "KA", "KL", "MP", "MH",
	"MN", "ML", "MZ", "NL", "OD", "PB", "RJ",
	"SK", "TN", "TG", "TR", "UP", "UK", "WB",
	"AN", "CH", "DD", "DL", "JK", "LA", "LD", "PY"
]
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ"
const POOL_REST_POSITION := Vector3(0.0, 10.0, 0.0)

@export_group("Identity")

@export_enum(
	"Car", 
	"Bus", 
	"Truck",
	"Emergency"
	) 
	
var vehicle_type: String = "Car"

@export_group("Dependencies")
@export var number_plate_labels: Array[Label3D] = []
@export var front_ray: RayCast3D
@export var wheels: Array[Node3D] = []

@export_group("Movement")
@export var max_speed: float = 10
@export var approach_speed: float = 2.0
@export var acceleration: float = 2.0
@export var brake_deceleration: float = 10
@export var stop_distance: float = 2.5
@export var slow_distance: float = 5
@export var wheel_radius: float = 0.42

var is_active: bool = false
var vehicle_number: String = ""
var _current_speed: float = 0.0


func _ready() -> void:
	lock_rotation = true
	can_sleep = false
	deactivate()


func activate(spawn_position: Vector3, spawn_rotation: Vector3 = Vector3.ZERO) -> void:
	is_active = true
	_current_speed = 0.0

	global_position = spawn_position
	rotation = spawn_rotation
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	collision_layer = 1
	collision_mask = 1
	freeze = false
	sleeping = false
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT

	if is_instance_valid(front_ray):
		front_ray.enabled = true
		front_ray.force_raycast_update()

	_generate_vehicle_number()
	for label in number_plate_labels:
		if is_instance_valid(label):
			label.text = vehicle_number


func deactivate() -> void:
	is_active = false
	_current_speed = 0.0

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	freeze = true
	visible = false
	position = POOL_REST_POSITION
	process_mode = Node.PROCESS_MODE_DISABLED

	if is_instance_valid(front_ray):
		front_ray.enabled = false


func _physics_process(delta: float) -> void:
	if not is_active:
		return

	var target_speed := max_speed
	var decel := acceleration

	if is_instance_valid(front_ray) and front_ray.is_colliding():
		var collider := front_ray.get_collider()
		if collider is EndPoint or (collider is Node and collider.name == "EndPoint"):
			deactivate()
			return

		if collider is not Area3D:
			var distance := front_ray.global_position.distance_to(front_ray.get_collision_point())
			if distance <= stop_distance:
				target_speed = 0.0
				decel = brake_deceleration
			elif distance <= slow_distance + stop_distance:
				target_speed = 5.0
				decel = brake_deceleration
			elif distance <= slow_distance:
				target_speed = approach_speed
				decel = brake_deceleration * 0.5 if _current_speed > approach_speed else acceleration

	_current_speed = move_toward(_current_speed, target_speed, decel * delta)

	var forward := global_basis.z.normalized()
	linear_velocity.x = forward.x * _current_speed
	linear_velocity.z = forward.z * _current_speed

	if _current_speed > 0.01 and not wheels.is_empty():
		var spin_angle := (_current_speed / maxf(wheel_radius, 0.05)) * delta
		for wheel in wheels:
			if is_instance_valid(wheel):
				wheel.rotate_x(spin_angle)


func _generate_vehicle_number() -> void:
	var state_code := STATE_CODES[randi_range(0, STATE_CODES.size() - 1)]
	var district_code := randi_range(1, 99)
	var series := "%s%s" % [
		LETTERS[randi_range(0, LETTERS.length() - 1)],
		LETTERS[randi_range(0, LETTERS.length() - 1)]
	]
	var number := randi_range(1000, 9999)
	vehicle_number = "%s %02d %s %04d" % [state_code, district_code, series, number]
