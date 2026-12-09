class_name VehicleSpawner
extends Node3D

@export var spawnPoint: Array[Vector3] = []
@export var spawn_rotation: Vector3 = Vector3.ZERO

@export var vehicles: Array[PackedScene] = [
	preload("res://Scenes/Vehicle/Bus.tscn"),
	preload("res://Scenes/Vehicle/PoliceCar.tscn"),
	preload("res://Scenes/Vehicle/Bmw_Car.tscn"),
	preload("res://Scenes/Vehicle/PickUp.tscn"),
	preload("res://Scenes/Vehicle/Ambulence.tscn"),
	preload("res://Scenes/Vehicle/Truck_2.tscn")
]

@export_range(1, 4) var checkPointNum: int = 1
@export var vehicles_per_type: int = 3
@export var min_spawn_time: float = 5.0
@export var max_spawn_time: float = 10.0

@export var check_size: Vector3 = Vector3(5.0, 2.5, 20.0)
@export_flags_3d_physics var collision_mask: int = 0xFFFFFFFF

var _vehicle_pool: Array[Vehicle] = []
var _available_indices: Array[int] = []
var _check_box: BoxShape3D
var _check_query: PhysicsShapeQueryParameters3D


func _ready() -> void:
	_check_box = BoxShape3D.new()
	_check_box.size = check_size

	_check_query = PhysicsShapeQueryParameters3D.new()
	_check_query.shape = _check_box
	_check_query.collision_mask = collision_mask
	_check_query.collide_with_bodies = true
	_check_query.collide_with_areas = false

	_init_pool()
	_spawn_loop()


func _init_pool() -> void:
	if vehicles.is_empty():
		return

	var count := maxi(1, vehicles_per_type)
	for scene in vehicles:
		if scene == null:
			continue
		for _i in range(count):
			var veh := scene.instantiate() as Vehicle
			if veh:
				add_child(veh)
				_vehicle_pool.append(veh)


func _get_active_lane_count() -> int:
	return mini(checkPointNum, spawnPoint.size())


func _spawn_loop() -> void:
	while is_inside_tree():
		var checkpoint_count := _get_active_lane_count()
		if checkpoint_count <= 0:
			return

		var total_time := randf_range(min_spawn_time, max_spawn_time)
		var wait_time := maxf(0.5, total_time / float(checkpoint_count))

		await get_tree().create_timer(wait_time).timeout
		if not is_inside_tree():
			return

		_try_spawn_vehicle(checkpoint_count)


func _try_spawn_vehicle(checkpoint_count: int) -> void:
	if _vehicle_pool.is_empty() or spawnPoint.is_empty():
		return

	_available_indices.clear()
	for i in range(checkpoint_count):
		_available_indices.append(i)
	_available_indices.shuffle()

	for index in _available_indices:
		var pos := spawnPoint[index]
		if not _is_spawn_point_occupied(pos):
			_spawn_at_position(pos)
			return


func _is_spawn_point_occupied(pos: Vector3) -> bool:
	_check_box.size = check_size
	_check_query.transform = Transform3D(Basis.IDENTITY, pos)
	_check_query.collision_mask = collision_mask

	var results := get_world_3d().direct_space_state.intersect_shape(_check_query, 16)
	for result in results:
		if result.get("collider") is Vehicle:
			return true
	return false


func _spawn_at_position(pos: Vector3) -> void:
	var inactive_count := 0
	for veh in _vehicle_pool:
		if not veh.is_active:
			inactive_count += 1

	if inactive_count == 0:
		return

	var target := randi_range(0, inactive_count - 1)
	var current := 0
	for veh in _vehicle_pool:
		if not veh.is_active:
			if current == target:
				veh.activate(pos, spawn_rotation)
				return
			current += 1
